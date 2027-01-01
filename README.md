<p align="center">
  <a href="https://perceptionsynth.studio/"><img src="docs/assets/readme-hero.svg" alt="Perception: the transparent modular DAW, written in Osprey" width="100%"></a>
</p>

<p align="center">
  <a href="https://perceptionsynth.studio/"><b>Website</b></a> ·
  <a href="https://perceptionsynth.studio/learn/">Learn</a> ·
  <a href="https://perceptionsynth.studio/download/"><b>Download for Mac, Windows and Linux</b></a> ·
  <a href="docs/specs/README.md">Specs</a> ·
  <a href="docs/plans/studio/studio.md">Plan</a> ·
  <a href="https://www.ospreylang.dev/">Osprey language</a>
</p>

<p align="center">
  <img src="docs/assets/perception-studio.gif" alt="Perception Studio opening tracks' patches: additive partials through a smoother, FM, a modal bank and a bowed-string waveguide" width="100%">
</p>

## What this is

**A DAW you can see all the way through.** Every sound in Perception is a patch you can open. That includes oscillators, filters, physical models, spectral processors, dynamics, EQ and hosted VST3 plug-ins. You can read the Osprey source behind each module, and the DSP comes with formal proofs. Everything that reads untrusted input (project files, plug-in documents, OSC packets, WAV files) is hunted with KLEE symbolic execution (`make _perception-hunt`, [src/studio/hunt](src/studio/hunt/README.md)).

<table>
  <tr>
    <td width="33%" valign="top"><b>🎛️ Modular patching</b><br>Cable sources, effects, modulators and MIDI generators on one canvas, in a window per track.</td>
    <td width="33%" valign="top"><b>🎼 Timeline and mix</b><br>Tracks, piano roll, buses, a cable for every connection, a limiter, compressor, 8-band EQ and multiband dynamics.</td>
    <td width="33%" valign="top"><b>✅ Proven DSP</b><br><a href="src/proofs/README.md">Lean proofs</a> of the transforms and kernels. Every journey test checks its output against an analytic oracle.</td>
  </tr>
  <tr>
    <td valign="top"><b>🔌 VST3, isolated</b><br>Your plug-ins run in a separate worker, so a crash never takes the song down.</td>
    <td valign="top"><b>📡 Open Sound Control</b><br>A bounds-checked OSC 1.0 codec. Every track and bus control is an address.</td>
    <td valign="top"><b>🖥️ Native everywhere</b><br>The FerroUI GPU host on macOS, Windows and Linux, and headless for tests.</td>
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

`@osprey/signal-flow`, `native`, `graphics`, `json` and `uitest` are standard packages from the Osprey registry, pinned by `scripts/packages/osprey.lock`. Perception moved out of [ospreylang](https://github.com/Nimblesite/osprey) in the [repository split](https://github.com/Nimblesite/osprey/blob/main/docs/plans/repo-split.md) and uses only released Osprey ([plan](docs/plans/repo-split/released-osprey.md)).

## Install

[Download the installer](https://perceptionsynth.studio/download/) for Mac, Windows or Linux. On a Mac, macOS blocks the first launch because the app isn't notarized yet (we're working on it): [how to open it](https://perceptionsynth.studio/download/#install-on-a-mac). Every [release](docs/specs/ci/ci.md) is those three installers. You need nothing below unless you work on Perception itself.

## Build and test

Work on it from any device: [the dev container](.devcontainer/README.md) is the Linux machine CI runs on, and [CLOUD-SETUP.md](CLOUD-SETUP.md) sets the repository up in Claude's cloud.

Everything builds from this checkout with released Osprey only: the compiler at `scripts/osprey-version` (`scripts/osprey-compiler.sh`), the locked packages fetched by the released `osprey-pkg` into the gitignored `src/osprey/packages` (`make packages`), and the FerroUI host from brew or scoop. Until ospreylang ships a released proof kit, `make _synth-proofs` and `make _ir-lean-proofs` alone fetch the pinned proof kernel, `osprey-syntax` and IR to Lean.

| Command | What it does |
|---|---|
| `make studio` | Installs Perception Studio.app in /Applications (macOS); `SONG=<project.pcp>` opens a project |
| `make _daw-history-playback` | Plays a song alone, then while it is edited and logged to git, and fails on any missed block or changed sample |
| `make test` | The canary: OSC, synth, Studio and Light Orchestra journeys, the ARC song renderer and, on macOS, the FerroUI smoke and golden replays |
| `make lint` | Every check but the tests: warnings as errors, formatting, duplication |
| `make ci` | Fetches the released compiler at `scripts/osprey-version`, lints, runs the canary, then builds the website |
| `make website` | Builds the website and runs it at <http://localhost:8080> with live reload; `PORT=<n>` picks another port |
| `make help` | Every target. Rarely used ones start with `_`, e.g. `make _synth-vst`, `make _synth-proofs`, `make _ir-lean-proofs` |

GitHub CI (`.github/workflows/ci.yml`) runs three phases, once each:

1. Build and check: every program compiles, lint passes, the website builds.
2. The canary on Linux and macOS with line coverage, the synthesis proofs, the VST3 worker, Light Orchestra and Perception Studio's live playback & app bundle.
3. The coverage gate: `scripts/coverage.mjs` checks against `scripts/coverage-thresholds.json`, which only goes up.

ospreylang lays this repository's `main` with ospreylang's `scripts/ci/downstream.sh` and runs the canary on every build. A broken canary is fixed here first.

Images and films are stored in Git LFS (`.gitattributes`); run `git lfs install` once before cloning.
