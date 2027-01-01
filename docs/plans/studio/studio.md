# Perception Studio: delivery plan [DAW-PLAN] [STUDIO-ROUTING] [STUDIO-INSTRUMENT-PLAN]

Perception Studio is the daw. It is one app: it plays and renders a project, edits the patch graph of `@osprey/synth` sources, effects, MIDI generators, modulators and VST3 nodes, and builds instruments with macros and faces on the same patch. It must play a project in real time at 1.5× or better and lay its pages out to any window without resizing its controls. Real-time play is the first blocker: the user's verdict is that without it the app is useless, and it comes before every other item here. Studio runs on the FerroUI host only; GPUI is banned [DAW-HOST-FERROUI].

Requirements: [Perception Studio](../../specs/studio/studio.md), [patch editor and instrument builder](../../specs/studio/patch-editor.md), [VST3 hosting](../../specs/synth/vst-hosting.md) and the [scope](../../specs/studio/studio.md#scope-daw-scope). Designs: [timeline](../../designs/studio-timeline/README.md) and [device](../../designs/studio-device/README.md). Checks: `make test`, `make _daw-playback-rate`, `make _daw-master-test`, `make _synth-headless`, `make _synth-vst`, `src/studio/run.sh --goldens`.

## Modulator modules [DAW-MODULATORS]

The patch palette has an LFO with seven shapes, wired only into Modulated gain and the filter cutoff, and an ADSR envelope module. The voice gate is still hard-coded in `arrange_math`. A modular DAW without envelopes and real LFOs cannot patch a sound; these come straight after real-time play. The spec section owed with them is [DAW-MODULATORS] in `docs/specs/synth/graph.md`.

- [x] **ADSR envelope module**: the `Adsr` processor in `graph.td` (`synth::EnvelopeModules`, over `synth::Envelopes`), gated by the notes on its inlet with last-note priority (a new note retriggers legato from the level it found), attack, decay, sustain, release and velocity depth, and a control outlet. Its state carries across blocks (`EnvelopeMemory`). It is in the editor's Modulators group and project files (`envelope`). Journeys: `src/synth/tests/envelope_journeys.ospml` checks every stage against its closed form at 3 rates, 5 shapes and 3 velocity depths, releases from attack, decay and sustain, retriggers, any partition and 21 refusals; `src/studio/test/envelope_notes.ospml` plays it in a track's patch.
- [x] **Envelope curve**: a `curve` dial from -1 (fast) through 0 (linear, bit for bit the old envelope) to 1 (slow) raises the level to 4 to its power. Journey: `src/synth/tests/envelope_journeys.ospml`, four curves on five shapes at two velocity depths and every note-off stage against the closed form, and out-of-range curves refused [DAW-MODULATORS].
- [x] **Envelope card art**: the envelope's card draws its attack, decay, sustain and release at its curve (`CardTraces`). Journey: `src/studio/test/envelope_card.ospml`, five curves against the closed form across the card, and the card in the editor [DAW-MODULATORS].
- [ ] The skin's labels for the envelope, and the envelope replacing the hard-coded voice gate in `arrange_math`.
- [x] **LFO shapes**: sine, triangle, ramp up and down, square with width, sample and hold and smoothed random (one seeded value per cycle), phase offset and depth, in `synth::LfoShapes`; the default stays the old sine bit for bit. Journey: `src/synth/tests/lfo_journeys.ospml`, each shape against its closed form at 3 rates, 2 speeds, 3 phases and 3 depths, square widths, any partition and 12 refusals.
- [x] **LFO timing**: rate in tempo-synced note values (straight, dotted and triplet), retrigger on note or free-running from the song's position, fade-in, and bipolar output; Studio gives every LFO the song's tempo and the note's place. Journeys: `src/synth/tests/lfo_timing_journeys.ospml` (all 18 note values at five tempos over seven frames up to five minutes in, zero drift after a thousand bars, free-running and retriggered voices, fade-in, bipolar output, 15 refusals) and `src/studio/test/lfo_song_timing.ospml` (a synced and a 6 Hz LFO on a gain, retriggered and free-running, notes at three places at two tempos) [DAW-MODULATORS].
- [x] **Any parameter is a modulation target** in the engine and the project: `Graph.modulations` and `Graphs::modulate` add the modulator's value times a per-modulation depth to any automatable dial, clamped to its range, in both the block loop and the clip render; `Routing.modulations` saves and reopens them. Journeys: `src/synth/tests/modulation_journeys.ospml` (clamped tremolo exact in both renderers over unequal blocks at five rows, every automatable dial of 24 modules taking an LFO and an envelope, eight refusals) and `src/studio/test/modulation_project.ospml` (an LFO on a gain dial at three depths, saved, reopened, older songs unmodulated) [DAW-MODULATORS] [STUDIO-ROUTING-MODULATION].
- [ ] The editor's modulation gesture and ring: dropping a control cable on a card offers its automatable dials, the chosen dial gets a modulation with a depth dial in the inspector, and the dial draws its modulation ring. Journey: patch an LFO and an envelope onto three dials by pointer, edit the depths, undo and redo, save and reopen.
- [x] **More modulators**: an envelope follower (`synth::EnvelopeFollowers`), a step sequencer (`synth::StepSequencers`: 1–64 steps, exponential glide, all 18 tempo-synced note values, zero drift), a multi-segment envelope with loop points (`synth::MultiEnvelopes`: 1–32 curved segments, forward sustain loop, click-free mid-loop release, legato retrigger), and macro knobs as smoothed modulation sources (`synth::Macros::stream` and `Macros::curved`), each with its own E2E journey in `src/synth/tests/modulator_journeys.ospml` [DAW-MODULATORS].
- [x] **Polyphonic modulation**: each note of a patch track builds its own voice, so it runs its own envelope and LFO phase. Journey: `src/studio/test/polyphonic_modulation.ospml`, four overlapping pairs (other pitches and the same pitch, the second note starting in the first's attack, decay or sustain) with a retriggered and a free-running LFO, each pair sample for sample the sum of its notes alone [DAW-MODULATORS].

## Tempo changes [DAW-TEMPO-CHANGES]

- [x] Step changes on any beat, saved with the song and followed by notes, bars, excerpts, the playhead, note modules and AI instruments. Journeys: `src/studio/test/tempo_changes.ospml`, `src/studio/test/loop_switch.ospml`
- [x] The BPM dialog's **From bar**, the ruler's flags, and the prompt tools `set_tempo_at` and `clear_tempo_at`
- [ ] A flag dragged along the ruler to another beat
- [ ] Meter changes, and tempo ramps
- [ ] `TempoMap::steady` and `written` proved inverse in the proof kernel

## Singing [SINGING-DESK]

Requirements: [Singing](../../specs/studio/singing.md).

- [x] **The prompt box sings**: words typed or spoken, melody from a track or made up over the chords, two models and four synthetic stock voices beside the speaker's own, landing on a Vocal track as one Undo. Journeys: `src/studio/test/singing.ospml`; the adapter's word-to-note rules: `src/toolchain/models/singing/test_score.py`, run by `scripts/lint.sh`.
- [ ] **Speak into the microphone and hear your own voice sing it** on a Mac: the take, its timings and My voice are tested with a recording and a written `said` line, never with a real microphone.
- [ ] Measure both models on an Apple-silicon Mac and on a graphics card.
- [ ] Hear a new vocal in a song that is already playing, without pressing Play again.
- [ ] Prove the made-up melody stays in the key and that syllables never overlap (`make _synth-proofs`).

## Real-time play [DAW-TRANSPORT-LIVE]

- [x] **Keep Elise Unbound supplied through the first 16 beats**: `make _daw-playback-rate DAW_RATE_SONGS=src/studio/tracks/elise-unbound.pcp DAW_RATE_BARS=4` reports zero deadline misses and 2.55× real time (1.68× headroom full song, 2.47× offline WAV export) on ARC with Osprey v0.49.0 [DAW-TRANSPORT-LIVE-SPEED].
- [x] **Keep the device queue supplied through 48 beats of Elise**, counting empty callbacks as well as returned frames (whole 50.9 s song streams at 2.55× real time, 1.68× headroom, 0.0 ms late) [DAW-TRANSPORT-LIVE-SPEED].
- [x] **Engine at 1.5× real time or better on the codex song on one core**: `codex-version` streams at 11.77× real time (7.39× headroom, 0.0 ms late) and renders WAV at 10.96×; `codex-version2` streams at 11.86× and renders WAV at 11.39× [DAW-TRANSPORT-LIVE-SPEED].
- [ ] **No cold Elise dropouts or underruns, and a shorter cold start**: beats 8–24 with no late note or empty callback (today two Throat morph notes 159 and 319 ms late, and two empty callbacks after a 4.27 s cold start; none after 89.5 ms warm) [DAW-TRANSPORT-LIVE-SPEED].
- [x] **The 1.5× single-core deadline met on cold codex, whole song**: whole 100.7 s `codex-version` streams in 8.56 s (11.77× real time, 33.2 ms worst packet, 7.39× headroom, 0.0 ms late) [DAW-TRANSPORT-LIVE-SPEED].
- [x] **Whole-song and spectral deadline gaps closed**: all 11 projects in `src/studio/tracks/` (including `chatmusician/*.json`) stream start-to-finish with 0.0 ms late (2.55×–20.19× live, 1.68×–12.79× headroom) and render offline WAV faster than real time (2.47×–18.12×, bit-exact PCM parity); see [every-project-real-time.md](../../reports/every-project-real-time.md) [DAW-TRANSPORT-LIVE-SPEED].
- [x] **Playback of a song full of envelopes costs half the processor time**, bit for bit the same sound: 160 beats of a 30-track song took 44.0 s of CPU and take 23.7 s. A block no longer compares a module's whole recording with itself, an envelope steps only the modules it turns (`GraphSweeps`; journey `sweepJourney`), and a reverb's long lines move once per shortest feedback delay instead of once per diffuser delay [DAW-TRANSPORT-LIVE-SPEED].
- [ ] **Adjustable synthesis lookahead targeting ≤ 5 ms default**: expose the lookahead buffer size in Settings (default ≤ 5 ms / ≤ 240 frames at 48 kHz, adjustable down for low-latency live playing or up for heavy patches and slower hardware) and measure wall-clock time from Play to first sound including project and device startup (today fixed at 320 buffered frames / 6.67 ms and the first packet after 2.4 s) [DAW-TRANSPORT-LIVE-LATENCY] [DAW-TRANSPORT-LOOKAHEAD].
- [ ] **A cold song never starts rough while its notes are still made** (one maker per three cores at the lowest priority, ended with the Play or the next song; `pkill -f "daw .* warm"` ends stale ones); heard by the user on each song [DAW-TRANSPORT-LIVE-SPEED].
- [ ] **MIDI clock sync**: timing clock, Start, Continue, Stop and Song Position Pointer from the audio sample clock, following an external clock when external sync is on; MIDI ports in the host (CoreMIDI, Windows MIDI Services), the clock source and ports in `daw.td`, scheduling against the device's played frames. Nothing is built [DAW-TRANSPORT-MIDI-CLOCK].
- [ ] A binary block replaces the hex text between the renderer and the device (a byte-writing output in the language or the runtime) [DAW-TRANSPORT-LIVE].
- [x] **A disconnected patch branch stays playable**: the shipped codex `sub` patch is the edited one (no Mixer→Gain cable); `codexSubJourney` plays the song, hears the other tracks on both sides, proves Master identical with the sub removed, and hears the bass once the cable is reconnected [DAW-PATCH-HEARD].
- [ ] Find how the sub patch lost its Mixer→Gain cable during the user's drag, and add the regression [DAW-PATCH-HEARD].
- [x] Loop toggles while the song plays: Studio writes its wish beside the live controls, the renderer reads it between blocks and writes its fate back, and the playhead follows the fate (`daw::Loops`, `scripts/make/daw-loop-switch.mjs` in the canary) [DAW-TRANSPORT-LOOP].
- [x] The start marker, end marker and song overview drag while the song plays: it goes quiet while one is held and plays on from the new range on release ([#61](https://github.com/Nimblesite/perception/issues/61); journeys `overviewSeeks` and `loopsSection` in `src/studio/test/header_icons.ospml`) [DAW-TRANSPORT-RANGE] [DAW-HEADER].
- [ ] **Seen by the user in a window with steady audio**: Play starts at the cursor and plays to the end [DAW-TRANSPORT-RANGE]; the timeline follows the playback [DAW-TRANSPORT-FOLLOW]; Loop plays the range for ever, with L in all three keymaps [DAW-TRANSPORT-LOOP]; the start and end markers drag independently (journey test owed) [DAW-TRANSPORT-RANGE]; piano-roll keys sound through the track's patch (journey test owed) [DAW-ROLL-KEYS]; Play's refusals name the missing renderer or song while the project is kept ([issue 425](https://github.com/Nimblesite/osprey/issues/425)) [DAW-TRANSPORT-REFUSAL].
- [x] Publish each device receipt to the playhead, including the second packet that starts audio. The live pipeline test withholds receipt three to check that the display already has receipt two. With the reference muted, Source at bars 42 and 53 peaked at −1.86 dBFS before the test silenced the output. The device returned all 327,790 and 415,342 frames with zero empty callbacks [DAW-TRANSPORT-FOLLOW] [DAW-REFERENCE].
- [x] End the note player and OSC bridge when playback drains, including songs without note modules. The live and loop journeys check the final clock signal in `scripts/make/daw-live.mjs` [LIVE-NOTES-CONDUCTOR] [DAW-OSC-PEERS].
- [x] The playhead, the end marker and Loop saved in the project file in beats and restored on opening (`Markers`, `SongFiles::snapshot`; journey `src/studio/test/markers.ospml`) [DAW-TRANSPORT-PLAYHEAD].
- [ ] The playhead placed on any beat, not only a bar line [DAW-TRANSPORT-PLAYHEAD].
- [ ] The renderer natively verified on the FerroUI host with the codex project [DAW-RENDER].

## One graph [DAW-GRAPH]

The project is one graph of cables and a patch is a subgraph of it: tracks, buses, Space and Master are nodes, and Play and render run the whole graph in one block loop into Master. No item may add a per-track render path, a separate mix stage or a second routing model.

- [ ] One block loop runs every track with its patch, every cable and every bus into Master through `daw::Playback`; patch modules stop rendering a whole note when it starts and run in the same block loop [DAW-RENDER-PLAY] [DAW-GRAPH-SUBGRAPH].
- [ ] A patch's audio and MIDI inputs take cables from other nodes in the project graph; a patch ends in an Audio Output routed to Master by default [DAW-MODULAR].
- [x] No module, card or control in a patch is called Master or Scope: the cards are Gain and Audio Output [STUDIO-PATCH-OUTPUT].
- [ ] An optional MIDI Output module carries the notes and controllers a patch generates to other nodes [STUDIO-PATCH-OUTPUT].
- [ ] A patch refuses a second Audio Output, mono or stereo, by cable, by the module browser and on opening a project, and says why [STUDIO-PATCH-OUTPUT].

## Controls while playing [DAW-MIX-DRAG]

- [ ] **Hear each knob move while the song plays**: during a drag the dial, its value and the playing track follow one accepted parameter Signal; the next block of a held note, later notes, mixer and bus controls, Undo and a looping song all follow; pointer-to-queue time measured on the codex song (today 47.9–49.5 ms) and the acoustic latency measured [DAW-TRANSPORT-LIVE-CONTROLS].
- [ ] **A commit does not stall the interface**: release-to-repaint under 16 ms on the codex song, with the project encode, its decode check, the file write and the lane-trace rebuild off the interface thread or deferred (today 50.27 ms on release) [DAW-MIX-DRAG].
- [ ] The same check for cable levels, bus faders, effect dials on buses and the patch dials [DAW-MIX-DRAG].

## The FerroUI host [NATIVE-FERROUI-RETARGET]

- [x] GPUI is banned: every GPUI host, build and fallback is deleted, and every smoke test and host journey now runs on osprey-native's released FerroUI kit through `src/studio/ferroui.sh` [DAW-HOST-FERROUI].
- [x] Run the smoke test and host journeys green on the released FerroUI kit: `brew install nimblesite/tap/osprey-native` (or `scoop install osprey-native`), then `src/studio/ferroui.sh` runs `osprey-native run --host ferroui` [NATIVE-KIT] [REPO-SPLIT]. Smoke (`src/studio/run.sh --smoke`), 72 headless goldens (`src/studio/run.sh --goldens`) and bundling (`make _studio-bundle`) run on the released FerroUI kit (`osprey-native` v0.10.9).
  - [x] osprey-native publishes the FerroUI kits (brew, scoop, release assets; currently v0.10.9).
  - [x] osprey-native adds `--machine`, `--smoke --journey`, `--self-test` with `--headless`, `--empty`, `--live-processes`, `--defer-processes`, `--bundle`, and headless PNG shots. Contract: [ferroui-host.md](../../specs/studio/ferroui-host.md).

## Window layout [DAW-LAYOUT-FILL]

- [x] **Hard rule ([DAW-LAYOUT-FIXED-SCALE]): resizing the window never resizes the controls**; `pageZoom = -1.0` keeps 1:1 fixed scale across Timeline, Mix, Header, RoutingPicker and Patch (`0d2015c`, verified in `src/studio/test/responsive_fill.ospml` and headless FerroUI PNGs at `1152x756`, `1440x940` and `1920x1080`).
- [x] **Resizing never changes the zoom**: one scene unit is one point at 100% zoom on every page (`SongLayout`), every page laid out from the viewport's width and height instead of 1440 × 940; only the user's zoom commands change the scale (`0d2015c`).
- [x] **Song pages use the whole window**: the Timeline and Bus routing pages lay out to the region's real width and height via `SongLayout` (dynamic lane count, taller piano roll, responsive Signal flow grid and bottom-pinned Bus Inspector) (`0d2015c`, `src/studio/test/responsive_fill.ospml`).
- [ ] **Wheel and pinch on the patch canvas**: two-finger scroll pans, pinch or Cmd-wheel zooms; needs the wheel and pinch events the host does not send yet. Dragging empty canvas, the arrow keys, the zoom bar and the scrollbars are built (`CanvasView`).
- [x] **Visible zoom and pan controls on the patch canvas ([DAW-ZOOM-PAN-CONTROLS])**: zoom bar (−, percentage, +, Fit) and scrollbars on both axes, in the main window and in patch windows. A patch opens at 80%. Journey: `src/studio/test/canvas_zoom.ospml`.
- [x] **The Timeline zoom bar and scrollbar (#85)**: a magnifying glass with −, the zoom, + and Fit in the Arrangement heading, and a scrollbar under the lanes ([lane_zoom.ospml](../../../src/studio/src/lane_zoom.ospml)).
- [ ] **Visible zoom and pan controls on the Timeline lanes and the piano roll ([DAW-ZOOM-PAN-CONTROLS])** (#85, Timeline first). Each needs:
  - an on-surface zoom bar: −, the zoom percentage, + and Fit;
  - scrollbars on both axes;
  - panning by dragging empty canvas;
  - the zoom kept per project and per patch.

  The patch canvas's zoom is not kept per patch yet either. A journey test must zoom, fit and pan each surface with the controls alone and assert that the notes that were off-screen come into view.
- [ ] **Lists and lanes scroll**: lanes one row at a time with the wheel (the scrollbar already does), and the track list, lanes and the Routing page's track column scroll with the wheel when they hold more rows than fit.
- [ ] **Timeline zoom**: pinch, Cmd-wheel, Zoom to Selection, dragging the song strip's frame, row height with Alt, the piano roll's own zoom, zoom kept per project (Zoom In, Out and Fit with keys in all three keymaps are built) [DAW-TIMELINE-ZOOM].
- [ ] A journey test at three window shapes (wide, square, tall) asserts each page's body reaches the bottom of its region and a module dragged to the bottom edge lands there.
- [ ] **Windows docked patch panel**: the toolbar band spans the pane the panel leaves and a docked panel narrows or overlays the canvas instead of hiding its right side in a window narrower than 1536 points; the panel stops following the runner's light theme beside the dark canvas (the Windows goldens of 2026-11-23 record both defects) [DAW-INSPECTOR].
- [ ] Separate Timeline and Mix windows where the host supports them [DAW-MENU] [DAW-HEADER].
- [ ] Screenshot goldens compared automatically on Windows as well as macOS (macOS FerroUI goldens run in the canary via `src/studio/run.sh --goldens`); the Windows goldens under `src/studio/goldens/windows` rewritten for the new header and inspector (`routed-delay.png` is the one reported) [DAW-PAGES].
- [ ] Real mouse drag on sockets and the menu bar rechecked in the live app [DAW-PAGES].

## Patch windows and routing interactions [DAW-PAGES-PATCH-WINDOW]

- [ ] **Focused Close and ongoing playback verified in the shipping desktop shell** on an unlocked display (Core Video error -6661 blocked it on the locked Mac): closing a patch window by its close control or the focused Close command leaves the project open and the transport running; reopening shows the saved parameters, cables and node positions.
- [ ] **The patch node editor draws Routing**: the separately drawn cards, ports, wires and hit areas in `MixView.flow` are replaced by the patch editor's canvas bound to the project graph, with every track, bus and Master on it and the reverb as an effect on a bus; each channel selected, track and bus gain adjusted, a cable dragged, a second cable drawn from one output with its own level, undo, redo and reopen agree with the displayed values, saved cables and audio [DAW-MIX-CABLES] [DAW-GRAPH-SUBGRAPH].
- [ ] As many cables as the project requires: branching and merging inside a patch, and one track output cabled into several buses on the Routing page, with the full graph and timeline saved and reopened from one project JSON file [DAW-GRAPH-SUBGRAPH].

## Native review regressions [DAW-PAGES-REGRESSIONS]

Four host-free journeys failed independently ([screenshots and review](../../designs/studio-timeline/native-review/README.md)); each stays open until its existing assertions pass alongside the native interaction tests.

- [ ] The drawn sockets and cable hit areas select, connect and disconnect the intended patch ports.
- [ ] Changing module selection shows only that module's controls and preserves its routing.
- [ ] The device journey that checks pitch, level and filter response and displays playback completion or device failure restored.
- [ ] Dragonfly Early Reflections' Cocoa editor verified on an unlocked display (its first OpenGL repaint timed out on this Mac; Perception Studio re-enables Open and accepts edits to all seven parameters after the timeout); native vendor editors on other platforms; plug-in-private state shared with a running DSP instance; the isolated CHOW descriptor worker crash in a macOS URL-session callback.
- [ ] The patch popup, focused-window Close, application Quit, keyboard focus return and screen-reader announcements verified on macOS and Windows.
- [ ] Spectral, shifter and reverb state after the generic fold fix: fractional samples under GC and ARC and the rendered audio against a known-good reference (float samples were read as integers when a generic function was passed directly to `foldList`; [compiler regression](https://github.com/Nimblesite/osprey/blob/main/docs/regressions.md)).

## Module browser [STUDIO-MODULE-BROWSER]

Spec: [module browser](../../specs/studio/patch-editor.md#module-browser-studio-module-browser). The user has rejected choosing a module through two menus. Owner of the first item: PerceptionClaude1.

- [x] **One list of every module**: *Add component* and *Module* are gone, all 37 built-in modules and the scanned plug-ins are in one list in the main window and in patch windows, and each added module is selected, on screen and clear of the others. Journey: `src/studio/test/add_module.ospml` [STUDIO-MODULE-BROWSER-ALL] [STUDIO-MODULE-BROWSER-ADD].
- [x] **Types and tags** for every built-in module in one table in code, and a test that every module the patch can add has a type (`ModuleBrowser`, journey `src/studio/test/module_browser.ospml`) [STUDIO-MODULE-BROWSER-TAGSET].
- [x] **What the browser shows** for any words, chips, grouping, sorting and recent modules, with each chip's count, over built-in modules and plug-ins: `ModuleBrowser::groups`, `chips`, `toggled` and `used` [STUDIO-MODULE-BROWSER-FILTER] [STUDIO-MODULE-BROWSER-TAGS] [STUDIO-MODULE-BROWSER-GROUP] [STUDIO-MODULE-BROWSER-SORT].
- [ ] **On screen: name filter and tag chips**, with counts, disabled chips, Clear and the empty result. Journey: several words, chips alone and together, and both at once, over built-in modules and plug-ins [STUDIO-MODULE-BROWSER-FILTER] [STUDIO-MODULE-BROWSER-TAGS].
- [ ] **On screen: grouping and sorting**: Type, Maker or None; Name or Recently used; collapsed groups; all kept between sessions [STUDIO-MODULE-BROWSER-GROUP] [STUDIO-MODULE-BROWSER-SORT].
- [ ] **Plug-in maker and sub-categories**: read them from each bundle's `Contents/Resources/moduleinfo.json` or `Contents/moduleinfo.json` and add both to `PluginClass`. The file has trailing commas, so a strict JSON parser refuses it. Only 3 of the 28 bundles on the development Mac have the file, so find an Osprey-only source for the rest: the worker knows both, but it is C++ and may not grow. Cover a plug-in that declares nothing [STUDIO-MODULE-BROWSER-VST].
- [ ] **Keyboard, accessibility and goldens** for the open browser, a filtered list, chosen chips, each grouping and no results [DAW-ACCESS] [STUDIO-GOLDENS].

## Prompting [PROMPT-BOX]

Spec: [prompting](../../specs/studio/prompting.md).

- [x] **The box**: typed prompts, Prompt and Agent modes, targets, edits checked and undone as one, Stop. Journeys: `src/studio/test/prompting.ospml` [PROMPT-MODE] [PROMPT-EDITS] [PROMPT-UNDO].
- [x] **Any ACP agent**: the address, key file and key header are settings. Goose 1.64.0 with a local Qwen3 1.7B changed a song from the box, with every message of the turn valid against the ACP v1 schema [PROMPT-AGENT-ACP] [PROMPT-TOOLS-DOOR].
- [x] **Talking**: Talk, hold V and hands-free, on a listener that runs on this computer [PROMPT-VOICE].
- [ ] **Commandeer's ACP client** in place of the stand-in (`AgentMessages`, `AgentWire`, `ToolDoor`), once its repository can be read.
- [ ] **A dropped connection**: load the session again and finish the turn, with no edit lost or made twice [PROMPT-TOOLS-ONCE].
- [ ] **An agent on another machine** over `wss://`, tried for real. It cannot start Studio's stdio server, so it needs MCP over ACP [PROMPT-TOOLS-DOOR].
- [x] **Talking over the song**: the song goes down 30 dB while the microphone is open [PROMPT-VOICE-DIP]. Of 54 synthetic words the listener missed 16 with the music as loud as the voice, 5 with it 30 dB down and 4 in quiet.
- [ ] Measure the listener again with real voices in a real room [PROMPT-VOICE].
- [ ] **The listener in the app bundle**, so that talking needs no setup [PROMPT-VOICE-LISTENER].

## Agreed designs [DESIGN-CRITIQUE-DECISIONS]

From the [design critique](../../designs/critique.md#decisions-design-critique-decisions). The user's rule for routing: "It follows the analogy of cables."

- [x] **Routing model**: a track's or bus's output feeds any number of inputs, each cable with its own level; cables into one input add; cycles are refused (`ChannelCable`, `daw::ChannelCables`, `BusMix`, `Arrangements`, `SongFiles`, `Playback`, `Projects`). Existing projects open with the same sound, their `bus` and `output` read as unity cables (legacy internal `sends` preserved until [DAW-TERMS-PATCH] replaces them). Journey: `src/studio/test/routing_cables.ospml` [DESIGN-CRITIQUE-CABLES] [DAW-MIX-CABLES] [DAW-MIX-BUS-OUTPUT] [DAW-MIX-BUS-TAP].
- [x] **Routing canvas** in place of the Bus routing page, drawn and handled by the patch canvas's own code (`RoutingCanvas`, `MixView`, `SongLayout`, `CableCanvas::wirePath`/`jack`): tracks on the left with fixed-scale 30 px scrolling strips, nested buses in topological columns via `ChannelCables::columns` (collapsed when 0 buses), Master on the right, clear top bypass corridor so no cable passes behind a box, inline gain knob and live meter on every box, orange cables with dB badges and violet sidechain Key cable. Journey: `src/studio/test/routing_canvas.ospml` [DESIGN-CRITIQUE-CABLES] [DAW-TERMS-SCALE].
- [x] **Cable gestures**: drag output jack to input jack to connect (including a second cable from one jack), pull input plug to move or drop in open space to unplug (hiding the original cable while held), drag the dB badge directly for level (with Escape cancel and live audio updates), Backspace/Delete and inspector Unplug, one Undo/Redo each (`RoutingGestures`, `RoutingCanvas`, `MixView`, `DawSession`). The send forms (`SendEditor`, `SendList`) and Group outputs dialog (`BusOutputs`) are deleted. Journeys: `src/studio/test/routing_canvas.ospml`, `src/studio/test/voice.ospml` [DESIGN-CRITIQUE-CABLES].
- [ ] **One patch per track, one output per patch** ([DAW-TERMS-PATCH]): built-in instruments (pluck, bow, bell, mallet, operator and the rest of `Instrument` in `daw.td`) become patches, and a track's internal outlet sends become cables between channels. Every song in `src/studio/tracks/` keeps its sound, compared by signal [DAW-TERMS].
- [ ] **30 or more channels**: Timeline and the routing canvas stay readable and quick with 40 tracks and 8 buses, and work with 64 tracks. Goldens and a journey at each size [DAW-TERMS-SCALE].
- [ ] **Sockets**: every input on the left edge of a card and every output on the right, modulation included; depth set at the destination [DESIGN-CRITIQUE-MODULATION].
- [ ] **Instrument Edit**: one button opens the mapping beside the panel, and an unassigned control takes a parameter directly [STUDIO-INSTRUMENT-EDIT].

## Patch layout [STUDIO-PATCH-LAYOUT]

- [x] A patch with no saved positions is laid out along its signal flow: sources on the left, the Output on the right, one column per step, branches stacked, no card over another or over a saved card and no cable through a card; a card fed over more than one column takes its source's row, kept clear (`flowLayoutJourney`: fan-out and merge, two skip shapes, with and without saved cards) [STUDIO-PATCH-LAYOUT].
- [ ] Cards keep their designed size in a patch opened from a track [STUDIO-PATCH-LAYOUT].
- [ ] The routing page uses the real patch nodes and cables, not its own drawn cards [STUDIO-ROUTING-EDITOR].
- [ ] The Grain cloud sample path stays inside its card: the filename in the waveform panel, truncated to its width, the full path in the inspector or an accessible description; verified in a narrow window with a long filename and the output socket clear [STUDIO-PATCH-LAYOUT-SAMPLE-LABEL].

## Patch controls and chrome [DAW-CONTROLS-DIAL] [DAW-PAGES-STRIP]

- [ ] **Dials**: arrow-key steps and focus, double-press for the default (a `Parameter` needs a default field), dials on the cards, sliders; Patch Controls and the canvas inspector compared with `docs/designs/studio-timeline/patch-controls.png` in a live window (180 units of travel, Shift ten times finer, one undo per turn, Escape and typed entry are built) [DAW-CONTROLS-DIAL].
- [ ] **Patch Controls uses the design's toggle, dial, slider, menu and button**; the text boxes, "Connect/Disconnect" buttons and platform-styled menu go, and so does the number box that reformats while typing (392 became 923.0) [DAW-CONTROLS].
- [ ] **Strip the UI**: patch cards drop the small name above each card and "Edit in Patch controls" (tapping the card is the edit); values shown rounded with units ("261.63 Hz"); "1 inputs · 1 outputs" and the bottom legend of cable kinds dropped; the piano-roll "Bar 23" label no longer collides with the "Piano roll" title [DAW-PAGES-STRIP].

## Human-centred UI [DAW-HUMAN]

Spec: [DAW-COMMANDS], [DAW-KEYS], [DAW-ACCESS], [DAW-STORE] in [Perception](../../specs/studio/studio.md).

- [x] Solo on every track and bus ([#96](https://github.com/Nimblesite/perception/issues/96)), with keys and a clear-all, never touching a mute: journeys in `src/studio/test/solo.ospml` [DAW-MIX-SOLO].
- [ ] The "Bend a synth" tutorial film shot again with one press of Solo, on Comet choir in `feral-circuits.pcp` [DAW-MIX-SOLO].
- [x] One command list feeding menus, shortcuts and a VS Code style palette: `StudioCommands` is the menu bar and the Perception Studio keymap, `Palette` the box (View → Command Palette…, Cmd+Shift+P); the four keymap commands that did nothing (keyboard, playPatch, stopPatch, audition) are gone; journeys in `src/studio/test/commands.ospml` [DAW-COMMANDS].
- [ ] The palette asks for a command's argument in the same box, and Return runs the highlighted row in the real window [DAW-COMMANDS].
- [ ] Stacked commands: a named list of commands with its own parameters, one undo step, all or nothing, in an editable file; a shortcut runs a command or a stack with arguments from the keymap line [DAW-COMMANDS].
- [ ] Commands for an AI agent: run a command by name with arguments from outside the window, one line in and one line out; list the commands and what can run now [DAW-COMMANDS].
- [ ] Accessibility: focus and keyboard operation for every canvas control, role, name, value and state reported for each, contrast and colour independence checked, reduced motion and larger text followed [DAW-ACCESS].
- [x] Every edit logged to the song's own git history from a background process, with a journal, a debounce and musical commit messages; journeys in `src/studio/test/song_history.ospml`, playback in `make _daw-history-playback` [DAW-STORE-GIT].
- [x] See a song's git history in Studio and go back to a version: the History page, journey `songPastJourney` in `src/studio/test/song_past.ospml` [DAW-STORE-GIT-BROWSE].
- [ ] Branch a song and merge two versions of it [DAW-STORE-GIT].
- [ ] Log edits on Windows, and projects over 2 MB: both need the host to hand a process more input [DAW-STORE-GIT].
- [ ] Pluggable storage: one store interface with JSON (today) and database behind it [DAW-STORE-ABSTRACT].
- [ ] Design screenshots finished art at 2×: one type scale, one spacing grid, the Perception Studio palette only, real project content, no clipped or overlapping text; the lead signs each off before code follows [DAW-HUMAN].

## Project file [DAW-PROJECT]

- [x] **No song opens by itself** ([#83](https://github.com/Nimblesite/perception/issues/83)): the launchers name no song, the installers carry none, and Studio starts on the Timeline asking for one (golden `start-no-song`) [DAW-PROJECT-START].
- [ ] Reopen the last project, and list recent projects on the start screen and in the app (#83) [DAW-PROJECT-START].
- [ ] **Start a song from nothing** (#83): New Song on the start screen and in the File menu, then add a track, a clip and notes by hand. Studio can't do any of these yet, so a new user with no song file has nothing to work on [DAW-PROJECT-START].
- [x] **Keep a new note when the start marker moves** [DAW-STORE-WATCH] [DAW-STORE-MERGE]. In `songWatchJourney`, add a note through a separate `daw keep`, move the marker before the watcher replies and try both autosave and Save. Check the file, the open editor and the next watch.
- [x] **Edits from outside are never lost** ([#70](https://github.com/Nimblesite/perception/issues/70)): a save puts Studio's edit onto the file as it is now, names what both changed and logs the other version first (journey `outsideEditsJourney` in `src/studio/test/song_merge.ospml`) [DAW-STORE-MERGE].
- [ ] Track and Master channel layouts (stereo default, any count) stored in the project; tracks render per channel [SYNTH-GRAPH-CHANNELS].
- [ ] **Built-in instruments become patches**: every built-in (Pluck, Bow, Bell, Mallet, Operator, Drum) expressed as a patch of synth modules that renders the same samples (a test compares the two renders), `tracks/*.json` migrated, the built-in variants and their renderers deleted; the first edit no longer silently saves a fixed approximation [DAW-PROJECT-PATCH].
- [ ] Every new control, size or limit lands with a test at its edges, at every size it takes [DAW-REVIEW-OPEN].

## MIDI clip envelopes [DAW-MIDI-ENVELOPES]

[Spec](../../specs/studio/envelopes.md). Done means every row of [the bar](../../specs/studio/envelopes.md#the-bar-daw-midi-envelopes-bar) passes. In this order; the items down to matching are what the Source track needs.

- [x] What Ableton Live 12, Bitwig 6, FL Studio, Cubase and Logic do and where they stop
- [x] The approach reviewed by three other agents, and their findings answered in the spec
- [x] Starting on a point or midway keeps every curve, also when a knob moves (journey `midwayJourney` in `src/studio/test/section_envelopes.ospml`) [DAW-MIDI-ENVELOPES-SEEK]
- [x] **An editor that explains itself**: a coloured row for every envelope in the clip, + Envelope, beats outside the clip shaded, live values on the rows (journey `clipPanelJourney` in `src/studio/test/clip_panel.ospml`) [DAW-MIDI-ENVELOPES-EDITOR]
- [x] Knobs, dials and the lane's dot move with their envelopes while the song is heard (journey `liveKnobsJourney` in `src/studio/test/live_knobs.ospml`) [DAW-MIDI-ENVELOPES-LIVE]
- [x] Controls found by name: renumbered, removed, put back, or one clip on two patches (journeys `envelopeControlsJourney` and `envelopeMissingJourney` in `src/studio/test/envelope_controls.ospml`) [DAW-MIDI-ENVELOPES-CONTROL]
- [ ] The rest of the file format: mode, loop length, and a point's note [DAW-MIDI-ENVELOPES-FORMAT]
- [x] Points move both ways, nudge by key and delete one at a time, from a target list, with one undo step per drag (journeys `envelopePointsJourney` and `envelopeTargetsJourney`) [DAW-MIDI-ENVELOPES-POINTS] [DAW-MIDI-ENVELOPES-SELECT] [DAW-MIDI-ENVELOPES-TARGET] [DAW-MIDI-ENVELOPES-UNDO]
- [x] Line, bend, S and hold segments, stored in the project and played (journeys `envelopeCurvesJourney`, `envelopeFileJourney` and `envelopeToolsJourney`) [DAW-MIDI-ENVELOPES-CURVES]
- [ ] Recording a knob and freehand drawing, with one fitter that matching reuses [DAW-MIDI-ENVELOPES-RECORD] [DAW-MIDI-ENVELOPES-FREEHAND] [DAW-MIDI-ENVELOPES-FIT]
- [x] Wobble segments with a gliding rate (same journeys) [DAW-MIDI-ENVELOPES-WOBBLE]
- [x] Match a recording: each envelope has one match, set with a source track selector and a value selector, proposed as a dashed curve, then accepted or cancelled; the points are stored in the clip and nothing follows the recording (#86; journeys `envelopeMatchJourney` and `matchLaneJourney`) [DAW-MIDI-ENVELOPES-MATCH]
- [ ] Hear a proposed match before accepting it, match a chosen range instead of the part of the clip in view, and match a patch track from the lane [DAW-MIDI-ENVELOPES-MATCH]
- [ ] Real units, and the other curves and notes behind the lane [DAW-MIDI-ENVELOPES-UNITS] [DAW-MIDI-ENVELOPES-OVERLAY]
- [ ] Several points boxed, moved, copied and pasted [DAW-MIDI-ENVELOPES-SELECT]
- [ ] Every jump in value ramped over 1 ms, a finer control step for fast wobbles, and an ear check of fast filter sweeps [DAW-MIDI-ENVELOPES-SMOOTH]
- [x] The on/off switch (`envelopeToolsJourney`, `envelopeSoundJourney`) [DAW-MIDI-ENVELOPES-BYPASS]
- [ ] Set, scale or add [DAW-MIDI-ENVELOPES-MODE]
- [ ] Stretch and scale a range [DAW-MIDI-ENVELOPES-RESHAPE]
- [x] Envelopes belong to clips and move, split, copy, save and play with them (journeys `clipEnvelopesJourney`, `clipSoundJourney` and `clipDragJourney` in `src/studio/test/clips.ospml`) [DAW-CLIPS-STORE]
- [ ] An envelope's own loop, and points tied to notes [DAW-MIDI-ENVELOPES-LOOP] [DAW-MIDI-ENVELOPES-ANCHOR]
- [ ] Curves on single notes: pitch, pressure and brightness
- [ ] Every row of the bar measured, against a real copy of each rival where one is available [DAW-MIDI-ENVELOPES-BAR]
- [ ] Proofs of the curves, and journeys over many shapes, rates, cuts and tempos [DAW-MIDI-ENVELOPES-PROOFS]

## MIDI clips [DAW-CLIPS]

A clip owns its notes and envelopes; a track's own lists are worked out from its clips and never saved (`daw::Clips` in `src/studio/src/sections.ospml`). [Requirements](../../specs/studio/studio.md#midi-clips-daw-clips).

- [ ] **The central clip store**: a clip (identity, name, length, notes, envelopes) and a placement (clip identity, start beat) in `daw.td`, `clips` at the project root and placements on each track in place of its `notes` and `envelopes`. Every project in `src/studio/tracks/` is migrated with the same notes at the same beats, and the old fields are deleted. Play and Render resolve placements to song beats and give the same samples as before [DAW-CLIPS-STORE].
- [x] Projects with a repeated clip identity, a missing clip, an unplaced clip or overlapping placements are refused with the reason [DAW-CLIPS-CHECKED].
- [ ] **Clips on the Timeline**: drawn on their track, selected, moved and deleted by pointer and keyboard; opening one shows it in the piano roll [DAW-CLIPS-PLACE].
- [x] **Duplicate Clip** (journeys `clipCommandsJourney` and `clipEnvelopesJourney`): copies all the notes and envelopes into a new, independent clip [DAW-CLIPS-DUPLICATE] [DAW-CLIPS-COMMANDS].
- [x] **Select a clip** by clicking it; clip commands act on it (journey `clipPasteJourney` in `src/studio/test/clip_paste.ospml`) [DAW-CLIPS-SELECT].
- [x] **Copy, Cut, Paste and Paste Shared** for whole clips, on the same track or another, into the first gap that fits (same journey) [DAW-CLIPS-COPY] [DAW-CLIPS-TRACKS].
- [x] **Shared clips**: another instance of the same stored clip, named Duplicate Shared and Paste Shared everywhere in the app [DAW-CLIPS-SHARED] [DAW-CLIPS-COMMANDS].
- [ ] Note, velocity, envelope, name and length edits go to the stored clip, so every reused copy changes in one undo step [DAW-CLIPS-EDIT].
- [x] **Make Unique** separates one placement from the shared clip without changing the sound (same journey) [DAW-CLIPS-UNIQUE].
- [x] On the Timeline: the link mark, the number of instances, the other instances outlined, and each clip's curves, drawn once per edit or zoom rather than per frame (`LaneCurves`; journey `clipPanelJourney`) [DAW-CLIPS-SHOWN].
- [x] **The clip bar** over the piano roll: name, bars, "edits all 3 instances" and Make Unique [DAW-CLIPS-BAR].
- [ ] Journey: duplicate a clip and reuse it three times across two tracks; edit notes and an envelope from different copies; check that every reused copy changed and the duplicate did not; move, delete and make unique; undo and redo each step; save and reopen; compare Play with Render [DAW-CLIPS].
- [ ] Proofs that an edit through any placement gives the same project, and that Make Unique leaves the resolved notes unchanged (`make _synth-proofs`) [DAW-CLIPS-EDIT] [DAW-CLIPS-UNIQUE].

## Dynamics, buses and EQ [DAW-DYNAMICS] [DAW-MIX-BUS] [DAW-MIX-BUS-EQ]

- [x] Compressor and limiter gain laws in `@osprey/synth` over whole buffers, any channel count, linked (`synth::Compressors`, `synth::Limiters`: peak/RMS detector, program-dependent release, 16× true peak, non-finite refused); tests: sine against the curve within 0.01 dB, inter-sample peaks under the ceiling [DAW-DYNAMICS].
- [ ] `Compressor` and `Limiter` graph components (Kinds, Components, Descriptors) that stream: detector, release and oversampler state carried across blocks, so block splits render the same samples as one buffer [DAW-DYNAMICS].
- [x] Compressor sidechain high-pass, from the EQ's biquads (`Compressors::sidechainGains`: Butterworth high-pass at 6–48 dB/oct via `Equalisers::filtered`, 0 Hz bit-exact bypass; E2E journey in `src/synth/tests/compressor_channels.ospml` covering slopes, sub-bass rejection, passband preservation, mixed kick+vocal, 3 rates × 3 cutoffs × 6 slopes EQ parity, and refusals) [DAW-DYNAMICS-COMPRESSOR].
- [x] Level meters on the Mix page for every track, the selected track's bus and Master: red past full scale and held until clicked, fed by the playing renderer [DAW-TRANSPORT-OVERLOAD] (#16).
- [x] The bus compressor's gain reduction in dB in the bus inspector while the song plays: every block reports `reduction:<bus>` beside the bus's level (`BusMix`, `Meters::reductionName`, `TimelineGeometry::reductionTenths`) [DAW-DYNAMICS-METER].
- [ ] Gain reduction of compressor and limiter modules and true-peak (oversampled) meters on the Mix page; a meter for every bus at once; bus strips with EQ and compressor controls [DAW-DYNAMICS] [DAW-MIX-BUS].
- [x] Multiband compressor and limiter in `@osprey/synth`: Linkwitz–Riley crossovers (3–5 bands, `synth::Crossovers`) that sum to their shared allpass, per-band linked dynamics (`synth::Multibands`), native Osprey formulas, flat-sum, own-band and band-ceiling tests [DAW-DYNAMICS-MULTIBAND].
- [ ] Multiband modules the user adds to a patch, a bus or Master (no built-in Master chain), their settings in daw.td, and Lean proofs of the crossover and gain bodies once ospreylang reflects them (osprey#463) [DAW-DYNAMICS-MULTIBAND].
- [ ] Pitch effects on tracks and buses: the FFT pitch shifter in semitones and cents and autotune following key, scale or the timeline's notes, each with latency compensation in the renderer [DAW-PITCH-EFFECTS].
- [x] Parametric EQ: up to 8 bands (bell, low and high shelf, notch, band-pass, tilt, high- and low-pass at 6–48 dB/oct) as RBJ cookbook biquads in native Osprey, each with frequency, gain and Q [DAW-MIX-BUS-EQ].
- [x] Analog-matched response near Nyquist (`EqMath::matchedBell`, `EqMath::matchedHighShelf`, `Equalisers::analogFiltered` — Vicanek matched-z poles with zero Nyquist cramping), a linear-phase mode for mastering with its latency reported (`synth::LinearPhaseEqs`), mid/side and left/right per band (`synth::StereoEqs`), dynamic EQ keyed by a sidechain (`synth::DynamicEqs`), and smooth parameter changes without zipper noise or filter blow-up under automation (`Equalisers::glided`) [DAW-MIX-BUS-EQ].
- [ ] Spectrum overlay with the curve drawn on the Mix page and a band dragged on the curve [DAW-MIX-BUS-EQ].
- [x] EQ tests: magnitude and phase response on swept sines at many frequencies, gains and Qs within 0.01 dB of the analytic curve, flat at 0 dB within 1e-9, stable at the extremes [DAW-MIX-BUS-EQ].
- [x] Up to eight parametric EQ bands on any bus, saved in the project (`Bus.bands`), heard live and in renders, the same in blocks of any size ([bus_bands.ospml](../../../src/studio/src/bus_bands.ospml)) [DAW-MIX-BUS-EQ].
- [ ] Bus EQ bands added and turned in the Mix inspector [DAW-MIX-BUS-EQ].
- [ ] Lean proofs of the EqMath bodies once ospreylang reflects them (osprey#463) [DAW-MIX-BUS-EQ].
- [ ] Natively heard on the full codex render [DAW-MIX-BUS].

## Reference mix checks [DAW-REFERENCE]

Use one local `src/studio/tracks/source.pcp` session with the [reference track](../../specs/studio/studio.md#reference-audio-daw-reference) first. **Mute Original · Reference before every comparison render.** Measure the original separately. Unmute only for a combined audition and leave headroom for both signals. Keep the recording, decoded media and private project edits out of Git.

- [x] **Independent vocal playback** [DAW-REFERENCE]. Voice · High vocals reads a 48 kHz stereo vocal stem outside the checkout. With the reference muted, the stem and the Studio render cross-correlated at zero lag across bars 21–24. Restoring the reference to 0.36× added only the expected recording, with a peak residual below 0.00000006 over those four bars.
- [x] **Playback** [DAW-PROJECT] [DAW-TRANSPORT-REFUSAL]. The [Finder regression](../../../scripts/make/render-clock.sh) renders bar 24 from outside the checkout. At bar 77 the installed Studio renderer and audio device returned all 360,166 frames with zero empty callbacks in a two-beat test including release.
- [x] **Alignment** [DAW-REFERENCE] [DAW-TEMPO-CHANGES]. At 48 kHz, bar 77 starts at frame 6,085,914 after the 145 → 90.5 → 145 BPM changes. The 27-track mix minus 75% of the full-level reconstruction and 36% of the decoded original left a peak below 0.00000008 across 9,347,796 frames. The [tempo journey](../../../src/studio/test/tempo_changes.ospml) also covers successive seeks.
- [x] **Project routing** [DAW-MIX-BUS-SIDECHAIN]. Kick and snare feed Drums. The 28 other backing tracks pass through Kick duck and Snare duck. Both paths feed the low, mid and high compressors and the [final bus limiter](../../specs/studio/studio.md#final-bus-peak-limiter-daw-master-limiter). The reference goes directly to Master.
- [x] **Measure the full render** [DAW-ANALYSIS-SPECTRUM]. On 31 December 2026, FFmpeg EBU R128 measured the 31-track Studio render at −8.5 LUFS and +0.2 dBTP over 9,348,114 frames at 48 kHz. The local WAV export added 0.1 dB and 4× oversampled limiting for −8.4 LUFS and −0.3 dBTP. The decoded original measured −8.4 LUFS and +0.7 dBTP.
- [x] **Check the piano attack** [DAW-ANALYSIS-PITCH]. At bar 77 beat 3 the peak near 1,051 Hz moved from −26.2 to −12.8 dBFS against −12.4 in the original. Compare channel-averaged FFT magnitudes over 7,500 Hann-windowed frames starting 26 ms after the beat at 48 kHz.
- [x] **Check the bass in stereo and mono** [DAW-ANALYSIS]. Measure 80–170 Hz side energy every two beats using 8,192-frame Hann windows at 48 kHz with a 2,048-frame hop. The mean absolute difference from the original fell from 12.3 to 3.9 dB in bars 53–76 and from 10.4 to 2.5 dB in bars 93–108. In mono the differences fell from 1.5 to 1.4 dB and from 1.7 to 1.5 dB respectively.
- [x] **Isolate the piano rumble** [DAW-ANALYSIS-SPECTRUM]. Muting the ambience left energy below 80 Hz in the hammer patch. Two low shelves on the room path and clip gain on the wind brought the 24–80 Hz level at bar 78 from −40 to −63 dB against −65 dB. The 80–160 Hz band is within 0.3 dB.
- [x] **The reference plays through its own patch** ([#78](https://github.com/Nimblesite/perception/issues/78)) [DAW-REFERENCE]. Its Gain, switch, filters, envelopes and cables are heard, from any beat and after reopening (`src/studio/test/reference_patch.ospml`).
- [ ] **A module for the recording** [DAW-REFERENCE]. Show it in the patch window as a source with its own cable. Today it enters the unplugged inputs, and no card shows that.
- [x] **Measure the intro swells** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. Shaping the turbine and air bed with clip envelopes reduced mean absolute level error per beat from 1.67 to 1.08 dB over bars 1–12. Mean absolute spectral error fell from 6.03 to 4.78 dB over 26 third-octave bands with a 4,096-frame Hann window and 1,024-frame hop.
- [x] **Balance the upper piano strikes** [DAW-ANALYSIS-PITCH]. Across 30 strikes in bars 37–44 and 77–84, mean absolute level error near the fundamental fell from 4.35 to 0.92 dB. Measure a 104 Hz band around 1.006 times each note frequency with 2,048-frame Hann windows from 0.1 beat after onset through 0.83 beat or note end. Both full drops remained sample-identical before export limiting.
- [x] **Check the piano gaps** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Across bars 77–84 the mean absolute error per beat at 10.5–15.5 kHz fell from 6.73 to 2.53 dB. The hammer filter and the bed's crossfeed envelopes reduced the width excess at bar 78 from 2.55 to 0.74 dB.
- [x] **Follow the siren and jaw phrase** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-PITCH]. With the reference muted, compare eight beats from beats 250, 282 and 410, counting from zero. Mean absolute spectral error fell from 3.89 to 2.63 dB across the three phrases. Use 1,536-frame Hann windows every 240 frames at 48 kHz, measuring stereo power between 80, 320, 640, 1,280, 2,600, 5,200, 7,600, 10,500 and 15,500 Hz. At beat 255 the three short notes now drop to −33 dB in the gaps at 640–1,280 Hz, against −31.5 dB on the reference and −12.3 dB previously.
- [x] **Separate the sub from the Jaw growl** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. At bars 85–88, the sub's clip envelopes cut 250–340 Hz by 26.5 dB while raising 25–75 Hz by 1.2 dB in isolation. Across bars 45–48 and 85–88, each passage's mean mix level came within 1 dB of the reference in five bands bounded by 25, 75, 110, 160, 250 and 340 Hz. Four-beat live tests at bars 45 and 85 with the reference muted matched offline renders with the reference removed sample for sample.
- [x] **Shape the two Jaw syllables** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. Compare the first two beats of bars 53, 55, 61, 69, 93, 95 and 101 using the eight bands and window settings from the siren check. In full renders without the reference, mean absolute spectral error fell from 3.55 to 2.91 dB in stereo and from 3.51 to 2.94 dB in mono. Mean absolute error in side-to-mid level fell from 1.27 to 0.27 dB. Live playback with the reference muted matched detached renders at bars 53, 61 and 95.
- [x] **Check all 75 kick attacks in the drops** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. With the reference removed from the render, compare the first 150 ms from each kick onset in bars 53–76 and 93–108. Using 960-frame Hann windows every 240 frames at 48 kHz, mean absolute error fell from 3.81 to 3.43 dB across eight bands bounded by 25, 120, 320, 640, 1,280, 2,600, 5,200, 10,500 and 15,500 Hz. The median absolute timing difference between attack energy centroids fell from 1.26 to 0.87 ms. Measure first differences in mono from 5 ms before to 12 ms after each onset, subtracting the mean power at 15–25 ms.
- [x] **Check bass accents under the Jaw** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. After editing the sub and brass phrases, removing four extra snare hits and filtering the vocal, repeat the eight-band siren check on the full render without the reference. Mean absolute error at bars 45–48 fell from 3.69 to 3.03 dB and at bars 85–88 from 3.85 to 3.06 dB. The limited export was within 0.7 dB of the reference in each of the five bass bands above, averaged over each passage using 4,096-frame Hann windows every 480 frames. Live playback with the reference muted matched detached renders sample for sample at bars 45, 53, 85 and 93.
- [x] **Check offbeats in stereo and mono** [DAW-ANALYSIS-SPECTRUM]. In bars 13–20, the revised brass accents, hat timing and recorded sidestick reduced mean absolute error from 4.82 to 3.70 dB in stereo and from 4.96 to 3.97 dB in mono. Compare the render without the reference to the separate recording using 1,536-frame Hann windows every 240 frames at 48 kHz and band edges at 80, 320, 640, 1,280, 2,600, 5,200, 7,600, 10,500 and 15,500 Hz.
- [x] **Verify every track in isolation** [DAW-ANALYSIS-TRACK] [DAW-MIX-CABLES]. Check four beats containing an onset for each of 32 tracks, with the reference audible only in its own test. All 32 produced nonzero stereo output, waveform and spectrum readings. At bars 66–67, changing only the Jaw cable to Robots from zero to unity restored all ten bands. A pre-cable peak alone cannot prove audibility.
- [x] **Resume held MIDI notes on seek** [DAW-TRANSPORT-LIVE]: a note already down at the start marker plays on at its age (journey `heldNotesJourney`). Against a play from the note's onset, Wind tunnel and Turbine at bar 11, Undertow at 92 and Bed at 85 match to 0.000002 of full scale and Jet at 90 to 0.00014.
- [ ] **The rest of a start midway** [DAW-TRANSPORT-LIVE]: the ringing tail of a note let go before the start marker, held notes behind a note module or an AI instrument, and a free-running LFO at its place in the song, not in the piece.
- [x] **Check the sub slides and Jaw phrasing** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. Compare the full render with the reference removed to the separate recording. Use 4,096-frame Hann windows every 240 frames at 48 kHz and band edges at 20, 100, 300, 1,050, 4,000 and 15,000 Hz. Mean absolute level error fell from 4.17 to 3.54 dB at beats 203.5–206, 5.07 to 2.95 at 247.25–249, 3.86 to 3.17 at 363.5–366 and 3.77 to 3.21 at bar 100. Live playback with the reference muted matched the corresponding offline excerpts sample for sample from beats 48, 200, 244, 360 and 384. All 330 robot notes have moving clip controls.
- [x] **Check seven swung open hats** [DAW-ANALYSIS-SPECTRUM]. With the same band edges as the offbeat check, use 960-frame windows every 120 frames between 0.65 and 0.96 beats after the second beat of bars 14–20. Mean absolute error fell from 5.54 to 4.56 dB.
- [x] **Separate the sub from the growl and drum hits** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Compare the full render without the listening track to the separate recording using 5,760-frame Hann windows every 480 frames at 48 kHz with band edges at 22, 66, 103, 155 and 250 Hz. Replacing 120 short Pressure notes with 20 sustained notes and shaping Jaw with clip envelopes reduced mean absolute band error from 8.23 to 5.76 dB at bars 45–48 and 7.97 to 5.52 dB at 85–88. Error rose by 0.18 dB at both 49–52 and 89–92 after removing six notes under the fills. Live playback with the reference muted matched offline audio sample for sample at beats 112, 176, 336 and 352.
- [x] **Check the drum fills against the recording** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Use the same four bass bands as the sub check and the same eight stereo bands as the offbeat check. After correcting the tom, snare, kick and cymbal hits, full-render bass error fell from 6.33 to 5.11 dB at bars 49–52 and from 6.34 to 5.11 dB at 89–92. Stereo error fell from 4.44 to 4.21 and from 3.86 to 3.66 dB respectively. Bars 89–92 still ran 0.64 dB loud. Compare with the listening track removed and confirm that muted-reference playback matches the offline excerpts at beats 176, 192, 336 and 352.
- [x] **Measure the kick release before the drop** [DAW-ANALYSIS-SPECTRUM]. Keep the starts and velocities intact. Shortening the 12 kicks at bars 17–20 and 25–32 from 0.51 to 0.38 beats reduced four-band bass error over those bars from 5.72 to 5.49 dB. Retain the longer release at 13–16, 21–24 and 33–36 where the shorter kick left too little low end. Live playback from beats 64, 96 and 112 matched the offline excerpts sample for sample.
- [x] **Match Jaw width through the pitch changes** [DAW-ANALYSIS] [DAW-MIDI-ENVELOPES]. Compare the complete render with the listening track removed to the separate recording. Mean absolute error in side-to-mid level per beat fell from 3.85 to 0.11 dB in bar 100 and from 2.67 to 0.91 dB in bar 60. At 300–1,050 Hz the excess in bar 100 fell from 1.59 to 0.36 dB. Mono spectral error fell from 5.43 to 4.49 dB in bar 100 and from 6.20 to 4.87 dB in bar 60. Use 2,048-frame Hann windows every 240 frames at 48 kHz with edges at 25, 100, 300, 520, 1,050, 2,500, 8,000 and 15,000 Hz.
- [x] **Refine the growl in bar 60** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Using the Jaw width check above, the full render without the listening track went from 1.16 dB above the recording to 0.16 dB below it at 300–1,050 Hz. Mean width error fell from 0.91 to 0.37 dB. Mono spectral error fell from 5.00 to 3.97 dB on the last beat.
- [x] **Check the sustained bass at bars 85–88** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. With the four bass bands above, muting Pressure raised mean absolute error from 5.33 to 12.15 dB on the excerpt starting at beat 336. The recording contains energy near 43, 87 and 130 Hz between hits. Rebalancing those partials with a clip envelope lowered full-render error from 5.34 to 4.84 dB in stereo and 5.47 to 5.02 dB in mono.
- [x] **Verify track output** [DAW-ANALYSIS-TRACK]. With the listening track removed, `daw analyze` measured signal on all 31 musical tracks across four-beat excerpts from beats 36, 44, 56, 144, 336, 360 and 432 and eight beats from 260. Live playback with the reference muted matched the offline excerpts at beats 232, 260 and 336 sample for sample. Jaw lit all ten bands at bars 66–67.
- [x] **Check robot range warnings at bars 66–67** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Ratchet and Whoop carry upper notes in the recording. Keep the range labels. Shape the Whoop entrance, Vowels width, Downshift filtering and Jaw falls on the clips. Using the Jaw width check above, mean stereo spectral error in the full render without the listening track fell from 4.03 to 2.67 dB at beats 262–266, 4.96 to 3.71 at 294–298 and 4.11 to 2.81 at 422–426. Mono error fell from 4.24 to 3.01, 5.30 to 4.10 and 4.31 to 3.13 dB respectively. Muted-reference live playback matched nine-beat offline excerpts at beats 260, 292 and 420 sample for sample. All 337 robot notes have moving clip controls.
- [x] **Check the spaces between Jaw notes at bar 75** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Compare the full render with the listening track removed against the separate recording. Measure the strongest frequency in each range with a Hann window every eighth of a beat, zero padded to 48,000 samples. Mean absolute peak level error fell from 10.10 to 1.68 dB at 957–1,019 Hz over beats 294–296 and from 10.19 to 2.89 dB at 1,040–1,140 Hz over beats 296–298. For beats 298–300, adding the second upper partial reduced mean width error from 2.01 to 0.14 dB. Live playback from beats 292 and 298 matched offline excerpts sample for sample.
- [x] **Measure the piano fade** [DAW-ANALYSIS] [DAW-MIDI-ENVELOPES]. Compare consecutive half beats at bars 111–112. Adjusting the chord, reverb and Turbine reduced mean absolute RMS error from 5.91 to 0.62 dB and side-to-mid error from 3.23 to 0.87 dB. The recording still has a more distinct echo. The opening two bars of the chord went from 0.77 to 0.83 dB RMS error. Live playback from beat 432 matched the offline excerpt.
- [x] **Check the low brass at bars 33–35** [DAW-ANALYSIS-PITCH]. Measure the strongest stereo peak from 122 to 234 Hz between 35% and 91% of each beat with a Hann window padded to 48,000 samples. Giving the sustained line its own notes reduced mean absolute pitch error from 23.25 to 0.75 Hz in the full render without the reference. On offbeats at bars 13–16 and 21–24, peak level error fell from 9.72 to 1.80 dB and from 8.52 to 2.34 dB. Eight live checks on five edited tracks matched offline playback sample for sample.
- [x] **Check Jaw and brass together at bars 85–86** [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES]. Muting Pressure raised four-band bass error from 4.83 to 12.15 dB at bars 85–88. Adjusting the brass harmonics and Jaw clip reduced mean absolute error at 520–1,050 Hz from 3.19 to 2.79 dB at bars 45–48 and 3.36 to 2.90 dB at bars 85–88. Measure 2,048-sample Hann windows every 240 samples at 48 kHz on the full render without the reference. From 0.455 to 0.86 beats after beat two of bars 46, 48, 86 and 88, the first crossing of −25 dBFS at 981–1,085 Hz moved from 55–65 ms early to the same window as the recording. Four live checks matched the offline excerpts. Bars 13–36 remained unchanged at 0.84 dB side-to-mid error.
- [x] **Check the bass triplets at bars 93–96** [DAW-MIDI-ENVELOPES] [DAW-ANALYSIS-SPECTRUM]. Rephrase Pressure and the robot clips with triplets. Compare the mix with the reference track removed against the separate recording. Mean absolute level error across 26–70, 70–130 and 130–240 Hz fell from 3.52 to 3.13 dB using 3,072-sample Hann windows every 240 samples at 48 kHz. Jaw, Whoop, Vowels and Pressure all registered on the analyser during the 16-beat playback check. Live output matched the offline render sample for sample.
- [ ] **Check the vocal entrance and final growl** [DAW-ANALYSIS-SPECTRUM]. Isolate the pitched sound around 625 Hz under the first word at bar 52. Check the 300–520 Hz excess in the second half of beat one at bar 108 with Jaw and Vowels muted separately. Keep the listening track out of both renders.
- [ ] **Match dynamics and width** [DAW-ANALYSIS]. The externally limited export measures −8.4 LUFS and −0.3 dBTP. Side energy relative to mid is −7.136 dB against −7.106 dB. Loudness range spans 7.2 LU against 6.6 LU. At 5.2–10.5 kHz the first drop is 0.66 dB low and the second is 0.72 dB low. Across the 75 kick attacks, the new stock kick blend reduced the 120–320 Hz deficit from 2.05 to 0.28 dB and median timing error from 0.87 to 0.64 ms. Check the beater in mono, where eight-band mean absolute error rose from 3.61 to 3.68 dB.
- [ ] **Mix controls** [DAW-DYNAMICS-METER] [DAW-DYNAMICS-LIMITER]. Show both key names and their live gain reduction on the routing canvas. Verify the Master strip and measure inter-sample peaks at the output. The bus sample ceiling alone cannot establish this.
- [ ] **Sound match** [DAW-ANALYSIS-TRACK] [DAW-ANALYSIS-SPECTRUM] [DAW-MIDI-ENVELOPES-MATCH] [SYNTH-DSP]. Compare the growl vowels from bar 53 and piano attacks and decay from bar 77. Isolated tracks verified on `daw analyze` (`TrackAnalysis`, `target/daw/source/analyzer-b53-b77.md`): bar 77 `Piano · Hammers` (dominant 1 kHz) and `Piano · Strikes` (dominant 2 kHz) pass `[OK]`; bar 53 `Robot · Vowels` flagged `[CHECK] vocal: most energy below 150 Hz` on baseline and flipped `[OK]` (`250 Hz` dominant, 500 Hz–16 kHz balanced; pure-reconstruction bar 53–56 10-band MAE 3.12 → 2.07 dB) with `[SYNTH-DSP]` `Formant` filter (`d1433f7e`, `src/synth/tests/formant_journeys.ospml`, `target/daw/source/formant-growl-settings.md`). Still owed: test the [clip matching workflow](../../specs/studio/envelopes.md) independently.

## Analysis and mix advice [DAW-ANALYSIS]

The [Spectral Goldens plan](spectral-goldens.md) [DAW-GOLDENS] covers saving and comparing channel spectra.

- [ ] **Warn when a track should sound but has no output** [DAW-ANALYSIS-TRACK-SILENCE]. In a playback journey, keep another track audible and selected. Trigger a silent patch, then play a working patch through a zero-level cable. Check the row warning, open its analyser and verify the cause and bar. Restore a second route and check that the warning clears. Cover short repeated notes, a held note after seeking, slow attacks, rests, silent audio gaps, mute, solo, missing meters and a loop restart. [Studio spec](../../specs/studio/studio.md#spectral-analysis-and-mix-advice-daw-analysis)
- [ ] **Track scope on the main view**: selecting a track on the Timeline shows its live waveform, 10-band octave spectrum and plain-word range verdict in the track panel (`SpectrumView::trackScope`, `TrackAnalysis::verdictFromBands`, `Playback::stepFocused`, `Streams::spectrumLevels`; journey `analyzerUiJourney` in `src/studio/test/analyzer_ui.ospml` and `daw analyze` verified on bar 53 growls and bar 77 piano). Still owed: remove the patch Audio Output card's empty baseline trace and regenerate its patch goldens [DAW-ANALYSIS-TRACK].
- [ ] Band spectrum per track, bus and Master from the STFT, with peak and RMS, on the Mix page (`SpectrumView::panel`/`masterCard`/`trackPanel` live on Routing Master card, Master/Track/Bus inspectors via `TrackAnalysis::levelsFor` + `synth::Spectra`; journey `analyzerUiJourney` in `src/studio/test/analyzer_ui.ospml`; per-bus live FFT publishing still owed); pitch fit (measured fundamental and partials against the played notes, detuning in cents); per-instrument expected ranges in daw.td with energy outside them reported; a masking report between tracks in the same band; EQ advice (band, dB, reason) applied as a checked project edit [DAW-ANALYSIS] [DAW-ANALYSIS-SPECTRUM].
- [ ] Native Osprey formulas, proofs of their production bodies, and tests on synthetic signals with known spectra [DAW-ANALYSIS].
- [ ] Mix checks per example project run by `make` and red on failure: tonal balance against the genre curve, LUFS and true peak, clipping, masking, mono low end, pitch fit; every project in `tracks/` passes and the mixes that fail are fixed [DAW-ANALYSIS-GATE].
- [ ] Checks per window along the song: a failure alerts at once and marks the bars on the Timeline with track, check, value and limit; tapping it seeks there [DAW-ANALYSIS-TIMELINE].
- [ ] `genre` in daw.td with genre target curves, loudness and dynamic range as versioned data [DAW-ANALYSIS-GENRE].
- [ ] AI review behind an effect: measured spectrum, loudness and masking plus genre in, typed findings out, advisory only, pinned model, timeout [DAW-ANALYSIS-AI].

## MIDI keyboard [DAW-MIDI]

- [ ] The renderer meets [DAW-PERF], then a callback backend plays one track's patch live.
- [ ] The host lists MIDI sources and delivers timed events through the native boundary (CoreMIDI first).
- [ ] Notes play the selected track's patch and record into the timeline at the playhead.
- [ ] Controller learn, stored in the project.

## AI notes [LIVE-NOTES]

- [x] A note module dragged onto any sound source plays it live from words, a bar at a time, two bars ahead; a late bar repeats the last phrase and says so [LIVE-NOTES-CARD] [LIVE-NOTES-CONDUCTOR].
- [x] Two models behind one adapter protocol: MIDI-LLM 1B, and any chat model at an OpenAI-style address [LIVE-NOTES-MODELS].
- [x] Steer, limit, switch, record and undo, by hand, by the prompt box's tools and over OSC [LIVE-NOTES-EDITS] [LIVE-NOTES-RECORD].
- [ ] Prove that the bars a play sounds tile it with no gap or overlap; today a journey checks it over many tempos, meters and ranges [LIVE-NOTES-CONDUCTOR].
- [ ] Hear the module through a macOS audio device, with the model on the Mac's graphics chip, and write down its speed there.
- [ ] A phone or a second app is found and connected from Studio, not from an environment variable [DAW-OSC-PEERS].

## OSC [DAW-OSC]

- [x] OSC 1.0 packet reader and writer in Osprey with bounds checks, as a package with tests: `@osprey/osc` in `src/osc`, its model generated from `osc.td`; seven journeys read and write the specification's examples byte for byte, carry every type at its edges, cut and change a loaded packet at every byte and hold each limit; the hunt driver `src/osc/hunt/packet` runs in CI [DAW-OSC-PACKET] [CI-HUNT].
- [ ] **The OSC in module**: declared in `@osprey/synth` (an `Events/Notes` outlet and eight smoothed control outlets, a prefix setting), in the module browser and saved with the patch; typed OSC events enter a block at their frame; journey: notes and controls played into a patch are heard in Master at their frames, each out-of-range message is refused with its reason, `silence` and removing the module end the held notes [DAW-OSC-MODULE].
- [x] The address router: a checked packet goes to the project addresses or to every module whose prefix it is under; an unknown address is refused [DAW-OSC-MODULE] [DAW-OSC-CHECK]. `OscRoutes` in `src/studio/src/osc_routes.ospml`; journeys play every pitch × velocity, control × value and silence under six prefixes, refuse each malformed message with its reason, route nested and shared prefixes in every order and open bundles in written order; the hunt driver `src/studio/hunt/osc` runs in CI. Project addresses join with the listener.
- [ ] UDP listener on localhost behind an effect. Blocked upstream: ospreylang v0.34 has no UDP socket; a UDP effect (bind, receive a datagram with its sender, send) is requested from ospreylang.
- [ ] Live OSC notes: an OSC note-on starts a voice on the module's track at its arrival frame and its note-off ends it; the live stream holds voices open until their note-off, `silence` or the transport stops [DAW-OSC-MODULE].
- [x] While the song plays, a bridge process takes the project addresses and the AI notes' prompt and switch on UDP 9000 of this computer, and sends the notes and control moves the module plays to one peer, stamped with the time they sound [DAW-OSC-PEERS]. It goes when the UDP effect lands.
- [ ] Addresses generated from daw.td; messages go through the same checked edits.
- [ ] Feedback of playhead, meters and changed values.

## Songs [SYNTH-SHOWCASE] [DAW-DEMO-SOUND]

- [ ] Original example songs in the spirit of Tipper, Amon Tobin and Mr. Bill (inspiration only; no copying of their tracks or sounds), each pushing granular micro-edits and glitch, spectral freeze, morph and formant shifts, FM and phase-distortion basses, physical models, resampled foley, heavy sidechain and bus processing [SYNTH-SHOWCASE].
- [ ] Each song passes the mix checks for its genre [DAW-ANALYSIS-GATE].
- [ ] The example music sounds too simple: Silt Relay hand-authored (arrangement and patches through the synth module palette), its master rendered and listened through the section changes; the other demo songs revisited (Violet Static is finished) [DAW-DEMO-SOUND].

## Native Osprey formulas and Lean proofs [DAW-MATH]

- [ ] The dial, canvas and timeline geometry migrated from Lean: the native source verified through its callers and each newly proved property connected to its production function; notation tracked in the [native formula checklist](https://github.com/Nimblesite/osprey/blob/main/docs/plans/0041-dependent-types-and-mathlib.md#native-osprey-formulas-math-code-native-notation) [DAW-MATH].

## Performance [DAW-PERF]

Profiled with `sample` at 1 ms through `daw-profile`, which returns with osprey-native's probes ([released Osprey](../repo-split/released-osprey.md)). Each row is done only when the same measurement is reported again with the target met. A commit to `packages/synth` is tested against `studio` on a clean `git archive HEAD` copy before it lands.

### Engine [DAW-PERF-RENDER] [SYNTH-RENDER-BLOCK]

- [x] A song with basic tracks and routing renders in at most a fifth of its length and no project in `tracks/` takes more than half: all 11 projects render in 0.055×–0.405× of their duration (`silt-relay` 1.83 s / 33.2 s = 0.055×, `violet-static` 4.61 s / 55.7 s = 0.083×, `codex-version2` 8.84 s / 100.7 s = 0.088×, `elise-motif` 9.58 s / 98.0 s = 0.098×, `phosphor-drift` 22.70 s / 100.5 s = 0.226×, `elise-unbound` 20.61 s / 50.9 s = 0.405×) via native binary `writeFileBytes` WAV output (no `xxd`/`ffmpeg`) [DAW-PERF-RENDER].
- [x] Bars 9 and 10 of the codex project (`target/daw/daw src/studio/tracks/codex-version.pcp <out> 32 8`, ARC) render in under 14 s: measured 0.67 s on Osprey v0.49.0 ARC [DAW-PERF-RENDER].
- [ ] Block kernels for oscillator, filter, gain, mixer and output, judged against the exact signal, not the per-sample renderer: closed-form phase is measured 6 to 70 dB closer to the exact signal ([report](../../reports/block-renderer-accuracy.md)), not proved; kernels that run the same float operations in the same order are tested identical; goldens are regenerated from the more exact output; then the remaining kernels and the daw player rendering through blocks [SYNTH-RENDER-BLOCK].
- [ ] States kept in schedule order and folded, so one node costs one state; `RenderInputs::parameter`, `input`, `held` and `Graphs::node` resolved once per block into the plan; `Renderer::finished` finds the sink once per render, collects a block's samples in one builder and meters once per block; `daw::BusMix` and `Arrangements::bused` fold into a builder once per side; before and after times reported.
- [ ] Ring delay lines: a `FloatBuffer` primitive in C with a checked index, behind a `Result` (an Osprey list has no in-place update).

### Runtime and code generation

Each lands with a regression program in `src/osprey/tests/regressions/` and the before and after of `daw-profile`.

- [ ] Direct element drops for lists whose elements the compiler proves are ARC bodies; `osp_mem_string_length` no longer takes the heap lock per comparison (a literal's length beside its pointer, or a pointer compare first).
- [ ] In-place reuse of unique records and lists in generated code (a record update no longer allocates and copies a dead unique record).
- [ ] String `==` and `!=` take the fast path (equal pointers, one pass over the bytes, a literal's length known at compile time) and no retain or release is emitted for string literals.
- [ ] `listGet (filterList …) 0` becomes a first-match search with no list (a `listFind` built-in or shape recognition; done by hand only in `ui::Lists::find`).
- [ ] Literal lambdas at `mapList`, `filterList` and `foldList` sites emitted inline with no heap environment; element reads inline in proved loops or runtime fast paths shipped as bitcode; loop-invariant effect-free calls hoisted out of lambdas.
- [ ] List literals as one allocation; the list layout passed to the allocation so `osp_mem_set_layout` leaves the allocation path; nested concat, flatten and map fused onto one builder.
- [ ] A `Result` returned by value when matched at once and never stored.
- [x] Build the renderer with `--memory=arc` on every platform (`DAW_MEMORY := arc` in `scripts/make/perception.mk`; removed macOS GC branch and `OSPREY_GC_HEAP_MB=32` workaround; verified on `daw-master-test` and all 11 tracks in `daw-playback-rate`).

### Interface [DAW-PERF-ROUND]

Targets: an event that changes nothing under 0.1 ms, a Timeline or Mix event under 0.7 ms, a resize under 2 ms, a drag under 5 ms mean and 8.3 ms worst in `tests/studio_events.rs` (today 10.6 and 18.2 ms).

- [ ] An unchanged event answered without rebuilding the view (compare the root stamp first; tell only regions whose stamp changed).
- [ ] Knobs kept in a map by name or resolved to an index once per frame; `Header::shift` bound once outside the lambda; `Streams` rows written to the bridge as produced, with no `List<Etch>` in between.
- [ ] Atlas, toolbar and patch subtitle cached; a Patch resize redraws a card only when the card scale changed (2.84 ms today, every card redrawn), with `CardArts` and the templates taking a card's knob values once as a record.

### Build time [DAW-PERF-BUILD]

- [ ] One lowered body per function and type arguments in code generation; `unused_symbols` reuses the gate's solve; objects compiled per module, in parallel, cached by hash: `osprey src/studio --compile --memory=arc --target=macos` takes under 10 s and an unchanged rebuild under 2 s (today about 50 s) [DAW-PERF-BUILD].

## Graph editor [STUDIO-ROUTING-INTEGRATION] [STUDIO-ROUTING-PRESENTATION] [STUDIO-ROUTING-CABLES] [STUDIO-ROUTING-LAYOUT] [STUDIO-ROUTING-TIMELINE]

- [ ] Movable node positions with screenshot and windowed verification; node geometry, pointer interaction and accessibility bounds checked in the real window [STUDIO-ROUTING-INTEGRATION] [STUDIO-ROUTING-LAYOUT].
- [ ] Adaptive canvas resizing restored in the unified editor; the native window matches the original Perception Studio design (fixed-studio tests do not validate the graph editor) [STUDIO-ROUTING-PRESENTATION].
- [ ] Real mouse dragging and cable deletion verified in the rebuilt window; the windowed regression journey captured [STUDIO-ROUTING-CABLES].
- [ ] Nested racks inside a track's patch, with no cable from inside the patch to a project bus, and a refused zero-delay loop [STUDIO-ROUTING-TIMELINE].
- [ ] The detached Timeline keeps session, playhead, selected track and undo history across both windows; rendered states compared with the design on FerroUI [STUDIO-ROUTING-TIMELINE].

## Graph and hosted-playback acceptance [STUDIO-ROUTING-VERIFY] [SYNTH-RENDER-BLOCKS]

- [x] The graph-edit journey driven by pointer events on the canvas sockets and native menus: `socketGraphJourney` in the daw suite adds seven modules from the Add component menu, taps output then input sockets for fan-out and merge, refuses a cycle and an event-into-audio route with the snapshot unchanged, offers no socket for a missing inlet, cuts and redraws a cable and deletes a connected node from its context menu; `graphEditJourney` checks the same edits on the actions [STUDIO-ROUTING-VERIFY].
- [x] Audio journey: `editAudioJourney` in the synth suite proves an unchanged rebase continues sample for sample, a cutoff edit keeps the oscillator and filter banks and changes the sound (and differs from a fresh start), and a routing change sounds different; a mutation that drops surviving state fails it; block partitions and note-off ownership are `partitionJourney` and `midiTimingJourney` [STUDIO-ROUTING-VERIFY] [SYNTH-RENDER-BLOCKS].
- [ ] Hosting loads an existing VST3 binary; discovery and loading never run on the audio callback; scan failures, unsupported buses and absent binaries are typed errors; the selected SDK revision and loaded-binary evidence recorded; exact per-sample automation response and separate controller-state persistence in the worker: `make _synth-vst` [SYNTH-HOST-VST] [STUDIO-ROUTING-VST-WORKER].
- [x] The sample-positioned MIDI source is heard through song playback into Master at its exact frame (there is no audition path, [DAW-GRAPH-OUTPUT]): `midiSourceJourney` starts a MIDI note patch at frames 1200, 2400 and 3600 inside one 7200-frame block and hears it from the next sample on both sides, at the same level, silent after its gate; `stereoTrackJourney` hears a left-only patch only on the left, which a mono path fails, and `midiTimingJourney` proves the source's exact windows [STUDIO-ROUTING-MIDI].
- [ ] Hosted patch journey (`synth-vst`): a note generator through real instrument and effect binaries, controls edited, the stereo tail verified, PCM captured; routed LFO and hosted parameter edits keep frozen graph ownership and refuse stale replies and non-automatable edits [STUDIO-ROUTING-AUDIO-HOSTED] [STUDIO-ROUTING-MODULATION] [STUDIO-ROUTING-MODULATION-HOSTED].
- [ ] Oscillator MIDI input ([STUDIO-ROUTING-MIDI-OSCILLATOR]): attack, crossfades and live topology state migration before click-free realtime MIDI instruments are claimed. Proven in the synth suite [SYNTH-HOST-MIDI-OSCILLATOR] [SYNTH-HOST-MIDI-OSCILLATOR-RELEASE]: numerical pitch and velocity, note ownership, exact block-boundary gating at three rates, long playback (a half-second note in 60 blocks equals one block and is silent after gate and tail), release length and remaining frames, latching only on the matching note-off, foreign and repeated note-offs ignored (a mutation restarting the release fails), retrigger keeping phase.
- [x] Native headless VST journey (`make _synth-vst-ui-headless`; `make _synth-vst-ui` in a window): the menu and canvas drive a real MIDI instrument, two real effects and LFO-controlled gain through 18 graph transactions across three retained workers, with exact effect-chain PCM and sample-positioned MIDI and automation. Headless records are accessibility trees, windowed runs screenshots, and no scan or descriptor is faked [STUDIO-ROUTING-VST].
- [ ] Perception Studio hosts VST3 in its own process and audio engine; the temporary `osprey-vst-worker`, its hex transports and its `audio-device` adapter are deleted in the same change [SYNTH-HOST-VST-INPROCESS] [SYNTH-HOST-VST-TEMPORARY].
- [ ] Hosted plug-ins: windowed screenshots, live graph replacement, graph persistence and plug-in latency compensation [STUDIO-ROUTING-VST].

## Continuous playback and the device queue [STUDIO-ROUTING-AUDIO] [STUDIO-ROUTING-SESSIONS] [STUDIO-ROUTING-CONTINUOUS] [STUDIO-ROUTING-THROUGHPUT] [STUDIO-ROUTING-GRAINS]

- [ ] The desktop host owns session lifetimes, per-request watchdogs and explicit shutdown; malformed or nonzero receipts refused, input and output bounded, children cleared on shutdown, workers removed after every transaction failure [STUDIO-ROUTING-AUDIO-PENDING] [SYNTH-HOST-STREAM-SESSION] [SYNTH-HOST-STREAM-SESSION-DESKTOP]; Windows and Linux execution verified.
- [ ] The retained graph feeds a continuous audio device queue with live graph and parameter changes; edits apply transactionally without restarting playback; the callback only publishes returned buffers and counters; graph block scheduling; non-macOS device adapters, or explicit unsupported-adapter failures [SYNTH-DEVICE-QUEUE] [SYNTH-RENDER-BLOCKS-GRAPH] [STUDIO-ROUTING-SESSIONS] [STUDIO-ROUTING-CONTINUOUS].
- [ ] Sustained zero-starvation playback (granular included) with speaker output quality and comparative runtime evidence; low-latency scheduling, zero-allocation production, state persistence and latency compensation; a ten-minute maximum-workload run with zero starvation [STUDIO-ROUTING-GRAINS] [STUDIO-ROUTING-THROUGHPUT].
- [ ] Reproduced playback failures resolved before smooth sustained playback is claimed; the real device adapter and explicit playback-failure handling pass the windowed and sustained-audio gates [STUDIO-ROUTING-AUDIO].
- [ ] The Undo/Redo journey that removes and reapplies Delay and Mixer nodes: native execution and screenshot evidence [STUDIO-ROUTING-GRAINS].
- [x] Applied graph and parameter revisions and component activity published through Signals with no UI dependency in the package (`@osprey/synth` declares no dependencies): `repatchObserved` in the synth suite reads a replaced graph and a tuned replacement back through a `Signal<Observation>` handler, with revision, block position, applied frequency, an absent parameter refused and the output's meters [STUDIO-ROUTING-DELIVERY] [STUDIO-ROUTING-DIAGNOSTICS].
- [ ] Sustained native playback passes the unchanged zero-empty-queue assertion. Latest verification (2026-11-16): the final sustained native reruns failed it, including one without concurrent test compilation, so the earlier 985,088-frame run is not reproducible evidence. Exact finite VST-chain PCM still passes. Producer throughput needs work; this is not release-ready [STUDIO-ROUTING-THROUGHPUT].

## Macros in the patch [STUDIO-INSTRUMENT-PATCH]

Macro controls build on the synth package's `Macros`, [DAW-CONTROLS-DIAL], [DAW-MIDI-LEARN] and [DAW-OSC], and work in Perception Studio before device faces depend on them.

- [ ] **Amount ([STUDIO-INSTRUMENT-AMOUNT]).** `amount` on `Macro` in `graph.td`, regenerated, saved and loaded with `PatchDocument`; journey: many macros, many amounts, save and reload, `Macros.apply` gives the same graph.
- [ ] **Smoothing ([STUDIO-INSTRUMENT-SMOOTH]).** Macro moves reach the audio through `Smoothers` at 20 ms; a step in the amount gives no sample step above the smoothed bound.
- [ ] **Proofs ([STUDIO-INSTRUMENT-PROOF]).** Lean proofs for switch positions, derived from the shipped source, each failing on a source mutation, in CI (`FitMath.macroValue`'s exact ends, monotonicity and range are proved in `ProductionSpectral.lean.in`).
- [ ] **Detach on direct edit ([STUDIO-INSTRUMENT-AMOUNT]).** Turning a module dial a macro drives detaches that target with a notice; journey: detach, undo, re-attach.

## Instrument face [STUDIO-INSTRUMENT-FACE]

- [x] **Patch and Instrument toggle ([STUDIO-INSTRUMENT-MODES]).** The toggle on the Patch page and in detached Patch windows, with **View → Instrument Mode** in all three keymaps; journey: both windows, many sizes, no module or cable drawn in Instrument mode, no value changed by switching.
- [x] **Default controls ([STUDIO-INSTRUMENT-DEFAULT]).** A panel made from the patch's own parameters, as many as it has, under the track's name; journey: each control across its range, one undo step a turn, OSC and MIDI controller messages routed and refused.

- [x] **Stored controls ([STUDIO-INSTRUMENT-CONTROLS]).** Each patch's own controls in its `routing`, checked on opening; hand-written for all 96 patches of the eleven songs that ship; journey: every control of every song from end to end.
- [ ] **Model ([STUDIO-INSTRUMENT-MACRO]).** Declare the instrument in `daw.td` (controls with id, label, kind, position, size; macro targets with node, parameter, range, curve; MIDI and OSC bindings), generate the code, store it with the patch in the project file; journey: save, reopen, compare every field; a deleted module removes its targets with a notice; a second macro on one parameter is refused with the reason.
- [ ] **Views and modes ([STUDIO-INSTRUMENT-MODES]).** Patch view and Instrument view on one track patch; Play and Edit mode commands with keys in all three keymaps; switching renders identical Master PCM.
- [ ] **Play mode ([STUDIO-INSTRUMENT-PLAY]).** Only controls drawn; a turn moves every target through `Macros` as one undo step; journey: turn each control across its range, assert each target's value and the rendered Master audio change (cutoff from attenuation), undo restores them.
- [ ] **Edit mode ([STUDIO-INSTRUMENT-EDIT]).** Add, drag, resize by handles, grid snap, rename, change kind, delete; one undo step each; fixed control size across window sizes; journey: many controls, many moves and resizes, screenshots per step, undo and redo of each.
- [ ] **MIDI learn and OSC ([STUDIO-INSTRUMENT-REMOTE]).** Learn binds a controller to a control; `/track/<n>/instrument/<control>` with checked edits and feedback; needs [DAW-MIDI] input and the [DAW-OSC] listener first; journey: CC and OSC messages move the on-screen control and the targets; out-of-range messages refused with the reason.
- [ ] **Accessibility ([DAW-ACCESS]).** Name, value, range, kind, focus order and arrow-key steps reported and tested for every control.

## Device faces [STUDIO-INSTRUMENT-DEVICE]

These need the profile model under [Device profiles and the virtual device](../device/device.md#device-profiles-and-the-virtual-device-device-engine-virtual).

- [ ] Design screenshots first, in the style of the [Perception Studio timeline designs](../../designs/studio-timeline/README.md): the device face with four assigned knobs and a footswitch, a macro assigned to a three-way switch, the Devices panel with a device playing an unknown patch, a deploy refused for budget [STUDIO-INSTRUMENT-DEVICE].
- [ ] Device face: choose a profile in Edit mode, assign macros to fixed controls, refuse kind mismatches with the reason, switch faces with identical Master PCM [STUDIO-INSTRUMENT-DEVICE].
- [ ] Panel overlay: export the SVG overlay; the journey compares it with a golden [STUDIO-INSTRUMENT-DEVICE-LABELS].

## Perception Modular as a VST3 plug-in [STUDIO-VST]

One patch with MIDI, audio and OSC in and one Audio Output, inside another DAW ([spec](../../specs/studio/vst3-instrument.md)).

- [x] Ask Osprey for what the plug-in needs: a shared library target with VST3's C interface and a bounded audio path ([osprey#1052](https://github.com/Nimblesite/osprey/issues/1052)), a FerroUI view in a parent window ([osprey-native#163](https://github.com/Nimblesite/osprey-native/issues/163)), and UDP ([osprey#461](https://github.com/Nimblesite/osprey/issues/461)) [STUDIO-VST-NEEDS].
- [x] `PatchPlayer`: one patch as a block processor, notes and velocity in, stereo out, any block size; journey: blocks from 1 frame up give the samples Studio renders [STUDIO-VST-PORTS] [STUDIO-VST-SOUND].
- [x] The plug-in itself on macOS, in Osprey with no VST3 SDK: a host finds it, opens it and plays notes, and each block size gives Studio's samples (`make _modular-vst3-test`) [STUDIO-VST-SELF] [STUDIO-VST-SOUND].
- [x] The same on Windows, and the host's own tempo in place of 120 [STUDIO-VST-PORTS].
- [ ] `PatchPlayer` takes the host's audio, pitch bend, pressure, controllers and tempo changes; journey: each block size gives the same sound [STUDIO-VST-PORTS].
- [x] Fourteen parameters on fixed slot IDs through the instrument's checked edit, and state as a patch document; journey: automate, save, reload, refuse damaged state [STUDIO-VST-AUTOMATION] [STUDIO-VST-STATE].
- [ ] Plug-in window with the Patch and Instrument toggle [STUDIO-VST-WINDOW].
- [x] VST3 installer for macOS: a `.pkg` whose plug-in is played in a VST3 host [RELEASE-INSTALLERS].
- [x] VST3 installers for macOS and Windows, signed, built, installed and loaded in a VST3 host in CI, published by `release.yml` and linked from the download page. Every release after v0.10.0 needs them [RELEASE-INSTALLERS].
- [ ] Steinberg's validator passes and a DAW plays it on macOS and Windows; hostile hosts get refusals and silence [STUDIO-VST-SAFETY].

## Arrangements [SYNTH-ARRANGEMENT]

- [ ] Stereo instruments; `synth::Limiters` stays a module the user places and never lands on Master by itself [SYNTH-ARRANGEMENT] [DAW-TRANSPARENCY].
- [ ] Live Play on Windows and Linux: the audio worker is macOS only, so the Windows installer's Studio renders songs but cannot play them live [SYNTH-ARRANGEMENT] [DAW-WINDOWS-INSTALL].
- [ ] An intro's tempo and key detected instead of measured by hand [SYNTH-ARRANGEMENT].
- [ ] Pluggable processing (after #427 is merged and the user approves): every processing call site in `@osprey/synth` and the daw listed, one effect declared per kind of processing, and each call site routed through its effect with a default handler byte-identical to today's output on the existing goldens [SYNTH-ARRANGEMENT-EFFECTS].
- [ ] The analog summing handler (channel and bus saturation, band limits, seeded noise that rises with channel count, gain tolerances and crosstalk, rail clipping and slew limiting), each drive defaulting to zero; a test that sat(a) + sat(b) differs from sat(a + b) and that zero drive equals the plain sum; a proof per nonlinear stage [SYNTH-ARRANGEMENT-EFFECTS].

## Installers [RELEASE-INSTALLERS]

A release is these, never source code ([spec](../../specs/ci/ci.md)).

- [x] Mac installer: a disk image, checked by installing from it [DAW-MACOS-INSTALL].
- [x] Windows installer: installs, opens, renders and uninstalls on a clean PATH in CI [DAW-WINDOWS-INSTALL].
- [x] Linux installer: a `.deb` package, installed, opened headless, rendered and uninstalled on a clean PATH in CI [DAW-LINUX-INSTALL].
- [x] Mac installer signed with Nimblesite's Developer ID certificate and notarized; needs the Account Holder to create the certificate [RELEASE-SIGNING].
- [x] A release signs and notarizes the Mac installer as soon as the repository holds the Apple secrets; the app opens and plays under the hardened runtime notarization needs [RELEASE-SIGNING].
- [x] A release sends the Mac app to TestFlight as soon as the repository holds the App Store Connect key [RELEASE-TESTFLIGHT].
- [x] The app TestFlight gets starts by its native host, not a shell script, and opens in the sandbox [RELEASE-TESTFLIGHT].
- [ ] First build accepted by TestFlight; needs the app record and the key [RELEASE-TESTFLIGHT].
- [ ] In the sandbox: song history without macOS's `git`, songs picked anywhere, other makers' VST3 plug-ins, the AI models [RELEASE-TESTFLIGHT].
- [ ] Windows installer signed; needs a code-signing certificate [RELEASE-SIGNING].
- [ ] VST3 plug-ins, AI instruments, singing and voice prompts on Windows [DAW-WINDOWS-INSTALL].

## Tests and verification [DAW-TESTS]

- [ ] Every journey gets more input permutations and more assertions per interaction, across the daw and `@osprey/synth` [DAW-TESTS].
- [ ] Scripts and tooling written in Python-flavour Osprey, not Python [DAW-TESTS].
- [ ] One spec, one plan and one test home per feature: overlapping sections and duplicate helpers merged (the deslop gate is green: 3.9% against the 3.93% ceiling; the largest synth cluster is the per-key `RenderInputs::setting` ladder in the operator, physical, spectral and table kernels, kept while it is on the per-sample automated path) [DAW-TESTS].
- [ ] `make ci` passes and a coordinated push is made under the TMC lock [DAW-TESTS].
