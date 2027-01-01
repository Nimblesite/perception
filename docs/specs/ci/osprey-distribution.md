# How Perception gets Osprey [REPO-SPLIT-DISTRIBUTION]

## 🚨 CRITICAL: PACKAGES COME ONLY FROM THE PACKAGE MANAGER; HOSTS COME ONLY FROM BREW AND SCOOP 🚨

Perception is fully decoupled from the ospreylang and osprey-native repositories. It takes only released artifacts, each through the one channel that matches what it contains.

| What | The only legal channel | Why |
|---|---|---|
| **Osprey packages** (`@osprey/native`, `graphics`, `json`, `signal_flow`, `uitest` and any other) | The standard package manager: `osprey.toml` `[dependencies]`, resolved by `osprey-pkg` from `packages-api.ospreylang.dev` and locked by digest in `osprey.lock` [REPO-SPLIT-PACKAGES] | A package is Osprey source. Source is what the package manager is for. |
| **Hosts** (FerroUI, and any other native host) | brew `nimblesite/tap/osprey-native` and scoop `osprey-native`: the launcher and the host kits it fetches from osprey-native's GitHub Release. CI pins the tap commit whose osprey-native matches `scripts/osprey-version` [REPO-SPLIT-HOSTS] | A host holds native binaries other than Osprey files, which the package registry refuses. |
| **The compiler and its runtimes** | brew `nimblesite/tap/osprey`, scoop `osprey`, the VS Code extension, or the Osprey GitHub release tarball, pinned by version and SHA-256 [REPO-SPLIT-COMPILER] | It is a native binary. |

## Banned

- 🚫 **Packages from anywhere but the package manager.** That bans the package registry the compiler tarball bundles (`osprey-<v>-<platform>/registry/@osprey/...`), osprey-native's `packages` kit, a sparse checkout or copy of `src/osprey/packages` from ospreylang, and any vendored copy.
- 🚫 **Hosts from anywhere but brew and scoop.** That bans building a host from source, and taking a host from the package registry.
- 🚫 **Any checkout, overlay, fetch or copy of the ospreylang or osprey-native source.** That includes the deleted `scripts/workspace.sh` and `paths` overlay. Two exceptions, for tools no Osprey release ships yet. `scripts/osprey-source.sh` alone fetches their files, at a pinned tag, into a cache outside this repository; `osprey-syntax` comes through Cargo. **The issue graph** ([PLAN-INDEX-GRAPH](../../plans/README.md#the-graph-plan-index-graph)): `scripts/issue-graph.sh` runs Osprey's generator, which its spec keeps out of the registry. **The proofs**, until ospreylang ships a released proof kit: `make _guarantees` fetches the `bounded` judge (`scripts/proof/guarantees.sh`), `make _synth-proofs` fetches the proof kernel's own files (`scripts/proof/proof-kernel.sh`) and `osprey-syntax` (`src/proofs/synth/reflect/Cargo.toml`), and `make _ir-lean-proofs` fetches IR to Lean (`@osprey/ir-lean`, `@osprey/xdsl`, `LlvmSubset`; `scripts/proof/ir-lean.sh`), all at the pinned tag.
- 🚫 **Building the compiler or its runtimes from source.**
- 🚫 **GPUI** is banned, in any form ([DAW-HOST-FERROUI]).

The work to reach this, and what each step is blocked on, is in [the released-Osprey plan](../../plans/repo-split/released-osprey.md).
