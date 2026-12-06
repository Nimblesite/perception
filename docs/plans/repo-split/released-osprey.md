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
- [ ] `make _perception-hunt` and CI's hunt use the released tarball's `libosprey_runtime_klee_{gc,arc}.bc` with KLEE from brew. ospreylang verified this on v0.36.0, so it isn't blocked.
- [x] Bump to osprey v0.37.1 (39f6149, carrying the fix for osprey#467): `--check --warnings-as-errors` on `src/studio/test` takes about 36 s, down from about 6 min.
- [ ] Packages come from the registry: `osprey.toml` `[dependencies]` replace every `../osprey/packages/...` source root, and `osprey.lock` is committed. Interim (9db775e): `scripts/packages/osprey.lock` pins native, graphics, json and uitest, and `scripts/osprey-packages.sh` fetches them with the released `osprey-pkg` (v0.3.0) and lays them where the source roots point, because plain `osprey` doesn't resolve `[dependencies]` yet. `signal-flow` e1.r2 is locked too; e1.r3 adds `signal_flow.machine.json`.
- [ ] Pin `scripts/osprey-native-version` and its SHA-256, and add the compatibility gate.
- [ ] Bring back `daw-events-headless`, `daw-profile` and `daw-video` through the released `osprey-native`. They drove FerroUI's Cargo source and were deleted when the workspace went; they return once osprey-native ships the `studio_events`, `daw_events` and `daw_profile` probes and a windowed journey driver.
- [x] Delete `scripts/workspace.sh`, the `paths` file and every workspace step in CI: every target and CI job runs from the checkout root. `scripts/osprey-packages.sh` stays: it fetches the locked registry packages with the released `osprey-pkg`.
- [ ] Drop the proof fetches (`scripts/proof/proof-kernel.sh`, the `osprey-syntax` git dependency of `src/synth/proofs/reflect`) once ospreylang ships a released proof kit.

## Blockers

As of 2026-12-06 08:10 AEDT; PR #9 goes green once both are cleared.

| Blocker | Owner | Unblocks |
|---|---|---|
| `@osprey/signal-flow` e1.r3, which adds `signal_flow.machine.json`. e1.r2 is locked (6f5fbdd, granted `io/files` and `io/terminal`), so every project lints and builds, but Studio's bundle and 4 canary journeys need the machine: `signalflow::App::theme` and the editor's scenes read it (with upstream's machine, `src/studio/test` passes 48 of 49 on macOS, the other needing a local worker). It needs the user's passkey | osprey-packages, user | Studio's bundle and the canary on PR #9 |
| `osprey-native` v0.2.2 on brew and scoop. v0.2.0 failed on linux-arm64 and v0.2.1 on the Windows CRLF pin; v0.2.2 is tagged only after osprey-native #19's CI and its full-release rehearsal are green | osprey-native | the canary's macOS smoke test, Studio's bundle job and the compatibility gate |
| PNG assets can't be published to the registry (osprey-packages#126), so `src/studio/skins` (every skin image signal-flow's machine draws, the logo among them) is Perception's own copy, checked against osprey-native's LFS objects | osprey-packages | dropping the vendored skins |
| A released proof kit. `synth-proofs` fetches the proof kernel's batch checker (`scripts/proof/proof-kernel.sh`) and `osprey-syntax` (`src/synth/proofs/reflect`) at the pinned tag: no release ships either. Tracked as osprey#501 | ospreylang | [SYNTH-DSP-PROOFS] with no source fetch |
| Publishing `@osprey/osc` and `@osprey/synth` from CI (`.github/workflows/registry-release.yml`) with osprey-pkg v0.3.0, after PR #9 merges | osprey-packages | `@osprey/synth` |
