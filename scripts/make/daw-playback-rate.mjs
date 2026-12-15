// [DAW-TRANSPORT-LIVE-SPEED] [DAW-TRANSPORT-LIVE] Every project plays in real time: stream each song's first
// BARS bars through the production live renderer with an empty note cache (twice, which must agree), require sound on both Master
// channels in every bar, and replay the measured packet times through the device's queue (four queued
// packets, one prepared ahead, started by the first two) so a single slow packet fails like it would on Play.
import { spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import assert from 'node:assert/strict';

const Rate = 48_000, Queued = 4, Ahead = 1, Primed = 2, Audible = 0.001;
const [renderer, bars = '8', ...songs] = process.argv.slice(2);
assert(renderer && songs.length, 'Pass the renderer, the bar count and at least one project.');

// The PCM of one hex WAV line, after checking it is the renderer's stereo 48 kHz float32 block.
function pcm(line) {
  const wav = Buffer.from(line, 'hex');
  assert(wav.toString('ascii', 0, 4) === 'RIFF' && wav.toString('ascii', 8, 12) === 'WAVE', 'Not a WAV block.');
  assert(wav.readUInt16LE(20) === 3 && wav.readUInt16LE(22) === 2 && wav.readUInt32LE(24) === Rate && wav.readUInt16LE(34) === 32, 'Not stereo 48 kHz float32.');
  const data = wav.indexOf('data', 36);
  assert(data > 0 && wav.readUInt32LE(data + 4) === wav.length - data - 8 && (wav.length - data - 8) % 8 === 0, 'Incomplete PCM block.');
  return wav.subarray(data + 8);
}

// Free-run the renderer: each packet's PCM and the milliseconds it took to make.
async function streamed(song, beats) {
  const folder = await mkdtemp(join(tmpdir(), 'daw-playback-rate-'));
  try {
    const player = spawn(renderer, [song, folder, '0', String(beats), 'live'], { stdio: ['ignore', 'pipe', 'inherit'], timeout: 600_000 });
    const exited = new Promise((resolve) => { player.once('error', (e) => resolve(e.message)); player.once('close', (c, s) => resolve(s ?? c)); });
    const packets = [];
    let last = performance.now();
    for await (const line of createInterface({ input: player.stdout })) {
      const now = performance.now();
      packets.push({ pcm: pcm(line), makeMs: now - last });
      last = now;
    }
    const result = await exited;
    const fault = await readFile(join(folder, 'fault.txt'), 'utf8').catch(() => '');
    assert(result === 0 && packets.length, `${song}: renderer stopped after ${packets.length} packets (${result}) ${fault}`);
    return packets;
  } finally {
    await rm(folder, { recursive: true, force: true });
  }
}

// Two renders of the same bars must be identical. Each packet costs the faster of its two makes: the work
// is the same both times, so a scheduler hiccup on a shared runner shows in one run only.
function settled(first, second) {
  assert(first.length === second.length && first.every((p, k) => p.pcm.equals(second[k].pcm)), 'Two renders of the same bars differ.');
  return first.map((p, k) => ({ pcm: p.pcm, makeMs: Math.min(p.makeMs, second[k].makeMs) }));
}

// The device's worst lateness in ms when each packet takes `scale` times its measured time to make.
// Packet k is made once packet k - (Queued + Ahead) has played; the device starts when Primed packets are made.
function lateness(packets, scale) {
  const ends = [], lengthMs = (k) => packets[k].pcm.length / 8 / Rate * 1000;
  let made = 0, worst = 0;
  packets.forEach((packet, k) => {
    made = Math.max(made, k >= Queued + Ahead ? ends[k - Queued - Ahead] : 0) + packet.makeMs * scale;
    if (k === Primed - 1) for (let j = 0; j <= k; ++j) ends.push((j ? ends[j - 1] : made) + lengthMs(j));
    if (k < Primed) return;
    worst = Math.max(worst, made - ends[k - 1]);
    ends.push(Math.max(ends[k - 1], made) + lengthMs(k));
  });
  return worst;
}

// The largest slowdown, to a hundredth, the queue absorbs without running empty.
function headroom(packets) {
  let low = 0, high = 64;
  for (let i = 0; i < 20; ++i) { const mid = (low + high) / 2; if (lateness(packets, mid) > 0) high = mid; else low = mid; }
  return Math.floor(low * 100) / 100;
}

// Each bar's quietest Master channel RMS (bounded by available frames so short audio reports cleanly).
function barLevels(audio, barFrames, count) {
  const frames = audio.length / 8;
  return Array.from({ length: count }, (_, bar) => Math.min(...[0, 1].map((channel) => {
    let energy = 0;
    const first = Math.floor(bar * barFrames), end = Math.min(frames, Math.floor((bar + 1) * barFrames));
    if (first >= end) return 0;
    for (let i = first; i < end; ++i) energy += audio.readFloatLE(i * 8 + channel * 4) ** 2;
    return Math.sqrt(energy / (end - first));
  })));
}

async function judged(song) {
  const project = JSON.parse(await readFile(song, 'utf8'));
  const barBeats = (project.meterTop ?? 4) * 4 / (project.meterBottom ?? 4);
  const beats = Number(bars) * barBeats;
  const packets = settled(await streamed(song, beats), await streamed(song, beats));
  const audio = Buffer.concat(packets.map((p) => p.pcm));
  const barFrames = barBeats * Rate * 60 / project.tempo;
  const levels = barLevels(audio, barFrames, Number(bars));
  const madeMs = packets.reduce((sum, p) => sum + p.makeMs, 0);
  const report = {
    song, bars: Number(bars), frames: audio.length / 8, speed: +(audio.length / 8 / Rate * 1000 / madeMs).toFixed(2),
    worstPacketMs: +Math.max(...packets.map((p) => p.makeMs)).toFixed(1), headroom: headroom(packets),
    lateMs: +lateness(packets, 1).toFixed(1), quietestBarRMS: +Math.min(...levels).toPrecision(3),
    pcmSHA256: createHash('sha256').update(audio).digest('hex'),
  };
  console.log(JSON.stringify(report));
  return [
    ...(audio.length / 8 >= Math.ceil(Number(bars) * barFrames) ? [] : [`${song}: only ${audio.length / 8} frames`]),
    ...levels.flatMap((rms, bar) => (rms > Audible ? [] : [`${song}: bar ${bar + 1} is silent on a Master channel (RMS ${rms})`])),
    ...(report.lateMs === 0 ? [] : [`${song}: the device would run empty for ${report.lateMs} ms`]),
  ];
}

const failures = [];
for (const song of songs) failures.push(...await judged(song));
// Exit explicitly: on the hosted macOS runner an uncaught assertion left the step open until the job timed out.
if (failures.length) {
  console.error(failures.join('\n'));
  process.exit(1);
}
