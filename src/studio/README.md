# Perception Studio

A digital audio workstation on the FerroUI host: one song project, shown as a timeline, a mix and a
patch per track. Every track's sound is a patch you edit in Perception Studio, and everything (notes, mix and patches)
is saved in the one project file. [Specification](../../docs/specs/studio/studio.md) ·
[Designs](../../docs/designs/studio-timeline/README.md) · [Patch editor](../../docs/specs/studio/patch-editor.md#patch-editor-studio-routing-editor) ·
[Crash hunt](hunt/README.md) · [Proofs](../proofs/README.md)

```sh
make studio                              # installs /Applications/Perception Studio.app for Spotlight
make _daw-render SONG=src/studio/tracks/codex-version.pcp  # renders SONG to target/daw/<project>/song.wav
make _daw-play                           # plays that WAV; never renders
make _daw-master-test                    # proves 9 audible bars in real time through the macOS audio device
make _daw-playback-rate                  # proves real-time streaming & faster-than-real-time WAV across all 11 songs
make test                                # synth + Studio host-free journeys, renderer, and 93 Studio goldens
bash src/studio/run.sh --goldens         # diffs all 93 headless FerroUI journeys against goldens/ferroui
bash src/studio/run.sh --update-goldens  # regenerates every golden in goldens/ferroui
make _synth-vst                          # Perception Modular against real SDK plug-ins, headless
make _synth-headless                     # standalone Patch editor self-test headless
make _synth-vst-ui-headless              # native menu against real plug-ins and workers
```

| Page | What it does |
| --- | --- |
| ![Timeline](goldens/ferroui/timeline-codex.png) | **Timeline.** One lane per track across the song, and a two-bar piano roll of the selected track. Tap a lane to select the track at that bar. Use the rail at the right of the lanes to reach the next seven tracks. Tap a track name or the Patch tab to edit its sound. View → Keyboard opens the playable keys. |
| ![A track's patch](goldens/ferroui/patch-codex.png) | **Patch.** The selected track's patch in Perception Studio: modules, cables and the selected module’s connections. Leaving the page saves the patch into the project file. A built-in instrument opens as one voice module. |
| ![Mix](goldens/ferroui/mix-codex.png) | **Mix.** The selected track’s dry path passes through its assigned bus or goes directly to Master. The group card shows its inputs and compressor detector. Click its output or use the **Routing** menu to choose Master, assign a project bus or create a named stereo group. |

File → Save writes the open song, its patches and their layouts. Play renders two bars from the playhead. Stop cancels playback. File → Open Song opens another project in the same window.

## The songs are hand-written

Every song in [tracks/](tracks/) is composed by hand: each note, pattern, patch and mix setting is written into its project file one at a time. No script, loop or generator ever writes notes, patterns, arrangements or project files; a song made that way is not accepted. Each song has its own style, its own synthesis techniques and its own arrangement.

## AI notes

Open a track's patch, press **Add module** and drag **AI notes** onto anything that makes sound. Press Play: a note model writes for that sound, in the song's key, meter and tempo, while the song plays. The card's prompt says what to play, **Record** keeps it as editable notes, and × takes it off. `make _note-models` installs the model (1 GB). [How it works](../../docs/specs/studio/live-notes.md)

## Silt Relay

[Silt Relay](tracks/silt-relay.pcp) is an original 18-bar arrangement at 138 BPM. The pressure kick ducks the sub. Struck wire answers the bass on the offbeats, and the bowed breakdown gives way to a five-hit hi-hat roll. Open **Throat / metal** for a two-source spectral morph, **Spore wheel** for a seeded granular patch, or **Rivet pulse** to follow a MIDI note through the split, delay, join and channel swap. On **Glass pins**, the FFT pitch shifter mixes a perfect fifth into the metallic strike at 22% wet and keeps the original formants. Glass pins, Glass filament and Porcelain bell share a gentle high lift and compression in Pin bed before they meet the struck wire on Objects. **Rivet pulse** sends 6% of its stereo channel-swap outlet straight to the kick-keyed Undertow bus. Its dry signal still goes through Objects, and its 19% Space send stays audible between hits. [See every track's bus](goldens/ferroui/silt-relay-mix.png) · [Inspect the Rivet pulse send](goldens/ferroui/silt-relay-patch-sends.png)

```sh
make studio SONG=src/studio/tracks/silt-relay.pcp
```

In **Bus routing**, choose **Routing → Bus outputs…** to feed a group into another group. Pick the source and stereo output to see its whole path to Master. A cycle displays the names of the groups involved and keeps the last saved route. [Group outputs](goldens/ferroui/dialog-bus-outputs-two-buses.png)

## The project file

The app and renderer use one JSON project. The field readers and writer are generated from [daw.td](daw.td). Project validation and error messages live in [song_files.ospml](src/song_files.ospml).

| Key | Meaning |
| --- | --- |
| `title` | The song's name |
| `tempo` | Beats per minute, 20–400 |
| `meterTop`, `meterBottom` | The time signature; 4/4 when absent |
| `sampleRate` | Frames per second, 8,000–192,000 |
| `playhead`, `endBeat`, `loops` | Where the markers were left, in beats: the start marker, the end marker (0 is the song's end) and whether Play loops. Absent, the song opens at its start with Loop off. They never change what is heard |
| `buses` | Named stereo groups with gain, three-band EQ, a compressor and an `output` group. An empty output feeds Master |
| `tracks` | The tracks, below |

A track has a `name`, an `instrument`, `gain` (0–4), `pan` (−1 left to 1 right),
`bus` (the dry destination), a list of internal outlet `sends`,
`positions` (where its patch's modules sit in Perception Studio) and `notes`. A note is
`{"pitch", "start", "length", "velocity"}`: pitch is a MIDI note number, start and length are in beats,
velocity is 0–1. An instrument's `kind` names its type in daw.td:

| `kind` | Sound | Controls |
| --- | --- | --- |
| `PluckInstrument` | Waveguide string, damped when the note ends | `brightness` 0–1, `decay` seconds |
| `BowInstrument` | Bowed string with delayed vibrato | `pressure` 0–1, `brightness` 0–1, `vibrato` depth 0–0.02 |
| `BellInstrument` | Eight bell modes, struck once, ringing for `decay` | `decay` seconds, `brightness` 0–1 |
| `MalletInstrument` | Eight bar modes, struck once | `decay` seconds, `brightness` 0–1 |
| `OperatorInstrument` | Two detuned phase-distortion operators | `tone`: `breakpoint` 0.001–0.999 (0.5 is a sine), `feedback` 0–1, `attack`, `release`, `bloom` (seconds for the tone to mellow), `detune` cents |
| `DrumInstrument` | Sine body with a pitch drop plus a noise burst | `hit`: `sweep` 0–8, `noise` 0–1, `colour` 0–1 (0 is white), `decay` up to 1 s |
| `PatchInstrument` | A routed graph built per note: what Perception Studio edits | `routing`: `nodes`, `cables`, `attack`, `release` (below) |

A routing's `nodes` are `{"identity", "component", "size", "seed", "asset", "settings"}` and its `cables` are
`{"source", "outlet", "destination", "inlet"}`. A setting is `{"key", "value", "follow"}`: `follow` is
`Constant`, `Pitched` (the note's frequency times `value`) or `Struck` (the note's velocity times `value`).
The available graph components include `exciter`, `sine`, `wavetable`, `additive`, `operator`,
`bowed`, `lfo`, `resonator`, `modal`, `waveguide`, `strikeComb`, `fractionalDelay`, `lossFilter`,
`allpass`, `lowpass`, `shaper`, `shifter`, `spectral`, `reverb`, `smoother`, `gain`, `modulatedGain`,
`mixer`, `delay`, `output`, `modulatedLowpass`, `grainCloud`, `midiNote`, `formulaNotes` (its formula in `asset`), `midiOscillator`, `stereo`, `downmix`, `split`, `join`, `route`, `stereoModulatedGain` and `stereoOutput`. Each `channelN` setting on a `route` selects one input for output N. An unknown component or setting is an error.

### Send a patch outlet to a bus

In a track's patch or on Bus routing, choose **Routing → Add send…**. Select a source outlet and destination bus, enter a percentage, and choose **Connect send**. The inspector lists the other cables and sends leaving that outlet. Choose **Routing → Patch sends…** to see each tap’s source, level, mute state and path to Master. Click **Edit send** to change a tap or remove it. Create a destination with **New stereo bus…** in Bus routing.

For example, `{"sendId":1,"source":3,"outlet":0,"bus":"pads","level":0.25,"enabled":true}` sends a quarter of node 3’s first audio outlet to pads. The existing dry cable keeps playing. The project file holds the whole edit.

## How it renders [SYNTH-ARRANGEMENT]

**Playing and rendering both take Master only, and they are different things.** `Playback` runs the project graph forward one block at a time: every track, send, bus, the Space and Master advance together, and only Master's frames leave the block ([DAW-RENDER-PLAY]). **Playing** (`daw … live|loop`) streams those Master blocks to the audio device and writes no file. **Rendering** (`daw <project.json> <folder>`, `Player`) writes Master's output, untouched, to the export file `song.wav` ([DAW-RENDER-MASTER]). Exporting anything other than Master is banned. No note, track or bus is rendered on its own, ahead of time, into a cache or as a stem. Code that still makes notes outside the block graph breaks this rule and is listed as open in the [plan](../../docs/plans/studio/studio.md). [daw.td](daw.td) declares the `Arrangement` (title, tempo, sample rate, buses, tracks of `[pitch, start, length, velocity]` notes) and six instruments built from `@osprey/synth` modules. Formulas are in [arrange_math.ospml](src/arrange_math.ospml).

| Instrument | Built from | Notes |
| --- | --- | --- |
| `PluckInstrument` | `Exciters` noise burst of one period into `Waveguides` | released notes damp to a 0.12 s decay and ring 0.3 s past the gate |
| `BowInstrument` | `BowedStrings`, bow velocity follows the gate (80 ms in, 100 ms out) | 5.4 Hz vibrato fades in; pitch must be below a quarter of the rate |
| `BellInstrument`, `MalletInstrument` | `ModalBanks` with bell or bar ratios, one impulse | ring for `decay` whatever the note length |
| `OperatorInstrument` | two `PhaseOperators` detuned up and down by `detune` cents | the phase-distortion breakpoint eases toward a sine over `bloom` |
| `DrumInstrument` | sine `PhaseOperators` body with a pitch drop plus an `Exciters` noise burst | lasts `decay` (at most 1 s) whatever the note length |
| `PatchInstrument` | `PatchVoices` builds a graph per note. The scheduler uses 8,192-frame blocks. Graphs with MIDI, control signals or multichannel ports run through `GraphClips` in blocks of up to 1,024 frames at 48 kHz | settings can follow note pitch or velocity |

Limits: a note lasts at most 960,000 frames and a piece 28,800,000. Every track carries the project's channel layout, stereo by default ([DAW-MODULAR-LAYOUT]): a patch's stereo output keeps both channels, and a mono output or built-in voice sits in the centre.

## How WAV files are written

`Player` writes stereo 48 kHz IEEE float32 RIFF/WAVE files directly in Osprey through `writeFileBytes` (and stages into an owner-only folder via `makeDirExclusive`, `renamePath` and `removeTree`; songs longer than 10 s concatenate 480,000-frame raw chunks with `cat` under `timeout`). No `xxd` or `ffmpeg` is needed. Nothing else touches the audio: every sound comes from the graph, with no hidden limiter or clip ([DAW-TRANSPARENCY]).

## Performance and limits

- All 11 shipped projects stream start-to-finish in real time (2.55×–20.19× on Apple Silicon ARC, 0 ms late) and render offline WAVs faster than real time (2.47×–18.12×; *Silt Relay* renders its 33.2 s stereo master in ~1.8 s). See [every-project-real-time.md](../../docs/reports/every-project-real-time.md).
- `make _daw-play` uses `afplay` (macOS only). Multi-chunk WAV assembly (>10 s) uses `cat` under `timeout`.
