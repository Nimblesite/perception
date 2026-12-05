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
- [ ] `make` and CI use `scripts/osprey-compiler.sh` and no longer build the compiler from source.
- [ ] `scripts/make/perception.mk` stands alone: it no longer includes ospreylang's `Makefile`, and has no `_runtime_*`, `COMPILER_BUILD`, `_check_programs`, `_app-suite` or `PROOF_BATCH_TARGETS`. The runtimes come in the compiler's tarball.
- [ ] `make _perception-hunt` and CI's hunt use the released tarball's `libosprey_runtime_klee_{gc,arc}.bc` with KLEE from brew. ospreylang verified this on v0.36.0, so it isn't blocked.
- [ ] Bump to osprey v0.37.0 (the fix for osprey#467, tag targeted for 2026-12-04 12:00 UTC), measure `--check --warnings-as-errors` (the fix for osprey#467) and send osprey-lead the wall time. If it is still over 2 minutes, #467 is reopened.
- [ ] Packages come from the registry: `osprey.toml` `[dependencies]` replace every `../osprey/packages/...` source root, and `osprey.lock` is committed.
- [ ] Pin `scripts/osprey-native-version` and its SHA-256, and add the compatibility gate.
- [ ] Delete `scripts/workspace.sh`, `scripts/osprey-packages.sh`, the `paths` file and every workspace step in CI, in the PR where the last blocker clears.

## Blockers

| Blocker | Owner | Unblocks |
|---|---|---|
| osprey-native v0.1.2 is cancelled because it still carried the banned `packages` kit. The first release is v0.2.0, published by `release.yml` (`kits`, `kits-windows`, `publish`, `brew`, `scoop`). `BREW_SCOOP_PAT` is available to it as an organization secret (2026-12-04 09:36 UTC). Its journey needs the registry serving native, graphics and json | osprey-native, user actions | the FerroUI host |
| osprey-native v0.2.0 is live about 2 hours after the registry serves graphics and json (`@osprey/native` already resolves with osprey-pkg v0.2.1, and `@osprey/graphics` is the first `resolution.missing-package`). `@osprey/graphics` was rebound to Nimblesite/osprey and sits in quarantine until 2026-12-05 10:18:59 UTC, so osprey-native commits to v0.2.0 being live by 12:30 UTC on 2026-12-05 (or 2 hours after graphics and json are both served, if the user lifts the quarantine early). json alone isn't enough: `@osprey/native` depends on `@osprey/graphics` epoch 1: FerroUI `--machine` and `--smoke --journey <jsonl>` (exit 0 and a last line `smoke ok (N steps)`; otherwise non-zero and `smoke failed: step N: ...`), plus `kits.json` recording each kit's `osprey` version | osprey-native | the canary's macOS smoke test and the compatibility gate |
| osprey-native v0.2.0 (also by 2026-12-04 13:00 UTC) adds `--self-test <journey> <out> --headless`, `--empty`, `--vst-worker` passthrough, `--live-processes`, `--defer-processes` and `--bundle`. Windowed `--self-test` with PNG shots needs a new FerroUI window driver and ships in v0.3.0 by 2026-12-05 09:00 UTC; until then a windowed run fails by name | osprey-native | every headless host journey (v0.2.0); windowed journeys (v0.3.0) |
| `@osprey/signal_flow`, `uitest`, `graphics` and `json` on packages-api (all 404 at 2026-12-04 10:40 UTC). PR #73 is deployed. graphics is bound and quarantined until 2026-12-05 10:18:59 UTC. json, signal_flow and uitest still need the user to bind each package, passkey-sign its release, and approve it (the user is the only active reviewer) | ospreylang (osprey-lead-3), user action | removing `scripts/osprey-packages.sh` |
| `@osprey/native` on packages-api with `host/` (`entry.ospml`, `slices.ospml`). e1.r2 is served (sha256:7b3bf632…). e1.r5 (signed 09:14 UTC) needs only the user's approval as reviewer. Studio no longer needs `host/`, because it owns `src/studio/entry.ospml`. osprey-native's v0.2.0 journey can't go green until the registry serves native, graphics and json | osprey-native, user approval | Studio's entry; FerroUI v0.2.0 |
| Perception's own `@osprey/osc` and `@osprey/synth` are bound to Perception's `main`, and the registry-release environment is live. Publishing from CI waits for osprey-pkg v0.3.0, which numbers releases automatically. It has no date yet, because its upstream proof run was cancelled. The caller draft is in osprey-packages `docs/DEPLOY.md` | osprey-packages | `.github/workflows/registry-release.yml` |
| Chain as of 2026-12-04 22:07 UTC. The user had `graphics`, `signal_flow` and `uitest` moved from ospreylang to osprey-native (ospreylang 3b5f94e05). osprey v0.37.0 now waits on green CI and on osprey-native PR #11 merging; PR #11 waits on `osprey-pkg lock` resolving graphics; graphics is quarantined until 2026-12-05 10:19 UTC, and it is still bound to Nimblesite/osprey, so it may need rebinding. Perception refused fetching the moved packages from osprey-native's source | ospreylang, osprey-native, osprey-packages | v0.37.0, FerroUI v0.2.0 |
| Actions publishing (2026-12-05 03:07 UTC): json via osprey PR #483, and graphics, signal_flow and uitest via osprey-native PR #12, both using `registry-release.yml` with osprey-pkg v0.2.1 `publish --ci`. Registry #89 is merged, and its deploy waits on the user's `gcloud` login. A package bound for the first time has no quarantine, so json, signal_flow and uitest can serve once the deploy is done and the user approves. Rebinding graphics would mean another 24h, so it stays bound to Nimblesite/osprey and is published at 10:19 UTC from an older `main` commit that still has its folder (the registry accepts any ancestor of the bound branch tip). json also needs the user's passkey for its grant | ospreylang, osprey-native, osprey-packages, user | every registry package |
| A released Lean proof checker. `synth-proofs` today needs ospreylang's Lean tools lakefile, the `src/osprey/examples/proof/batch` checker and the `osprey-syntax` crate behind `synth_proof`; the released `osprey math` accepts only its own dialect. ospreylang refuses it as a new feature while it is stabilising; it is tracked as osprey#481, which only the user can prioritise | ospreylang, user priority | [SYNTH-DSP-PROOFS] without the workspace |
