// [LIVE-NOTES-MEASURE] Play a project whose tracks have note modules, at the speed a sound card takes audio, and keep what was heard.
//   notes-take.mjs <daw> <project.json> <from-beat> <beats> <live|loop> <seconds> <out> [<at-seconds> <prompt>]...
// Writes <out>.wav, a MIDI file for each module's track and <out>.json with the timing, the key and each model's speed.
// Each <at-seconds> <prompt> pair steers the first module while it plays. NOTE_PYTHON and the models' variables choose the models.
import { spawn } from 'node:child_process';
import { mkdtemp, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { fileURLToPath } from 'node:url';

const RATE = 48_000, TICKS = 480;
const [daw, project, from, beats, mode, seconds, out, ...steers] = process.argv.slice(2);
if (!out) throw Error('usage: notes-take.mjs <daw> <project.json> <from-beat> <beats> <live|loop> <seconds> <out> [<at-seconds> <prompt>]...');
const song = JSON.parse(await readFile(project, 'utf8'));
const tracks = song.tracks.flatMap((track, index) => (track.players?.length ? [index] : []));
const beat = RATE * 60 / song.tempo;
const runner = fileURLToPath(new URL('../../src/toolchain/models/midi/note-player.sh', import.meta.url));

// Studio's own publication: the slot is whole before its revision is named.
async function publish(controls, revision) {
  const settings = { ...song, tracks: song.tracks.map((track) => ({ ...track, notes: [], positions: [] })) };
  await writeFile(`${controls}.${revision % 2}`, `${revision}\n0\n${JSON.stringify(settings)}`);
  await writeFile(controls, `${revision}\n`);
}

function steerable(controls) {
  let revision = 2;
  const pending = [];
  for (let i = 0; i + 1 < steers.length; i += 2) pending.push([Number(steers[i]) * RATE, steers[i + 1]]);
  return async (frames) => {
    if (!pending.length || frames < pending[0][0]) return;
    song.tracks[tracks[0]].players[0].prompt = pending.shift()[1];
    await publish(controls, ++revision);
  };
}

const heard = async (path) => (await readFile(path, 'utf8').catch(() => '')).split('\n').filter((line) => line.startsWith('n ')).map((line) => {
  const [due, frames, pitch, velocity, held] = line.split(' ').slice(1).map(Number);
  return { due, frames, pitch, velocity, held: held === 1 };
});

// The device: it takes the next block when the one before it has been heard, and counts a block that came too late.
async function play(folder) {
  const controls = join(folder, 'controls'), steer = steerable(controls);
  await publish(controls, 2);
  for (const file of ['.loop', '.pass']) await writeFile(controls + file, mode === 'loop' ? 'loop\n' : 'once\n');
  const models = spawn(runner, [resolve(daw), resolve(project), folder, from, beats, controls, ...tracks.map(String)], { stdio: ['ignore', 'inherit', 'inherit'], detached: true });
  const player = spawn(daw, [project, folder, from, beats, mode, controls, process.env.MAKERS ?? ''], { stdio: ['pipe', 'pipe', 'inherit'] });
  const exited = new Promise((done) => player.once('close', done));
  const blocks = [], states = [];
  let frames = 0, began = 0, late = 0;
  player.stdin.write('next\n');
  for await (const line of createInterface({ input: player.stdout })) {
    if (line !== '!drain') {
      const wav = Buffer.from(line, 'hex'), data = wav.indexOf('data', 36);
      began ||= performance.now();
      const due = began + frames * 1000 / RATE;
      if (performance.now() > due + 1) { late++; began += performance.now() - due; }
      blocks.push(wav.subarray(data + 8));
      await new Promise((done) => setTimeout(done, Math.max(0, began + frames * 1000 / RATE - performance.now())));
      frames += (wav.length - data - 8) / 8;
      await steer(frames);
      states.push(await readFile(`${controls}.notes.${tracks[0]}.state`, 'utf8').then(JSON.parse).catch(() => ({ state: 'warming' })));
    }
    if (frames >= Number(seconds) * RATE) break;
    player.stdin.write('next\n');
  }
  player.stdin.end();
  player.stdout.resume();
  await exited;
  const notes = await Promise.all(tracks.map((track) => heard(`${controls}.notes.${track}.heard`)));
  const last = await Promise.all(tracks.map((track) => readFile(`${controls}.notes.${track}.state`, 'utf8').then(JSON.parse).catch(() => ({}))));
  const fault = await readFile(join(folder, 'fault.txt'), 'utf8').catch(() => '');
  process.kill(-models.pid, 'SIGTERM');
  const code = player.exitCode;
  if (fault || code) throw Error(`The renderer stopped after ${frames} frames (${code}): ${fault}`);
  return { pcm: Buffer.concat(blocks), frames, late, notes, last, states };
}

function wave(pcm) {
  const head = Buffer.alloc(44);
  head.write('RIFF', 0); head.writeUInt32LE(36 + pcm.length, 4); head.write('WAVEfmt ', 8); head.writeUInt32LE(16, 16);
  head.writeUInt16LE(3, 20); head.writeUInt16LE(2, 22); head.writeUInt32LE(RATE, 24); head.writeUInt32LE(RATE * 8, 28);
  head.writeUInt16LE(8, 32); head.writeUInt16LE(32, 34); head.write('data', 36); head.writeUInt32LE(pcm.length, 40);
  return Buffer.concat([head, pcm]);
}

const variable = (value) => { const bytes = [value & 127]; while (value >>= 7) bytes.unshift(value & 127 | 128); return bytes; };

function midi(notes) {
  const tick = (frame) => Math.round(frame * TICKS / beat), tempo = Math.round(60_000_000 / song.tempo);
  const events = notes.flatMap((n) => [[tick(n.due), 1, 0x90, n.pitch, Math.max(1, Math.round(n.velocity * 127))], [Math.max(tick(n.due) + 1, tick(n.due + n.frames)), 0, 0x80, n.pitch, 0]])
    .sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const body = [0, 0xff, 0x51, 3, tempo >> 16, tempo >> 8 & 255, tempo & 255, 0, 0xff, 0x58, 4, song.meterTop, Math.log2(song.meterBottom), 24, 8];
  let at = 0;
  for (const [when, , ...bytes] of events) { body.push(...variable(when - at), ...bytes); at = when; }
  body.push(0, 0xff, 0x2f, 0);
  const head = Buffer.from([0x4d, 0x54, 0x68, 0x64, 0, 0, 0, 6, 0, 0, 0, 1, TICKS >> 8, TICKS & 255, 0x4d, 0x54, 0x72, 0x6b, 0, 0, 0, 0]);
  head.writeUInt32BE(body.length, 18);
  return Buffer.concat([head, Buffer.from(body)]);
}

// How far each note starts from the nearest place of its module's grid, in frames of the song's own clock.
function timing(notes, player) {
  const span = Math.floor(Number(beats) * beat + 0.5), place = beat / player.steps, offset = Number(from) * beat;
  const errors = notes.map((n) => { const at = offset + n.due % span; return Math.abs(at - Math.round(at / place) * place); });
  return { notes: notes.length, repeated: notes.filter((n) => n.held).length, worstMilliseconds: Math.max(0, ...errors) * 1000 / RATE };
}

const folder = await mkdtemp(join(tmpdir(), 'notes-take-'));
try {
  const take = await play(folder);
  await writeFile(`${out}.wav`, wave(take.pcm));
  const modules = tracks.map((track, i) => ({ track: song.tracks[track].name, ...song.tracks[track].players[0], ...take.last[i], ...timing(take.notes[i], song.tracks[track].players[0]), pitches: take.notes[i].map((n) => n.pitch) }));
  for (const [i, track] of tracks.entries()) await writeFile(`${out}-${song.tracks[track].name.toLowerCase().replace(/[^a-z0-9]+/g, '-')}.mid`, midi(take.notes[i]));
  const report = { seconds: take.frames / RATE, lateBlocks: take.late, phases: take.states.map((s) => s.state).filter((s, i, all) => s !== all[i - 1]), modules };
  await writeFile(`${out}.json`, JSON.stringify(report, null, 1) + '\n');
  console.log(JSON.stringify(report));
} finally {
  await rename(folder, `${folder}.done`).then(() => rm(`${folder}.done`, { recursive: true, force: true }));
}
