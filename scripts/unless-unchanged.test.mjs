// [BUILD-UNCHANGED] A build is skipped only when nothing it reads has changed, and two askers share one build.
import assert from 'node:assert/strict';
import { execFile, execFileSync } from 'node:child_process';
import { appendFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { promisify } from 'node:util';

const script = new URL('unless-unchanged.sh', import.meta.url).pathname;

const room = () => {
  const root = mkdtempSync(join(tmpdir(), 'unless-unchanged-'));
  mkdirSync(join(root, 'src', 'tracks'), { recursive: true });
  writeFileSync(join(root, 'src', 'one.ospml'), 'one');
  writeFileSync(join(root, 'src', 'two.ospml'), 'two');
  const at = (...names) => join(root, ...names);
  const command = (key, build) => [script, 'thing', at('out'), key, at('src'), '--', 'bash', '-c', build];
  const options = { env: { ...process.env, UNCHANGED_STAMPS: at('stamps') } };
  const build = `echo built >> "${at('log')}"; cp "${at('src', 'one.ospml')}" "${at('out')}"`;
  const count = () => (existsSync(at('log')) ? readFileSync(at('log'), 'utf8').trim().split('\n').length : 0);
  const run = (key = 'k', what = build) => execFileSync('bash', command(key, what), { ...options, stdio: 'pipe' });
  const start = (what) => promisify(execFile)('bash', command('k', what), options);
  return { root, at, build, count, run, start };
};

test('only a changed source, key, command or a missing output builds again', () => {
  const { root, at, build, count, run } = room();
  const builds = (want, ...how) => {
    run(...how);
    assert.equal(count(), want);
    run(...how);
    assert.equal(count(), want, 'the same build again is skipped');
  };
  builds(1);
  appendFileSync(at('src', 'one.ospml'), '!');
  builds(2);
  assert.equal(readFileSync(at('out'), 'utf8'), 'one!');
  // [SYNTH-DSP-PROOFS-GENERATED] The compiler generates Osprey from the formula files.
  writeFileSync(at('src', 'formula.lean'), 'def damping := 1');
  builds(3);
  writeFileSync(at('src', 'formula.lean'), 'def damping := 2');
  builds(4);
  renameSync(at('src', 'two.ospml'), at('src', 'three.ospml'));
  builds(5);
  rmSync(at('src', 'three.ospml'));
  builds(6);
  builds(7, 'another compiler');
  builds(8, 'k', `${build}; true`);
  rmSync(at('out'));
  builds(9, 'k', `${build}; true`);
  writeFileSync(at('src', 'tracks', 'song.json'), '{}');
  run('k', `${build}; true`);
  assert.equal(count(), 9, 'a saved song is no source of the app');
  rmSync(root, { recursive: true });
});

test('a project is read as its osprey.toml and the source roots it lists, and nothing else', () => {
  const { root, at, count } = room();
  mkdirSync(at('app', 'lib'), { recursive: true });
  writeFileSync(at('app', 'main.ospml'), 'main');
  writeFileSync(at('app', 'lib', 'deep.ospml'), 'deep');
  writeFileSync(at('app', 'osprey.toml'), 'name = "x.ospml"\nsource_roots = ["main.ospml", "lib",\n  "../src/one.ospml"]\nentry = "main.ospml"\n');
  const ask = (want, file) => {
    if (file) appendFileSync(file, '!');
    execFileSync('bash', [script, 'thing', at('out'), 'k', at('app', 'osprey.toml'), '--', 'bash', '-c', `echo built >> "${at('log')}"; touch "${at('out')}"`],
      { env: { ...process.env, UNCHANGED_STAMPS: at('stamps') }, stdio: 'pipe' });
    assert.equal(count(), want, file);
  };
  ask(1);
  ask(1, at('src', 'two.ospml'));
  ask(2, at('src', 'one.ospml'));
  ask(3, at('app', 'main.ospml'));
  ask(4, at('app', 'lib', 'deep.ospml'));
  ask(5, at('app', 'osprey.toml'));
  ask(5);
  writeFileSync(at('app', 'osprey.toml'), 'source_roots = ["main.ospml"]\nentry = "absent.ospml"\n[lints]\nx = ["y"]\n');
  ask(6);
  ask(6, at('app', 'lib', 'deep.ospml'));
  ask(7, at('app', 'main.ospml'));
  rmSync(root, { recursive: true });
});

test('a failed build, or a source edited while it runs, is built again', () => {
  const { root, at, build, count, run } = room();
  assert.throws(() => run('k', `${build}; exit 3`), { status: 3 });
  assert.throws(() => run('k', `${build}; exit 3`), { status: 3 });
  assert.equal(count(), 2);
  const editing = `${build}; [ -e "${at('edited')}" ] || { touch "${at('edited')}"; echo late >> "${at('src', 'one.ospml')}"; }`;
  run('k', editing);
  run('k', editing);
  assert.equal(count(), 4);
  assert.match(readFileSync(at('out'), 'utf8'), /late/);
  run('k', editing);
  assert.equal(count(), 4);
  rmSync(root, { recursive: true });
});

test('two askers at once share one build', { skip: process.platform === 'win32' }, async () => {
  const { root, build, count, start } = room();
  await Promise.all([start(`sleep 0.25; ${build}`), start(`sleep 0.25; ${build}`), start(`sleep 0.25; ${build}`)]);
  assert.equal(count(), 1);
  rmSync(root, { recursive: true });
});
