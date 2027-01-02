// [CI-JOBS] Verifies change-based CI routing skips unaffected suites and never drops affected or unknown ones.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { ALL_JOBS, classify } from './ci-changes.mjs';

const enabled = (files, opts) => {
  const res = classify(files, opts);
  return Object.keys(res).filter((k) => res[k]).sort();
};

test('docs, plans, agent rules and release workflow edits skip all heavy suites', () => {
  assert.deepEqual(enabled(['AGENTS.md', 'docs/specs/ci/ci.md', 'docs/plans/README.md', '.agents/skills/release/SKILL.md', 'src/studio/tracks/samples/README.md']), []);
  assert.deepEqual(enabled(['.github/workflows/release.yml', 'scripts/release.test.mjs', 'scripts/lint.sh', '.deslop.toml']), []);
});

test('website markdown and asset edits build only the website, while website package changes also test Light Orchestra', () => {
  assert.deepEqual(enabled(['src/studio/website/src/blog/grain-clouds.md', 'src/studio/website/src/index.njk']), ['website']);
  assert.deepEqual(enabled(['src/studio/website/package-lock.json']), ['orchestra', 'packages', 'website']);
  assert.deepEqual(enabled(['docs/specs/synth/modules/filters.md']), ['website']);
  assert.deepEqual(enabled(['scripts/module-specs.mjs']), ['website']);
  assert.deepEqual(enabled(['scripts/modules-open', 'docs/specs/synth/dsp.md']), []);
});

test('isolated subsystems trigger only the suites that depend on them', () => {
  assert.deepEqual(enabled(['src/proofs/synth/ProductionAudio.lean.in', 'scripts/proof/generated.sh']), ['osprey_lint', 'packages', 'proofs']);
  assert.deepEqual(enabled(['src/toolchain/hosts/synth_vst/build.py']), ['packages', 'studio', 'vst']);
  assert.deepEqual(enabled(['src/toolchain/hosts/swift/orchestra/Audio.swift']), ['canary', 'orchestra', 'osprey_lint', 'packages']);
  assert.deepEqual(enabled(['src/studio/windows/installer.nsi', 'scripts/installers/windows.sh']), ['packages', 'win_installer']);
  assert.deepEqual(enabled(['src/studio/linux/launch.sh', 'scripts/installers/linux-check.sh']), ['linux_installer', 'packages']);
  assert.deepEqual(enabled(['scripts/installers/macos.sh']), ['packages', 'studio']);
  assert.deepEqual(enabled(['scripts/installers/vst3-macos.sh']), ['packages', 'vst']);
  assert.deepEqual(enabled(['scripts/installers/apple-sign.sh']), ['packages', 'studio', 'vst']);
  assert.deepEqual(enabled(['src/studio/plugin/windows/installer.nsi', 'scripts/installers/vst3-windows.sh']), ['packages', 'win_installer']);
  assert.deepEqual(enabled(['src/studio/plugin/main.ospml', 'scripts/installers/vst3.py', 'scripts/make/vst3-plugin.mjs', 'scripts/make/vst3-host.py']), ['osprey_lint', 'packages', 'vst', 'win_installer']);
  assert.deepEqual(enabled(['src/studio/goldens/ferroui/empty-studio.png']), ['packages', 'studio']);
  assert.deepEqual(enabled(['src/studio/test/song_history.ospml']), ['canary', 'osprey_lint', 'packages']);
});

test('core DSP and Studio source edits run every dependent suite', () => {
  assert.deepEqual(enabled(['src/synth/src/eq_math.ospml']), ['canary', 'linux_installer', 'orchestra', 'osprey_lint', 'packages', 'proofs', 'studio', 'win_installer']);
  assert.deepEqual(enabled(['src/studio/src/arrange_math.ospml']), ['canary', 'linux_installer', 'osprey_lint', 'packages', 'proofs', 'studio', 'win_installer']);
  assert.deepEqual(enabled(['src/studio/render/conductor.ospml']), ['canary', 'linux_installer', 'osprey_lint', 'packages', 'studio', 'win_installer']);
});

test('core CI, toolchain pins, unknown files and --all fail safe by enabling every suite', () => {
  const everything = [...ALL_JOBS, 'packages'].sort();
  assert.deepEqual(enabled([], { all: true }), everything);
  assert.deepEqual(enabled(['.github/workflows/ci.yml']), everything);
  assert.deepEqual(enabled(['scripts/osprey-version']), everything);
  assert.deepEqual(enabled(['scripts/make/perception.mk']), everything);
  assert.deepEqual(enabled(['brand-new-top-level-file.xyz']), everything);
});
