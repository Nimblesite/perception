// [DAW-STORE-GIT-PLAYBACK] The song's git history never disturbs playback: play SECONDS of a song in real time through
// the production live renderer behind a two-packet device queue, first alone and then while every edit goes to the
// background saver (`daw keep`) with a slow git and a disk kept busy by another writer. Both plays must be the same
// audio, sample for sample, with no missed block, and every edit must be in the song's git history afterwards.
// `untimed` reports missed blocks without failing on them, for shared machines that stall on their own.
import { spawn, spawnSync } from 'node:child_process';
import { chmod, copyFile, mkdir, mkdtemp, open, readFile, rm, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { delimiter, join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { createInterface } from 'node:readline';
import { setTimeout as wait } from 'node:timers/promises';
import assert from 'node:assert/strict';
import { projectFile } from './project-files.mjs';

const Rate = 48_000, Queued = 2, EditEveryMs = 60, GitDelaySeconds = 0.25, DiskChunk = Buffer.alloc(16 << 20, 7);
const [program, song, seconds = '20', timing = 'timed'] = process.argv.slice(2);
assert(program && song, 'Pass the renderer and a project.');
const renderer = resolve(program);
const project = JSON.parse(await readFile(song, 'utf8'));
const beats = Number(seconds) * project.tempo / 60;

const framesOf = (wav) => (wav.length - wav.indexOf('data', 36) - 8) / 8;
const quantile = (values, q) => [...values].sort((a, b) => a - b)[Math.min(values.length - 1, Math.floor(values.length * q))];
const digits = (value) => Math.round(value * 10) / 10;

// Play in real time: a packet is asked for when the queue has room, and is late if the queue ran dry before it came.
async function played() {
  const folder = await mkdtemp(join(tmpdir(), 'daw-history-play-')), controls = join(folder, 'controls');
  try {
    await Promise.all([writeFile(controls + '.1', '1\n0\n'), writeFile(controls, '1\n'), writeFile(controls + '.loop', 'once\n'), writeFile(controls + '.pass', 'once\n')]);
    const player = spawn(renderer, [song, folder, '0', String(beats), 'live', controls], { stdio: ['pipe', 'pipe', 'inherit'], timeout: 300_000 });
    const exited = new Promise((done) => player.once('close', (code, signal) => done(signal ?? code)));
    const hash = createHash('sha256'), makes = [], spare = [], ends = [];
    let asked = performance.now(), dry = 0, missed = 0, packets = 0;
    for await (const line of createInterface({ input: player.stdout })) {
      const now = performance.now();
      if (line !== '!drain') {
        const wav = Buffer.from(line, 'hex');
        hash.update(wav.subarray(wav.indexOf('data', 36) + 8));
        makes.push(now - asked);
        if (packets >= Queued) { spare.push(dry - now); if (now > dry) missed += 1; }
        dry = Math.max(dry, now) + framesOf(wav) * 1000 / Rate;
        ends.push(dry);
        packets += 1;
        const room = ends.length > Queued - 1 ? ends[ends.length - Queued] - performance.now() : 0;
        if (room > 0) await wait(room);
      }
      asked = performance.now();
      player.stdin.write('next\n');
    }
    player.stdin.end();
    assert.equal(await exited, 0, 'The renderer stopped: ' + await readFile(join(folder, 'fault.txt'), 'utf8').catch(() => ''));
    return { packets, missed, makeMs: { middle: digits(quantile(makes, 0.5)), worst: digits(Math.max(...makes)) }, leastSpareMs: digits(Math.min(...spare)), sha256: hash.digest('hex') };
  } finally {
    await rm(folder, { recursive: true, force: true });
  }
}

// Edits as fast as a hand on a dial, one delivery to the saver at a time, as Studio sends them.
async function editing(home, path, state) {
  const environment = { ...process.env, PATH: join(home, 'bin') + delimiter + process.env.PATH };
  let waiting = [], number = 0;
  while (state.busy || waiting.length) {
    if (state.busy) for (let i = 0; i < 1 + state.lastMs / EditEveryMs; i++) {
      project.tracks[number % project.tracks.length].gain = 0.5 + (++number % 400) / 1000;
      waiting.push(JSON.stringify({ how: '', prompt: '', song: project }));
    }
    const start = performance.now();
    const saver = spawn(renderer, ['keep', path, renderer, '1500', '10000'], { env: environment, stdio: ['pipe', 'pipe', 'inherit'] });
    let said = '';
    saver.stdout.on('data', (chunk) => { said += chunk; });
    const closed = new Promise((done) => saver.once('close', done));
    saver.stdin.end(waiting.join('\n') + '\n');
    waiting = [];
    assert.equal(await closed, 0, said);
    assert.equal(said.trim(), '');
    state.lastMs = performance.now() - start;
    state.deliveries.push(state.lastMs);
    if (state.busy) await wait(EditEveryMs);
  }
  return number;
}

// Another program writing and syncing without a pause.
async function busyDisk(home, state) {
  const file = await open(join(home, 'busy'), 'w');
  for (; state.busy; state.written += 1) { await file.write(DiskChunk, 0, DiskChunk.length, 0); await file.sync(); }
  await file.close();
}

const home = await mkdtemp(join(tmpdir(), 'daw-history-'));
try {
  const path = join(home, projectFile('song')), git = join(home, 'bin', 'git');
  const real = spawnSync('sh', ['-c', 'command -v git'], { encoding: 'utf8' }).stdout.trim();
  await mkdir(join(home, 'bin'));
  await copyFile(song, path);
  await writeFile(git, `#!/bin/sh\nsleep ${GitDelaySeconds}\nexec "${real}" "$@"\n`);
  await chmod(git, 0o755);
  const alone = await played();
  const state = { busy: true, deliveries: [], lastMs: 0, written: 0 };
  const edits = editing(home, path, state), disk = busyDisk(home, state);
  const logging = await played();
  state.busy = false;
  const [count] = await Promise.all([edits, disk]);
  const repository = ['--git-dir', join(home, 'song', 'history', 'song.git')];
  const last = () => /Edits: \d+-(\d+)\s*$/.exec(spawnSync(real, [...repository, 'log', '-1', '--format=%B', 'main'], { encoding: 'utf8' }).stdout)?.[1];
  for (let tries = 0; last() !== String(count) && tries < 60; tries++) await wait(500);
  assert.equal(last(), String(count), 'Edits are missing from the history.');
  const held = spawnSync(real, [...repository, 'show', 'main:song.json'], { encoding: 'utf8', maxBuffer: 1 << 28 }).stdout;
  const committed = JSON.parse(held);
  const saved = JSON.parse(await readFile(path, 'utf8'));
  assert.deepEqual(committed, saved, 'The history does not hold the last edit.');
  assert.deepEqual(committed.tracks.map((track) => track.gain), project.tracks.map((track) => track.gain), 'The history lost the last track gains.');
  const commits = Number(spawnSync(real, [...repository, 'rev-list', '--count', 'main'], { encoding: 'utf8' }).stdout);
  console.log(JSON.stringify({ song, alone, logging, edits: count, commits, savesMs: { middle: digits(quantile(state.deliveries, 0.5)), worst: digits(Math.max(...state.deliveries)) }, otherWriterMiB: state.written * 16 }, null, 1));
  assert.equal(logging.sha256, alone.sha256, 'Logging changed the audio.');
  if (timing === 'timed') assert.equal(logging.missed, 0, 'Playback missed a block while edits were logged.');
} finally {
  await rm(home, { recursive: true, force: true });
}
