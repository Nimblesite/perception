# Release review: v0.3.0 (`v0.2.1..bc5e30e`)

An adversarial review of PR #9 (released Osprey only: registry-valid manifests, `make studio` on the released compiler) against v0.2.1.

## Findings

1. 🔴 **The installed app opened no song and had no renderer** [DAW-MACOS-INSTALL]. The bundle depended on osprey-native's `--bundle` launcher, which hard-codes absolute paths from the build machine. A copy in `/Applications` ran nothing of its own. `make studio SONG=…` ignored `SONG`.
   - **Fixed in PR #10.** `src/studio/launcher.sh` resolves everything from the bundle and seeds the example project into Application Support on first launch.
   - **Pinned by `bundle-check.sh`.** It moves a copy to another folder and launches it from `/` with its own `HOME`. It asserts that every argument points inside the bundle, that the first launch seeds the project, that edits are kept and that `--song` takes precedence.
   - The osprey-native maintainers were asked to make `--bundle` relocatable (v0.2.3).
2. 🔴 **Prism skin PNGs are missing from the registry's `@osprey/signal-flow`.** e1.r4 ships `signal_flow.machine.json` but no PNG assets, because the registry can't publish binary files (Nimblesite/osprey-packages#126, open). Prism-skinned panels render without their art.
   - This blocks the v0.3.0 tag until a signal-flow release that includes the PNGs is published through GitHub Actions.

## What was checked

- **Manifests.** Studio's `osprey.toml` is registry-shaped: source roots inside the project, dependency capabilities granted. The local `osc` and `synth` packages come in through `osprey.local.toml` overrides. `osprey-pkg fetch` and `build` pass in CI.
- **CI.** A single `packages` job fetches once; every other job lays the packages from the cache. `build` and `lint` need that job, and the `ci` aggregate requires it. No gate, `if:` or timeout was weakened.
- **Weakened tests.** None. No test was removed or skipped, and `scripts/coverage-thresholds.json` is unchanged.
- **Not reviewed.** The Windows kit journey, which is blocked on Nimblesite/osprey#492.
