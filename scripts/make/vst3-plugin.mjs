// [STUDIO-VST-SOUND] Plays Perception Modular in a real VST3 host (the worker) and requires the samples Studio renders for the same notes.
// Usage: node scripts/make/vst3-plugin.mjs <Perception Modular.vst3> <osprey-vst-worker or vst3-host.py> <daw>
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { projectFile } from './project-files.mjs';

const [plugin, worker, daw] = process.argv.slice(2).map((path) => resolve(path));
const host = resolve('scripts/make/vst3-host.py');
const work = mkdtempSync(join(tmpdir(), 'vst3-plugin-'));
const run = (program, args, input) => spawnSync(...(program.endsWith('.py') ? ['python3', [program, ...args]] : [program, args]),
  { input, timeout: 120_000, maxBuffer: 1 << 28 });

// A chord, a key struck again while held, a note shorter than any block, and one left to ring: pitch, first frame, frames, velocity.
const notes = [[48, 0, 9000, 0.8], [55, 0, 7000, 0.6], [60, 130, 3000, 0.9], [60, 1600, 5000, 0.5], [67, 9000, 3, 1], [64, 12000, 6000, 0.7]];
const total = 24_000;
const keys = notes.flatMap(([pitch, from, frames, velocity]) => [[from, 1, pitch, velocity], [from + frames, 2, pitch, 0]])
  .sort((a, b) => a[0] - b[0] || b[1] - a[1]);

// One block as the worker's stream takes it: frames, keys, optional controls, then each key and control.
function block(from, frames, controls = []) {
  const mine = keys.filter(([at]) => at >= from && at < from + frames);
  const turns = controls.filter(([at]) => at >= from && at < from + frames);
  const bytes = Buffer.alloc(12 + mine.length * 24 + turns.length * 16);
  [frames, mine.length, turns.length].forEach((word, i) => bytes.writeUInt32LE(word, i * 4));
  mine.forEach(([at, kind, pitch, velocity], i) => {
    const start = 12 + i * 24;
    [kind, at - from, pitch, 0, i].forEach((word, j) => bytes.writeUInt32LE(word, start + j * 4));
    bytes.writeFloatLE(velocity, start + 20);
  });
  turns.forEach(([at, slot, value], i) => {
    const start = 12 + mine.length * 24 + i * 16;
    bytes.writeUInt32LE(slot, start);
    bytes.writeUInt32LE(at - from, start + 4);
    bytes.writeDoubleLE(value, start + 8);
  });
  return bytes;
}

// Both sides, interleaved, as the plug-in plays them in blocks of the `sizes`, over and over.
function played(id, sizes, controls = []) {
  const blocks = [];
  for (let from = 0, i = 0; from < total; from += sizes[i++ % sizes.length]) blocks.push([from, Math.min(sizes[i % sizes.length], total - from)]);
  const { status, stdout, stderr } = run(worker, ['stream', plugin, id], Buffer.concat(blocks.map(([from, frames]) => block(from, frames, controls))));
  assert.equal(status, 0, String(stderr));
  assert.deepEqual([0, 4, 8, 12].map((at) => stdout.readUInt32LE(at)), [0x3156534f, 0, 2, 1], 'no audio in, stereo out, MIDI in');
  const heard = new Float32Array(total * 2);
  let at = 16, into = 0;
  for (const [, frames] of blocks) {
    assert.equal(stdout.readUInt32LE(at), frames);
    for (let i = 0; i < frames * 2; i++) heard[into++] = stdout.readFloatLE(at + 8 + i * 4);
    at += 8 + frames * 8;
  }
  assert.equal(at, stdout.length);
  return heard;
}

// The samples of Studio's 32-bit float WAV.
function rendered() {
  const song = JSON.parse(readFileSync(join(plugin, 'Contents/Resources/patch.pcp')));
  const track = song.tracks[0];
  const beat = (frames) => frames * song.tempo / (60 * song.sampleRate);
  track.notes = notes.map(([pitch, from, frames, velocity]) => ({ pitch, start: beat(from), length: beat(frames), velocity }));
  Object.assign(track, { gain: 1, pan: 0, muted: false });
  song.cables = [{ fromBus: false, source: track.name, destination: '', level: 1 }];
  const file = join(work, projectFile('same-notes'));
  writeFileSync(file, JSON.stringify(song));
  const { status, stderr, stdout } = run(daw, [file, work]);
  assert.equal(status, 0, `${stderr}${stdout}`);
  const wav = readFileSync(join(work, 'song.wav'));
  const data = wav.indexOf('data') + 8;
  return Float32Array.from({ length: Math.min(total * 2, (wav.length - data) >> 2) }, (_, i) => wav.readFloatLE(data + i * 4));
}

try {
  const scan = run(worker, ['scan', plugin]);
  assert.equal(scan.status, 0, String(scan.stderr));
  const { id, name, categories } = JSON.parse(scan.stdout);
  assert.deepEqual([name, categories], ['Perception Modular', 'Instrument|Synth']);
  const studio = rendered();
  assert.ok(studio.some((x) => Math.abs(x) > 0.05), 'Studio renders the notes');
  for (const sizes of [[256], [64], [1, 7, 31, 256], [1]]) {
    const live = played(id, sizes);
    const off = studio.reduce((most, x, i) => Math.max(most, Math.abs(x - live[i])), 0);
    console.log(JSON.stringify({ event: 'vst3.sound', blocks: sizes, samples: studio.length, off }));
    assert.ok(studio.length > total && off < 1e-6, `blocks of ${sizes}: ${off} from Studio's samples`);
  }
  const described = run(worker, ['describe', plugin, id]);
  assert.equal(described.status, 0, String(described.stderr));
  const meta = JSON.parse(described.stdout);
  assert.equal(meta.inputs, 0);
  assert.equal(meta.outputs, 2);
  assert.equal(meta.notes, true);
  assert.ok(meta.parameters.length >= 6, `expected Comet choir parameters, got ${meta.parameters.length}`);
  assert.deepEqual(meta.parameters.slice(0, 3).map((p) => [p.id, p.name, p.automatable]), [
    [0, 'Brightness', true],
    [1, 'Morph', true],
    [2, 'Detune', true],
  ]);
  const stated = run(worker, ['verify-state', plugin, id]);
  assert.equal(stated.status, 0, String(stated.stderr));
  assert.match(String(stated.stdout), /vst\.state-restored/);
  const bright = played(id, [256], [[0, 0, 0.95]]);
  const shift = studio.reduce((most, x, i) => Math.max(most, Math.abs(x - bright[i])), 0);
  console.log(JSON.stringify({ event: 'vst3.automation', slot: 0, value: 0.95, shift }));
  assert.ok(shift > 0.01, `automating Brightness must change the rendered audio (max diff ${shift})`);
  // A two-way switch moves in one step, so a DAW offers it as two positions.
  const switched = join(work, 'Switched.vst3');
  cpSync(plugin, switched, { recursive: true });
  const patch = join(switched, 'Contents/Resources/patch.pcp');
  const song = JSON.parse(readFileSync(patch));
  song.tracks[0].instrument.routing.controls.slice(0, 3).forEach((control, i) => { control.steps = [2, 3, 0][i]; });
  writeFileSync(patch, JSON.stringify(song));
  const offered = run(host, ['describe', switched, id]);
  assert.equal(offered.status, 0, String(offered.stderr));
  assert.deepEqual(JSON.parse(offered.stdout).parameters.slice(0, 3).map((p) => p.steps), [1, 2, 0]);
} finally {
  rmSync(work, { recursive: true, force: true });
}
