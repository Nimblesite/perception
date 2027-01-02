// [DAW-HOST-FERROUI] [STUDIO-GOLDENS] Capture and verify Perception Studio goldens across every page,
// dialog, keymap, patch interaction and hand-written project in src/studio/tracks.
// Compares every emitted file (.access.txt today, plus .png once Nimblesite/osprey-native#53 ships).
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, cpSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { cpus } from 'node:os';
import { basename, join, resolve } from 'node:path';
import { projectExtension, projectFile } from './project-files.mjs';

const args = process.argv.slice(2);
const update = args.includes('--update');
const requirePng = args.includes('--require-png');
const host = args.find((a) => !a.startsWith('--'));
assert(host, 'usage: node scripts/make/studio-goldens.mjs <ferroui-host-bin> [--update] [--require-png]');

const root = process.cwd();
const machine = resolve(root, 'src/osprey/packages/signal_flow/signal_flow.machine.json');
const goldensDir = resolve(root, 'src/studio/goldens/ferroui');
const tracksDir = resolve(root, 'src/studio/tracks');
// The songs as git has them, so a song being written in this checkout never reaches a golden.
const git = (...words) => {
  const ran = spawnSync('git', words, { cwd: tracksDir, encoding: 'utf8', maxBuffer: 1 << 28 });
  assert.equal(ran.status, 0, ran.stderr);
  return ran.stdout;
};
const songs = git('ls-files', '.').split('\n').filter((f) => f.endsWith(projectExtension) && !f.includes('/')).sort();
const songText = (song) => git('show', `:./${song}`);

// One fixed place, emptied first: the app shows file paths (songs, keymaps) and the goldens must not vary with them.
const work = '/tmp/perception-studio-goldens';
rmSync(work, { recursive: true, force: true });
mkdirSync(work, { recursive: true });
const shots = join(work, 'shots');
const songCopies = join(work, 'tracks');
mkdirSync(shots, { recursive: true });
mkdirSync(songCopies, { recursive: true });

// The window's size, told to the host and to the app, so the first frame is already laid out for it.
const openingSize = '1152x756';

// studio-pages shows the keymap path under HOME in its PNG goldens, so it keeps work/home; all other
// journeys use isolated work/homes/<id> directories so every journey runs in parallel without colliding.
const fixedHome = join(work, 'home');
const homesDir = join(work, 'homes');
mkdirSync(homesDir, { recursive: true });

function runJourney(home, scriptPath, outDir, extraArgs = []) {
  rmSync(home, { recursive: true, force: true });
  mkdirSync(home, { recursive: true });
  return new Promise((done, fail) => {
    const child = spawn(host, ['--machine', machine, '--window', openingSize, ...extraArgs, '--self-test', scriptPath, outDir, '--headless'], {
      cwd: root,
      env: {
        ...process.env,
        HOME: home,
        USERPROFILE: home,
        XDG_CONFIG_HOME: join(home, '.config'),
        OSPREY_NATIVE_TITLE: 'Perception Studio',
        OSPREY_NATIVE_WINDOW: openingSize,
        OSPREY_NATIVE_APPEARANCE: 'dark',
      },
    });
    let out = '', err = '';
    child.stdout.on('data', (chunk) => { out += chunk; });
    child.stderr.on('data', (chunk) => { err += chunk; });
    const timer = setTimeout(() => { child.kill('SIGKILL'); fail(Error(`${scriptPath} timed out after 120s\n${err}\n${out}`)); }, 120_000);
    child.once('error', (error) => { clearTimeout(timer); fail(error); });
    child.once('close', (status, signal) => {
      clearTimeout(timer);
      if (status !== 0) fail(Error(`${scriptPath} failed (status ${status}, signal ${signal}):\n${err}\n${out}`));
      else done();
    });
  });
}

async function runPool(tasks, concurrency) {
  let next = 0;
  const worker = async () => { while (next < tasks.length) await tasks[next++](); };
  await Promise.all(Array.from({ length: Math.min(concurrency, tasks.length) }, worker));
}

// The lines an access golden lost and gained, so a mismatch on CI says what changed.
function accessDiff(file) {
  if (!file.endsWith('.access.txt')) return '';
  const before = readFileSync(join(goldensDir, file), 'utf8').split('\n');
  const after = readFileSync(join(shots, file), 'utf8').split('\n');
  const lost = before.filter((line) => !after.includes(line)).map((line) => `\n    - ${line}`);
  const gained = after.filter((line) => !before.includes(line)).map((line) => `\n    + ${line}`);
  return [...lost, ...gained].join('');
}

function stagedSong(song) {
  const copy = join(songCopies, song);
  writeFileSync(copy, songText(song));
  return copy;
}

try {
  // 0. Empty startup canvas built from scratch (4 shots).
  const emptyScript = join(work, 'empty-studio.json');
  writeFileSync(emptyScript, JSON.stringify({
    steps: [
      { wait: 'Modules' },
      { shot: 'empty-studio' },
      { invoke: 'Modules' },
      { shot: 'empty-studio-modules' },
      { invoke: 'Add Sine oscillator' },
      { wait: 'Canvas Oscillator 0' },
      { shot: 'empty-studio-with-sine' },
      { invoke: 'Modules' },
      { invoke: 'Add Audio Output' },
      { wait: 'Canvas Audio Output 1' },
      { invoke: 'Canvas output 0:0' },
      { invoke: 'Canvas input 1:0' },
      { wait: 'Cable 0:0 to 1:0' },
      { shot: 'empty-studio-wired' },
    ],
  }, null, 2));
  // [DAW-PROJECT-START] The installed app's launchers open no song: the Timeline asks for one.
  const startScript = join(work, 'start.json');
  writeFileSync(startScript, JSON.stringify({ steps: [{ wait: 'Open song' }, { gone: 'Play' }, { shot: 'start-no-song' }, { invoke: 'Bus routing' }, { wait: 'Open song' }] }, null, 2));
  const studioPages = resolve(root, 'src/studio/goldens/journeys/studio-pages.json');
  const journeys = [
    [emptyScript, ['--empty']],
    [startScript, ['--timeline']],
    [resolve(root, 'src/studio/self-test.json'), []],
    [resolve(root, 'src/studio/goldens/journeys/instrument-mode.json'), []],
    [resolve(root, 'src/studio/goldens/journeys/patch-window.json'), ['--song', stagedSong(projectFile('codex-version'))]],
    [studioPages, ['--song', stagedSong(projectFile('codex-version'))]],
    [resolve(root, 'src/studio/goldens/journeys/errors.json'), ['--song', join(songCopies, projectFile('gone'))]],
  ];
  // 3. Every remaining hand-written song across Timeline, its first patch and Bus routing (+ Patch sends on silt-relay).
  for (const song of songs) {
    if (song === projectFile('codex-version')) continue;
    const slug = basename(song, projectExtension);
    // View → Track Patch opens the first track's patch in its own window; shoot that window (osprey-native#65).
    const first = JSON.parse(songText(song)).tracks[0].name;
    const steps = [
      { wait: 'Timeline' },
      { invoke: 'Timeline' },
      // Until the host reports the window's size the page is laid out 940 points tall, with room for a fifth track.
      { gone: 'Track 5' },
      { shot: `${slug}-timeline` },
      { invoke: 'Track Patch' },
      { shot: [`${slug}-patch`, `Patch — ${first}`] },
      { invoke: 'Instrument mode' },
      { shot: [`${slug}-instrument`, `Patch — ${first}`] },
      { invoke: 'Patch mode' },
      { invoke: 'Bus routing' },
      { shot: `${slug}-mix` },
    ];
    if (slug === 'silt-relay') {
      steps.push(
        { invoke: 'Scroll tracks down' },
        { shot: 'silt-relay-mix-scrolled' },
      );
    }
    const script = join(work, `${slug}.json`);
    writeFileSync(script, JSON.stringify({ steps }, null, 2));
    journeys.push([script, ['--song', stagedSong(song)]]);
  }
  const workers = Math.max(1, Math.min(cpus().length, 6));
  await runPool(journeys.map(([script, extra], idx) => () => runJourney(script === studioPages ? fixedHome : join(homesDir, String(idx)), script, shots, extra)), workers);

  const produced = readdirSync(shots).sort();
  const accessFiles = produced.filter((f) => f.endsWith('.access.txt'));
  const pngFiles = produced.filter((f) => f.endsWith('.png'));
  assert(accessFiles.length >= 70, `Expected at least 70 golden shots, got ${accessFiles.length}`);
  for (const file of accessFiles) {
    const text = readFileSync(join(shots, file), 'utf8');
    assert(text.trim().length > 0 && !text.includes('diagnostics:'), `${file} is empty or has host diagnostics:\n${text}`);
  }
  if (requirePng) {
    assert.equal(pngFiles.length, accessFiles.length, `Expected ${accessFiles.length} PNG goldens, got ${pngFiles.length}`);
  }

  if (update) {
    mkdirSync(goldensDir, { recursive: true });
    for (const file of readdirSync(goldensDir)) {
      if (file.endsWith('.access.txt') || (pngFiles.length > 0 && file.endsWith('.png'))) rmSync(join(goldensDir, file));
    }
    for (const file of produced) copyFileSync(join(shots, file), join(goldensDir, file));
    console.log(`Updated ${accessFiles.length} access goldens and ${pngFiles.length} PNG goldens in ${goldensDir}`);
  } else {
    const expected = readdirSync(goldensDir).filter((f) => f.endsWith('.access.txt') || f.endsWith('.png')).sort();
    const diffs = [];
    for (const file of new Set([...expected, ...produced])) {
      if (!expected.includes(file)) { diffs.push(`extra shot: ${file}`); continue; }
      if (!produced.includes(file)) { diffs.push(`missing shot: ${file}`); continue; }
      if (!readFileSync(join(goldensDir, file)).equals(readFileSync(join(shots, file)))) diffs.push(`changed golden: ${file}${accessDiff(file)}`);
    }
    // What this run drew is kept, so a change can be looked at and accepted from a CI artifact.
    if (diffs.length > 0) cpSync(shots, resolve(root, 'target/studio-goldens'), { recursive: true });
    assert.equal(diffs.length, 0, `Studio golden mismatch:\n  ${diffs.join('\n  ')}`);
    console.log(`PASS ${accessFiles.length} access goldens, ${pngFiles.length} PNG goldens`);
  }
} finally {
  rmSync(work, { recursive: true, force: true });
}
