# Continuous integration [CI]

## Lint [CI-LINT]

Every Perception project (`src/osc`, `src/osc/tests`, `src/synth`, `src/synth/tests`, `src/studio`, `src/studio/render`, `src/studio/test` and each hunt driver) is checked with `osprey --check --warnings-as-errors`. One warning fails `make lint`, `make ci` and the CI build phase. A warning is fixed in the source. It is never silenced: no `--no-warnings`, no `[lints]` level lowered to `allow` or `info`, except where a specification sets that level ([DOC-EXPORT-EXAMPLE-REQUIRED]: applications allow `unexampled-export`; the synth package denies it).

Every Osprey source under `src/osc`, `src/synth`, `src/studio` and `src/osprey/examples/pocket_orchestra` is formatted: `osprey fmt --check` with the compiler at `scripts/osprey-version` fails on any file it would change. `make fmt` is not a target; run `osprey fmt src/osc src/synth src/studio src/osprey/examples/pocket_orchestra`.

`scripts/make/perception.mk` stands alone (it no longer includes ospreylang's `Makefile` [REPO-SPLIT-DISTRIBUTION]). Every project's `osprey.toml` is verified against `LINT_PROJECTS` so no project silently escapes `--warnings-as-errors`.

`scripts/lint.sh` checks the rest of the checkout at pinned tool versions (through `uvx`), so a laptop and CI agree:

| Check | Tool |
|---|---|
| Every Osprey project is in `LINT_PROJECTS`, so `perception-lint` checks it with warnings as errors | `git ls-files`, `make` |
| No build reads ospreylang's tree (its workspace, compiler sources or FerroUI's Cargo source) [REPO-SPLIT-DISTRIBUTION] | `git grep` |
| Every workflow `uses:` resolves to a published tag or branch (`astral-sh/setup-uv@v10` never existed and failed CI before any step ran) | `git ls-remote` |
| Shell scripts | shellcheck 0.11.0 |
| Python lint and format | ruff 0.15.17 |
| C, C++ and Objective-C++ format (`.clang-format`) | clang-format 23.1.5 |
| JavaScript parses | `node --check` |
| Duplication at or under `.deslop.toml`'s ceiling, which only goes down | deslop |

`make lint` runs both halves; `make ci` and the CI build phase run them before any test.

## Hunt [CI-HUNT]

`make _perception-hunt` runs [`osprey hunt`](https://www.ospreylang.dev/docs/hunt/) (KLEE symbolic execution) on every driver in `HUNT_DRIVERS` (`scripts/make/perception.mk`). A driver is a small program under `src/osc/hunt/`, `src/synth/hunt/` or `src/studio/hunt/` that reads standard input (each byte one above the value it stands for, so a zero byte, which ends standard input, is reachable) and hands it to code that reads untrusted bytes, both whole and spliced into an input that is otherwise valid so the search starts past the first check:

| Driver | Reads | Through |
|---|---|---|
| `src/synth/hunt/wave` | A WAV file: raw, behind a RIFF header, and as format fields plus samples | `WaveImport::decode` |
| `src/synth/hunt/worker` | A VST3 worker reply: PCM words and a clip behind a valid handshake | `PcmWords`, `HostResponses::clip` |
| `src/studio/hunt/project` | A song project: the whole file, and its tempo, meter, decay and pitch | `SongFiles::decode` |
| `src/studio/hunt/plugin` | The worker's class inventory, folder inventory and descriptor | `PluginDocuments` |
| `src/osc/hunt/packet` | An OSC datagram: raw, behind an address, behind the tags `,ifsb`, and as a bundle's elements | `Osc::decode`, `Osc::encode` |
| `src/studio/hunt/osc` | An OSC datagram routed to OSC in modules: raw, as a note's pitch and velocity, and as a control's number and value | `OscRoutes::received` |

The gate fails on a finding of any verdict (reproduced, KLEE-only or unmodelled), on a driver that fails to build and on a driver that completes no path within `HUNT_TIME`. Paths cut at the budget do not fail it: an empty report is not a proof, and what must hold for every input is proved ([SYNTH-DSP-PROOFS]). KLEE concretises floats, so numeric code keeps its oracle tests. Code that parses bytes from a file, a worker or the network lands with a driver. A finding is fixed test-first: the input becomes a journey assertion before the fix (the first run found that a bare JSON number opened as an untitled project at 0 bpm; `emptyProjectJourney`). Drivers are linted like every other project ([CI-LINT]).

## Windows [CI-WINDOWS]

Every script runs from Git Bash on Windows. What differs there lives in one file, `scripts/platform.sh`: native executables end in `.exe` (the compiler, the proof kernel's checkers), and a search path that a native tool reads (`LEAN_PATH`) joins Windows-form directories with `;`. A make target that needs the Mac (`ditto`, `open`, `afplay`, the Swift hosts, or IR that only targets Darwin) starts with `$(MACOS_ONLY)`, so on any other platform it refuses with a reason instead of failing partway. Native code compiled on Windows needs `--memory=arc` and MinGW's runtime libraries.

## Jobs [CI-JOBS]

Build (compile every program, lint everything but Osprey, website — whose site-local CSS/JS URLs carry content hashes [WEBSITE-ASSET-VERSIONS]) beside Lint Osprey (every project with warnings as errors, heaviest first) → in parallel: the canary on Linux and macOS with coverage (`make test` / `perception.mk canary` [REPO-SPLIT-CANARY], also run by ospreylang on every build), the synthesis proofs, the VST3 worker on macOS ([SYNTH-HOST-VST]), Perception Studio's app bundle on macOS (`make _studio-bundle` in the released FerroUI host, checked by `src/studio/bundle-check.sh` [DAW-HOST-FERROUI]) and Light Orchestra on macOS (its audio ring raced under the address and undefined-behaviour sanitizers, then the native server driven by Chromium and WebKit phone browsers with the PCM captured; its three journeys run in the canary) → the coverage gate. `CI` is the one required check and passes only when every job does. Every job uses the released compiler at `scripts/osprey-version` and the registry packages in `scripts/packages/osprey.lock` [REPO-SPLIT-DISTRIBUTION]. The hunt is out of CI at the user's direction and runs locally ([CI-HUNT]).
