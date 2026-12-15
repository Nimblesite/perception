# Released Osprey only [REPO-SPLIT]

Perception builds, tests and ships with **released** Osprey artifacts and nothing else. No checkout of ospreylang or osprey-native is laid over this repository, no compiler or host is built from source, and no source is copied out of either repository. FerroUI is the only UI host, and GPUI is banned ([DAW-HOST-FERROUI]).

## Where each artifact comes from

| Artifact | Source | Pinned by |
|---|---|---|
| Osprey compiler and runtimes | brew `nimblesite/tap/osprey`, scoop, the VS Code extension, or `github.com/Nimblesite/osprey/releases/download/<tag>/osprey-<v>-<platform>.tar.gz` | `scripts/osprey-version`, plus a SHA-256 for each platform in `scripts/osprey-version.sha256`, checked before unpacking (`scripts/osprey-compiler.sh`) |
| FerroUI host | The `osprey-native` launcher (brew `nimblesite/tap/osprey-native`, scoop) fetches `osprey-host-ferroui-<platform>.tar.gz` from osprey-native's release ([NATIVE-KIT]) | `scripts/osprey-native-version` and the launcher's SHA-256. The launcher checks the kit against `kits.json` |
| `@osprey/signal_flow`, `uitest`, `graphics`, `json` | **The standard package manager only**: `osprey-pkg` from `packages-api.ospreylang.dev`, published by ospreylang | `osprey.toml` `[dependencies]` and `osprey.lock` digests |
| `@osprey/native` | **The standard package manager only**, published by osprey-native | the same |

🚫 **Banned** ([REPO-SPLIT-DISTRIBUTION](../../specs/ci/osprey-distribution.md)): packages from the compiler tarball's bundled `registry/`, from osprey-native's `packages` kit, or copied from either repository. Hosts come only from brew and scoop (`osprey-native` and its kits), because they hold binaries other than Osprey files.

**Compatibility gate.** CI fails, naming both versions, when `osprey --version` differs from the compiler version that the pinned launcher's `kits.json` records.

## Steps

- [x] GPUI banned. Every smoke test and host journey goes through `src/studio/ferroui.sh` (`osprey-native run --host ferroui`), and lint fails on any GPUI reference [DAW-HOST-FERROUI].
- [x] The FerroUI host contract is written down: [ferroui-host.md](../../specs/studio/ferroui-host.md).
- [x] The released compiler is pinned by version and SHA-256 and fetched by `scripts/osprey-compiler.sh`.
- [x] `make` and CI use `scripts/osprey-compiler.sh` and no longer build the compiler from source (`OSPREY_PREBUILT=1`; the native kits pin the released version [NATIVE-KIT-PIN], so a `0.0.0-dev` build can't run them).
- [x] `scripts/make/perception.mk` stands alone: it no longer includes ospreylang's `Makefile`, and has no `_runtime_*`, `COMPILER_BUILD`, `_check_programs`, `_app-suite` or `PROOF_BATCH_TARGETS`. The runtimes come in the compiler's tarball.
- [x] `make _perception-hunt` uses the released tarball's `$(BIN) hunt` (`libosprey_runtime_klee_{gc,arc}.bc`) with KLEE from brew (`scripts/make/perception.mk`, [CI-HUNT]); CI's hunt job is disabled at the user's direction (`.github/workflows/ci.yml`).
- [x] Bump to osprey v0.37.1 (39f6149, carrying the fix for osprey#467): `--check --warnings-as-errors` on `src/studio/test` takes about 36 s, down from about 6 min.
- [ ] Packages come from the registry: `osprey.toml` `[dependencies]` replace every `../osprey/packages/...` source root, and `osprey.lock` is committed. Interim (9db775e, updated through `b77a524`): `scripts/packages/osprey.lock` pins `@osprey/native` (e1.r11), `graphics`, `json`, `uitest` and `signal-flow` (e1.r6), and `scripts/osprey-packages.sh` fetches them with the released `osprey-pkg` (`scripts/osprey-pkg-version`, currently v0.9.3) and lays them where the source roots point, because plain `osprey` doesn't resolve `[dependencies]` yet; Studio itself resolves `[dependencies]` through `src/studio/osprey.toml` + `osprey.local.lock`.
- [ ] Pin `scripts/osprey-native-version` and its SHA-256, and add the compatibility gate.
- [ ] Bring back `daw-events-headless`, `daw-profile` and `daw-video` through the released `osprey-native`. They drove FerroUI's Cargo source and were deleted when the workspace went; they return once osprey-native ships the `studio_events`, `daw_events` and `daw_profile` probes and a windowed journey driver.
- [x] Delete `scripts/workspace.sh`, the `paths` file and every workspace step in CI: every target and CI job runs from the checkout root. `scripts/osprey-packages.sh` stays: it fetches the locked registry packages with the released `osprey-pkg`.
- [ ] Drop the proof fetches (`scripts/proof/proof-kernel.sh`, the `osprey-syntax` git dependency of `src/proofs/synth/reflect`) once ospreylang ships a released proof kit.

## Remaining blockers

Updated 2026-12-07 (after PR #9, PR #15 / v0.3.0, `@osprey/signal-flow` e1.r6, `@osprey/native` e1.r11, and `osprey-native` v0.6.0 shipped):

| Blocker | Owner | Unblocks |
|---|---|---|
| PNG assets can't be published to the registry (osprey-packages#126), so `src/studio/skins` (every skin image signal-flow's machine draws, the logo among them) is Perception's own copy, checked against osprey-native's LFS objects | osprey-packages | dropping the vendored skins |
| A released proof kit. `synth-proofs` fetches the proof kernel's batch checker (`scripts/proof/proof-kernel.sh`) and `osprey-syntax` (`src/proofs/synth/reflect`) at the pinned tag: no release ships either. Tracked as osprey#501 | ospreylang | [SYNTH-DSP-PROOFS] with no source fetch |
| Plain `osprey` / `osprey test` resolving `[dependencies]` natively across all sub-projects (today `src/studio` uses `osprey-pkg build`, while test/render/synth/osc sub-projects read laid `src/osprey/packages`) | ospreylang | retiring `scripts/osprey-packages.sh` and `scripts/packages/osprey.lock` |
| Publishing `@osprey/osc` and `@osprey/synth` from CI (`.github/workflows/registry-release.yml`) | osprey-packages | external consumers depending on `@osprey/synth` and `@osprey/osc` |

## Osprey 0.42 upgrade [REPO-SPLIT-OSPREY-042]

Osprey 0.42.1 with `osprey-native` v0.10.12, whose kits serve 0.42.1 only. Move to 0.43 once `osprey-native` ships kits for it. CI installs `osprey-native` from brew at a pinned commit of the tap (`TAP_COMMIT` in `.github/workflows/ci.yml`), because a kit serves one compiler version: move that commit and `scripts/osprey-version` together.

- [x] Bump `scripts/osprey-version`, `osprey-pkg` (v0.12.0) and the packages together: `native` r12, `graphics` r4, `json` r2, `signal-flow` r10. Re-lock with `osprey-pkg lock` in a copy of `scripts/packages`, and `osprey-pkg update` in `src/studio`
- [x] Apply the source changes from `parked/osprey-0.42-studio`: arithmetic faults are caught with `try`, and `input` returns an `Option`
- [x] Every project checks clean with `--warnings-as-errors`, and the tests, goldens and proofs pass
- [ ] Delete the tags `parked/osprey-0.42-studio` and `parked/osprey-0.41-upgrade` once this is on `main` and `osprey-native`'s CI no longer pins 1bab7e0
