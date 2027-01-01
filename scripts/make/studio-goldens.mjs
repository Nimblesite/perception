// [DAW-HOST-FERROUI] [STUDIO-GOLDENS] Capture and verify Perception Studio goldens across every page,
// dialog, keymap, patch interaction and hand-written project in src/studio/tracks.
// Compares every emitted file (.access.txt today, plus .png once Nimblesite/osprey-native#53 ships).
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { copyFileSync, cpSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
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

// Every journey starts from an empty home at one fixed path, for the same reason.
const fixedHome = join(work, 'home');

function runJourney(scriptPath, outDir, extraArgs = []) {
  const home = fixedHome;
  rmSync(home, { recursive: true, force: true });
  mkdirSync(home, { recursive: true });
  const res = spawnSync(host, ['--machine', machine, '--window', openingSize, ...extraArgs, '--self-test', scriptPath, outDir, '--headless'], {
    cwd: root,
    encoding: 'utf8',
    timeout: 120_000,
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
  assert.equal(res.status, 0, `${scriptPath} failed (status ${res.status}, signal ${res.signal}${res.error ? `, ${res.error.message}` : ''}):\n${res.stderr}\n${res.stdout}`);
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
  runJourney(emptyScript, shots, ['--empty']);
  // 1. Standalone Patch editor editing journey (11 shots).
  runJourney(resolve(root, 'src/studio/self-test.json'), shots);
  // [STUDIO-INSTRUMENT-MODES] The starter patch played as an instrument: a knob turned, undone, and back to the patch (5 shots).
  runJourney(resolve(root, 'src/studio/goldens/journeys/instrument-mode.json'), shots);
  // [STUDIO-ROUTING-EDITOR] [DAW-ZOOM-PAN-CONTROLS] A module added, zoomed and fitted in a track's own patch window (5 shots).
  runJourney(resolve(root, 'src/studio/goldens/journeys/patch-window.json'), shots, ['--song', stagedSong(projectFile('codex-version'))]);
  // 2. Full multi-page Studio journey on codex-version (Timeline, Patch, Mix, live edits, dialogs, keymaps).
  runJourney(resolve(root, 'src/studio/goldens/journeys/studio-pages.json'), shots, ['--song', stagedSong(projectFile('codex-version'))]);
  // [DAW-ERRORS] A song file that is not there: the error button, and the list open on that error (2 shots).
  runJourney(resolve(root, 'src/studio/goldens/journeys/errors.json'), shots, ['--song', join(songCopies, projectFile('gone'))]);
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
    runJourney(script, shots, ['--song', stagedSong(song)]);
  }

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
