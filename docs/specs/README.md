# Perception specifications

What Perception is, who it is for and how it is described come from the [Perception messaging](../messaging/perception%20messaging.md); these specifications state the requirements behind it. [All Osprey specification subjects](https://github.com/Nimblesite/osprey/blob/main/docs/specs/README.md).

**Perception Studio** is a modular synth daw (Studio *is* the daw, one app), and a VST3 host. Two more ways to play a patch are specified but not built: inside another daw as the **Perception Modular** VST3 plug-in, and on a device that runs it with no computer. All of it is built on the synth package `@osprey/synth`; the package never depends on Perception. The synthesis engine must get much faster, most of all on the device: see [DEVICE-PERF](device/device.md).

## Synth package `@osprey/synth`

- [Graph, signals and rendering](synth/graph.md) [SYNTH] [SYNTH-GRAPH] [SYNTH-GRAPH-API] [SYNTH-SIGNALS] [SYNTH-RENDER]
- [DSP, spectral processing and formula melodies](synth/dsp.md) [SYNTH-DSP] [SYNTH-DSP-PROOFS-GENERATED] [SYNTH-DSP-PROOFS-MUTANTS] [SYNTH-DSP-PROOFS-FAKES] [SYNTH-SPECTRAL] [SYNTH-FORMULA-NOTES]
- [VST3 hosting and hosted graphs](synth/vst-hosting.md) [SYNTH-HOST-VST] [SYNTH-HOST-MIDI-OSCILLATOR-RELEASE] [SYNTH-HOST-STREAM]
- [Grains and advanced synthesis](synth/advanced.md) [SYNTH-ADVANCED] [SYNTH-ADVANCED-GRAINS-PLAYBACK] [SYNTH-ADVANCED-GRAINS-SCHEDULING] [SYNTH-ADVANCED-GRAINS-IMPORT] [SYNTH-ADVANCED-BUILT] [SYNTH-ADVANCED-LEARNED]
- [GPU synthesis](synth/gpu.md) [SYNTH-GPU]
- [Research sources](synth/research.md) [SYNTH-RESEARCH]

## Perception Studio

- [Perception Studio](studio/studio.md) [DAW]. Read [what track, patch, channel and bus mean](studio/studio.md#-critical-a-track-is-not-a-channel-daw-terms-) first [DAW-TERMS]
- [AI notes: a note model that plays a sound source live](studio/live-notes.md) [LIVE-NOTES]
- [Spectral Goldens: check how a song sounds without listening](studio/spectral-goldens.md) [DAW-GOLDENS]
- [Patch editor and instrument builder](studio/patch-editor.md) [STUDIO-ROUTING-EDITOR] [STUDIO-INSTRUMENT]
- [Plug-in data: see, repoint and remap a VST3](studio/plugin-data.md) [STUDIO-PLUGIN-DATA]
- [Perception Modular: one patch as a VST3 plug-in](studio/vst3-instrument.md) [STUDIO-VST]
- [How Studio uses the synth package](studio/package.md) [PERCEPTION-SYNTH]
- [Prompting: the prompt box, voice and any ACP agent](studio/prompting.md) [PROMPT-BOX] [PROMPT-TOOLS] [PROMPT-VOICE] [PROMPT-AGENT-ACP]
- [Singing: say a line, hear it sung](studio/singing.md) [SINGING-DESK] [SINGING-MELODY] [SINGING-MODELS] [SINGING-ADAPTER]
- [Filming Studio, and the macOS package](studio/recording.md) [STUDIO-RECORD] [STUDIO-RECORD-SOUND] [MACOS]
- [FerroUI host contract](studio/ferroui-host.md) [DAW-HOST-FERROUI] [DAW-HOST-FERROUI-CONTRACT]

## Perception device

- [Device, firmware and engine](device/device.md) [DEVICE-PERF] [DEVICE]
- [Hardware](device/hardware.md) [DEVICE-HW]

The device is compiled with the [embedded targets](https://github.com/Nimblesite/osprey/blob/main/docs/specs/compiler/EmbeddedTargets.md).

## Pocket Orchestra

- [Pocket Orchestra](orchestra/pocket-orchestra.md) [ORCHESTRA]

## Continuous integration

- [Lint, hunt and CI jobs](ci/ci.md) [CI] [CI-LINT] [CI-HUNT] [CI-JOBS]
- [Continuous integration and releases: a release is the Mac, Windows and Linux installers](ci/ci.md) [CI] [RELEASE-INSTALLERS]
- [Incremental builds](ci/builds.md) [BUILD-INCREMENTAL] [BUILD-UNCHANGED] [BUILD-INCREMENTAL-COMPILER]
- [Released Osprey distribution](ci/osprey-distribution.md) [REPO-SPLIT-DISTRIBUTION]

## Delivery plans

- [Plan index: the backlog of plans, and the open bugs, each most important first](../plans/README.md) [PLAN-INDEX] [PLAN-INDEX-GRAPH]
- [Perception Studio](../plans/studio/studio.md) · [Spectral Goldens](../plans/studio/spectral-goldens.md) · [plug-in data](../plans/studio/plugin-data.md) · [advanced synthesis](../plans/synth/advanced.md) · [one engine (done)](../plans/synth/one-engine.md) · [released Osprey](../plans/repo-split/released-osprey.md) · [device](../plans/device/device.md) · [Pocket Orchestra](../plans/orchestra/pocket-orchestra.md)
