# What Perception needs from the FerroUI host [DAW-HOST-FERROUI-CONTRACT]

Perception runs on osprey-native's released FerroUI kit and on nothing else ([DAW-HOST-FERROUI]). The kit is started through `src/studio/ferroui.sh`, which runs `osprey-native run --host ferroui -- <args>` from `src/studio`, or through `FERROUI_HOST` when that is set.

Every flag below is one the retired, banned GPUI host already had. The reference implementation is in osprey-native: `src/toolchain/hosts/gpui/src/self_test.rs`, `smoke.rs`, `smoke_replay_tests.rs` and `bundle.sh`. The FerroUI kit has to match it exactly, with GPUI's names changed to FerroUI's.

## Flags

| Flag | Semantics | Used by |
|---|---|---|
| `--machine <machine.json>` | The signal-flow machine the app drives (`src/osprey/packages/signal_flow/signal_flow.machine.json`). | every call |
| `--smoke --journey <file.jsonl>` | Windowless replay of the JSONL journey through the host boundary. Exits 0 when every `expect` holds; otherwise exits non-zero with the failing line on stderr. | the canary, `src/studio/run.sh --smoke` |
| `--self-test <journey.json> <out-dir>` | Runs the step journey. Writes `<out-dir>/<shot>.png` for each `shot` step. Exits 0 when every step succeeds; otherwise exits non-zero with the step and its reason (for example `nothing offers "Go"`). | `build.py --design-test` and `--studio-test`, `spectrum.mjs`, `editors.mjs` |
| `--headless` | Runs `--self-test` with no window. | headless journeys |
| `--empty` | Opens with an empty patch rather than the default one. | Modular and spectrum journeys |
| `--vst-worker <path>` | Passed to the app as an app argument. It is Perception's own, so the host need not interpret it. | Modular and spectrum journeys |
| `--live-processes`, `--defer-processes` | Process-input adapter modes: start child processes live, or defer them until the first frame in headless runs. They belong to the generic host process adapter. | Modular and spectrum journeys |
| `--bundle <out-dir> <Name> <bundle-id> <icon.png> <machine.json> [plist-fragment]` | As the banned GPUI host's `bundle.sh`. Writes `<out-dir>/<Name>.app` with the icon, and bakes the host's window settings into its launcher. The host reads `OSPREY_NATIVE_TITLE`, `OSPREY_NATIVE_WINDOW`, `OSPREY_NATIVE_APPEARANCE` and `OSPREY_NATIVE_CHROME`; Perception's own launcher (`launcher.sh`) sets the first three, and `bundle-check.sh` pins them. Prints the bundle's path as its **last line** of stdout. Perception then copies `osprey-vst-worker` into `Contents/MacOS` and writes `osprey-arguments.json` there. | `src/studio/run.sh` |

## File formats

- **Smoke journey: `src/studio/smoke.jsonl`.**
  - A line that starts with `//` is a comment. Every other line is `{"send": <event or null>, "expect": {...}}`.
  - `send` is either `null`, which observes the first frame, or `{"frame": <seconds>}`, or a key or touch event as in `smoke_replay_tests.rs`.
  - `expect` can hold `root`, `text.contains` and `diagnostics`.
- **Self-test journey: `src/studio/self-test.json` and the scripts that generate journeys.**
  - The file is `{"steps": [...]}`. Each step is a one-key object: `wait`, `gone`, `invoke`, `context`, `choose`, `key`, `shot` and `frames` take a string; `type` takes `[field, value]`; `drag` takes `[label, dx, dy]`.
  - The fields are as in `self_test.rs`.

## What the scripts read

- Only exit codes (0 passes, anything else fails) and the PNG shots.
- `--bundle`'s last stdout line.
- The VST worker's own recordings, which are Perception's and are written by its recording worker.
