<p align="center">
  <a href="https://perceptionsynth.studio/"><img src="docs/assets/readme-hero.svg" alt="Perception: the transparent modular DAW, written in Osprey" width="100%"></a>
</p>

<p align="center">
  <a href="https://perceptionsynth.studio/"><b>Website</b></a> ·
  <a href="https://perceptionsynth.studio/learn/">Learn</a> ·
  <a href="https://github.com/Nimblesite/perception/releases/latest">Latest release</a> ·
  <a href="docs/specs/README.md">Specs</a> ·
  <a href="docs/plans/studio/studio.md">Plan</a> ·
  <a href="https://www.ospreylang.dev/">Osprey language</a>
</p>

<p align="center">
  <img src="docs/assets/perception-studio.gif" alt="Perception Studio opening tracks' patches: additive partials through a smoother, FM, a modal bank and a bowed-string waveguide" width="100%">
</p>

## What this is

**A DAW you can see all the way through.** Every sound in Perception is a patch you can open. That includes oscillators, filters, physical models, spectral processors, dynamics, EQ and hosted VST3 plug-ins. You can read the Osprey source behind each module, and the DSP comes with formal proofs. Everything that reads untrusted input (project files, plug-in documents, OSC packets, WAV files) is hunted with KLEE symbolic execution (`make _perception-hunt`).

<table>
  <tr>
    <td width="33%" valign="top"><b>🎛️ Modular patching</b><br>Cable sources, effects, modulators and MIDI generators on one canvas, in a window per track.</td>
    <td width="33%" valign="top"><b>🎼 Timeline and mix</b><br>Tracks, piano roll, buses, sends, a limiter, compressor, 8-band EQ and multiband dynamics.</td>
    <td width="33%" valign="top"><b>✅ Proven DSP</b><br>Lean proofs of the transforms and kernels. Every journey test checks its output against an analytic oracle.</td>
  </tr>
  <tr>
    <td valign="top"><b>🔌 VST3, isolated</b><br>Perception Modular runs plug-ins in a separate worker, so a crash never takes the song down.</td>
    <td valign="top"><b>📡 Open Sound Control</b><br>A bounds-checked OSC 1.0 codec. Every track and bus control is an address.</td>
    <td valign="top"><b>🖥️ Native everywhere</b><br>The FerroUI GPU host on macOS, WinUI on Windows, and headless for tests.</td>
  </tr>
</table>

## What lives here

| Path | What it is |
|---|---|
| `src/studio` | Perception Studio: the DAW, the patch editor, the song renderer, its journeys and the website |
| `src/synth` | `@osprey/synth`: components, the graph, the DSP kernels, dynamics and EQ |
| `src/osc` | `@osprey/osc`: OSC 1.0 packets as checked values |
| `src/toolchain/hosts/synth_vst` | Perception Modular, the isolated VST3 worker |
| `src/studio/tracks` | The songs, every note written by hand |
| `docs` | [Specs](docs/specs/README.md), [plans](docs/plans/studio/studio.md), designs ([timeline](docs/designs/studio-timeline/README.md), [device](docs/designs/studio-device/README.md)) and [messaging](docs/messaging/perception%20messaging.md) |

`@osprey/signal_flow`, `native`, `graphics`, `json` and `uitest` are standard packages from the Osprey registry, pinned by `scripts/packages/osprey.lock`. Perception moved out of [ospreylang](https://github.com/Nimblesite/osprey) in the [repository split](https://github.com/Nimblesite/osprey/blob/main/docs/plans/repo-split.md) and uses only released Osprey ([plan](docs/plans/repo-split/released-osprey.md)).

## Build and test

Files keep their ospreylang paths. Every target first runs `scripts/workspace.sh`. It checks ospreylang out at the tag in `scripts/osprey-version` into `~/.cache/perception/workspace`, outside the checkout so editors never index it, then lays this repository over it and fetches the locked packages with the released `osprey-pkg` (`scripts/osprey-packages.sh`). The root `paths` file lists what this repository owns, and ospreylang's CI reads it there.

| Command | What it does |
|---|---|
| `make studio` | Installs Perception Studio.app in /Applications (macOS); `SONG=<project.json>` opens a project |
| `make test` | The canary: synth and Studio journeys, the song renderer and, on macOS, the host smoke replay |
| `make lint` | Every check but the tests: warnings as errors, formatting, paths, duplication |
| `make ci` | Fetches the released compiler at `scripts/osprey-version`, lints, runs the canary, then builds the website |
| `make website` | Builds the website into `src/studio/website/_site` |
| `make help` | Every target. Rarely used ones start with `_`, e.g. `make _synth-vst`, `make _daw-profile` |

CI runs three phases, once each:

1. Build and check: every program compiles, lint passes, the website builds.
2. The canary on Linux and macOS with line coverage, the synthesis proofs, the VST3 worker, Light Orchestra and Perception Studio's app bundle.
3. The coverage gate: `scripts/coverage.mjs` checks against `scripts/coverage-thresholds.json`, which only goes up.

ospreylang lays this repository's `main` with `scripts/ci/downstream.sh` and runs the canary on every build. A broken canary is fixed here first.

Images and films are stored in Git LFS (`.gitattributes`); run `git lfs install` once before cloning.
