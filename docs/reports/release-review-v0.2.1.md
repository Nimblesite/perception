# Release review: v0.2.1 (`v0.2.0..e9d8666`)

This is an adversarial review of all 13 changed files (+97 / −23) in PR #7 [DAW-HEADER] [CI-LINT].

## Findings

No regressions.

## What was checked

- **Header icons.** The `icon` function is byte-identical to v0.1.0's, so the Track patch and Bus routing icons are drawn as designed again.
  - The new `header_icons.ospml` journey fails on v0.2.0 (48/49 tests pass) and passes on the fix (49/49).
  - It pins every stroke and disc at both scale 1.0 and `patchScale`.
- **`Stdin::reported`.** It now takes its text as an argument. All 3 hunt drivers pass `input ()`, so each still reads the symbolic standard input as before. Hunt (KLEE) passes in CI.
- **Lint.** Five manifests (2 synth hunts, the OSC hunt, OSC tests and synth tests) now set `unexampled-export = "deny"`, where they had `allow`. That makes the lint stricter.
  - The two new examples pass `--doctests`.
- **Weakened tests.** None.
  - No test was removed or skipped.
  - `scripts/coverage-thresholds.json` and `ci.yml` are unchanged.
  - Main CI passes on every job.
