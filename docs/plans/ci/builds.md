# Incremental builds plan [BUILD-INCREMENTAL]

Spec: [builds.md](../../specs/ci/builds.md). Issue: [#76](https://github.com/Nimblesite/perception/issues/76).

## This repository [BUILD-UNCHANGED]

- [x] Write `scripts/unless-unchanged.sh`, with tests for changed, renamed and deleted sources, failed builds, edits during a build and simultaneous builds
- [x] Use it for the renderer and the app, compiled at the same time
- [x] Take each program's inputs from its `source_roots`, so an edit to a screen leaves the renderer alone
- [x] Compile the app once: `osprey-native` checks it with `osprey-pkg build`, then compiles it again from nothing
- [ ] Use it for the test programs, so a suite whose sources are unchanged runs without compiling
- [ ] Split `src/studio/test` into suites that compile and run side by side, with every journey kept
- [ ] Record the time of each row of the spec's table in #76
- [x] Compile and run only chosen journeys: `scripts/studio-journey.py`

## The Osprey compiler [BUILD-INCREMENTAL-COMPILER]

- [x] Ask for automatic incremental builds in [osprey#1011](https://github.com/Nimblesite/osprey/issues/1011)
- [x] Move to `osprey-native` 0.15.0 and Osprey 0.51.2, so one compiler builds the app, the renderer and the tests
- [ ] Take the release that fixes the two functions sampled in osprey#1011: `resolve_field_uses` in the type checker and `ProgramTypes::specialized` in code generation
- [ ] Adopt the first release with incremental builds, and measure it against the spec's targets
