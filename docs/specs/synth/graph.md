# Synth package: graph, signals and rendering [SYNTH]

The [advanced synthesis proposal](advanced.md#advanced-synthesis-proposal-synth-advanced) specifies the neural, granular, physical and combined methods; the application built on this package is specified in [Perception](../README.md). The [implementation checklist](../../plans/studio/studio.md) tracks delivery and verification.

Status — implementation in progress. The initial package extracts Perception's pure pitch, waveform, modulation, sample and WAV functions. Typed graph validation/scheduling, reactive parameter snapshots and stateful scalar reference oscillators, ADSR and filters now have passing package journeys. The real-time renderer and advanced algorithms remain requirements, not completed features. Research sources and candidate experiments are in [the research guide](research.md#sources-and-experiments-synth-research).

`@osprey/synth` is an independent synthesis library for instruments, effects, offline rendering and future plug-in hosting. It contains no UI, native widgets, canvas rendering, networking, session management or operating-system audio-device code. Perception and Light Orchestra are examples using the library. The orchestra's number of phones and instruments must not constrain library design.

## Components and routing [SYNTH-GRAPH]

A component has an instance identity, typed input/output ports, parameter descriptors, explicit persistent DSP state and observable state. A graph composes components by connecting ports, chaining stages, splitting outputs, mixing inputs and routing modulation. Component kinds include oscillators, noise, envelopes, LFOs, filters, amplifiers, panners, mixers, delays, nonlinearities, spectral processors and future external plug-ins. Components are reusable without the graph editor or any UI framework.

Ports distinguish audio, control and timestamped events. Audio ports declare channel layouts; parameter ports declare units, ranges and modulation semantics. Connections cannot silently reinterpret hertz as normalised values, mono as stereo, events as samples or control-rate values as audio-rate signals. Explicit adapters handle rate conversion, channel conversion, scaling and smoothing. Multiple inputs require a declared mixer/combiner rather than an implicit ordering rule.

Graph preparation validates missing/duplicate identities, endpoint existence, port direction, rate/channel compatibility, resource budgets and cycles. Feedback requires an explicit delay with a documented minimum; algebraic loops are rejected unless a dedicated bounded solver component owns them. Preparation determines scheduling, buffer reuse and latency compensation before rendering. Rejected edits preserve the running graph. Graph replacement occurs at a documented boundary with an explicit state-transfer/crossfade policy.

A track patch can hold any number of components and cables that fit in memory. Both the editor and project loader validate endpoint identities, port compatibility and exclusive inlet ownership. Among components ready to run, the scheduler chooses the earliest in project declaration order. A delay that closes a feedback loop publishes its previous samples before consuming its input, and the graph renders in spans no longer than the shortest such delay. A delay outside a loop waits for its source like any other component, wherever the patch lists it, so it never cuts a block up (`delayOrderJourney`). The offline clip executor checks the sum of retained output channel widths multiplied by block length against its 16,777,216-sample budget before allocating audio buffers. The same patch can therefore admit a short block when a longer block exceeds available clip storage.

### Reference API [SYNTH-GRAPH-API]

`Graphs` validates typed ports and compiles a deterministic schedule, rejecting cycles without explicit delay. `Parameters` checks edits against descriptors and applied revisions; `Observations` reads component values through `Signal<Observation>` without a UI dependency. `Oscillators`, `Envelopes` and `Filters` provide explicit-state scalar reference processing. These record/list-based paths have **not** been verified as allocation-free audio callbacks.

`Components` supplies mono oscillator, filter, gain, mixer, delay and output nodes. `Renderer.start` validates/allocates an offline reference graph, `Renderer.block` carries state across blocks, and `Renderer.automated` applies ordered parameter changes at exact sample positions. `Renderer.observed` produces the next typed meter/parameter snapshot for Signal handlers. The current reference graph supports sine sources and mono routing; other oscillator shapes are available through `Oscillators` directly. For multichannel patches use `GraphClips`.

**Oscillator shapes and performance timbres** are implemented in [waves.lean](../../../src/synth/src/waves.lean). The production synthesis formulas live in eleven native Osprey modules. [SYNTH-DSP-PROOFS](dsp.md#mathematical-sources-and-proof-obligations-synth-dsp-proofs) lists the properties checked against production source, their assumptions and their references.

`Performance.wave` provides UI-free scalar Glass, Bass, additive Pulse and FM Orbit timbres, with harmonic tone and metallic ring-modulation controls. Light Orchestra calls it from its producer thread and keeps delay storage and audio devices in its host. Echo and Schroeder-style reverb currently belong to that host adapter. They are pending extraction into reusable graph processors. Oversampling and measured alias rejection remain outstanding.

### Channels [SYNTH-GRAPH-CHANNELS]

In this library, as in audio file formats, a "channel" is one signal inside an audio stream, such as left or right. In Studio a channel is the whole stream, so a stereo track output is one channel holding two signals ([DAW-TERMS-CHANNEL](../studio/studio.md)). Anything the user reads uses Studio's meaning.

The channel count is unlimited. A layout is an ordered list of named channels; stereo (left, right) is the default, and 5.1, 7.1, 7.1.4 and any wider layout are equally valid. Every instrument and processor renders whatever layout its output port is prepared with: oscillators, samplers, grains, physical models and effects are written per channel over the layout, never as fixed mono or stereo code paths. Mono is the one-channel layout, not a special case.

Four graph components handle channels, and nothing else changes channel count:

- **Split** turns one N-channel port into N one-channel outputs, in layout order.
- **Join** turns N one-channel inputs into one N-channel port with a declared layout.
- **Route** is a channel matrix: each output channel takes any input channel, or silence. It reorders, duplicates and drops channels explicitly.
- **Mix** sums several ports of one layout into one, with per-input gain. A panner places a mono source across any layout with equal-power gains whose squares sum to 1.

A cable connects ports of identical layout only. Converting stereo to 5.1, downmixing a WAV or upmixing a voice is a visible Route or Mix node in the graph, so no channel is silently dropped. A project track declares its output layout, and Master's layout is the project's. Every node carries the project's layout, stereo by default, from source to Master.

All canonical public data models are declared in typeDiagram and generated into Osprey/host representations ([CONV-OSPREY]). Stored patches include schema and component versions; unsupported versions return an explicit error. No silently substituted component or zero-valued parameter hides a failed load.

#### TypeDiagram Osprey code generation [CONV-OSPREY]

Every canonical model schema (`*.td`) is compiled into immutable Osprey records, tagged unions and JSON/wire codecs by `scripts/make/osprey-schema.mjs` (or typeDiagram's own emitters). Generated files carry a `@generated` banner citing `[CONV-OSPREY]` and are never edited by hand.

In Perception Studio’s Add component picker, choose **Channel split** for a separate mono port per lane, **Channel join** to assemble them, or **Channel route** to reorder lanes. The default route swaps left and right. `Components.routeChannels(id, width, map)` takes one input index per output lane, with −1 for silence. **Mixer** combines two inputs of equal width, with independent linear gains from 0 to 1. **Panner** spreads one mono input across the prepared output order at equal power. Position −1 selects the first lane, +1 the last, and intermediate positions blend adjacent lanes. `Components.mix` and `Components.panner` accept widths from 1 to 64.

### Module switches [SYNTH-GRAPH-SWITCH]

Any module can carry an `enabled` parameter, 1 or 0. `ModuleSwitches` decides what a module gives while it is off:

- An effect hands its input through, so switching off a gain or a reverb leaves the dry sound. An LFO rests at 1. A panner hands it to every channel at full level.
- A module that only makes or carries sound is silent: oscillators, grain clouds, envelopes, Audio Output, Stereo, Split, Join, Route and Downmix. A notes module plays no notes.
- A delay that closes a feedback loop is silent, because its input depends on its own output.
- A hosted plug-in is not asked for sound. Its input passes when it has as many channels as the output; otherwise it is silent.

The switch takes effect at a block boundary without a fade, so it can click. The [switch journey](../../../src/synth/tests/switch_journey.ospml) turns each kind off and on while it plays.

### Reference graph replacement [SYNTH-GRAPH-REPLACE]

`Repatch::apply` validates and prepares a complete replacement outside the callback and returns its audio state and applied observation together. Its caller publishes that result at a block boundary. Compatible surviving identities retain oscillator phase, filter integrators, delay memory and valid parameter values; changed processor kinds or port layouts start with fresh state. Removed nodes lose their state and parameters. The sample position is preserved and the observation revision advances, invalidating stale UI commands. Missing surviving DSP state, incomplete audio routes, invalid retained values and stale snapshot positions are explicit errors; the caller retains its previous graph on rejection. This scalar reference path allocates during preparation and is not a real-time callback implementation. Topology edits may change output amplitude abruptly; a crossfade policy remains required before claiming click-free live editing.

## Signals and external interfaces [SYNTH-SIGNALS]

Every component exposes typed Signals for its parameters and observable state, using Osprey's `Signal<T>` mechanism without depending on `@osprey/native`. A consumer can observe one component, selected parameter fields, voice activity, envelope position, meters, transport and diagnostics. Instance identity distinguishes two components of the same type. Parameter descriptors provide names, units, ranges, default values, scaling and automation eligibility, allowing an application to build controls without the synth library drawing them.

Signal reads observe immutable snapshots identified by the applied parameter revision and audio sample position. A UI, recorder, remote controller or headless test can supply the Signal handler. UI writes become typed commands/automation events, not mutation of memory that the audio callback is reading. Accepted parameter changes carry an applied revision/sample position so the interface can distinguish requested values from audible state.

Audio-rate signals are DSP streams; `Signal<T>` observation is the reactive state interface. They are related but not interchangeable. The audio thread publishes through bounded preallocated storage without executing observers. A non-real-time consumer publishes coherent Signal snapshots at a configurable cadence (initial UI target 30–60 Hz); slow subscribers coalesce to the newest snapshot. Meter peaks are accumulated over the interval, so coalescing does not erase overloads. Losing UI frames never loses note-off events or changes DSP timing.

A disconnected UI must not stop audio. With no observers, DSP runs with the same output. Reattachment reads a complete current snapshot. Diagnostics use bounded codes/counters from the callback; formatting, structured logging and delivery occur outside it. Exposing Signals alone does not prove thread safety: publication and ownership require concurrency tests.

## Routed modulation [SYNTH-GRAPH-MODULATION]

A normalized sine LFO is a separate control-rate component with its own phase and frequency. A controlled-gain node takes distinct audio and normalized-control inputs; one control sample broadcasts across all audio channels while audio cables retain their declared width. The transfer functions are authored in `waves.lean`, and the renderer shares oscillator state handling with audio oscillators. Missing controls and values outside zero through one are explicit errors. Native menu actions and canvas cable actions use the same rate/unit/channel validation.

The current graph clip path renders modulation at sample resolution. This establishes LFO-driven stereo amplitude modulation. Hosted parameter routes are described below; continuous device processing remains delivery work.

### Modulator modules [DAW-MODULATORS]

The palette's modulators are an ADSR envelope gated per voice by its MIDI input (attack, decay, sustain, release, curve, velocity depth, retrigger or legato), an LFO (sine, triangle, saw up and down, square with pulse width, sample and hold, smoothed random; hertz or tempo-synced rate, phase, note retrigger or free-running, fade-in, unipolar or bipolar), an envelope follower, a step sequencer, a multi-segment envelope and macro knobs. A control cable into any automatable parameter adds the source times the cable's depth to the dial's value, clamped to its range; each voice runs its own modulator state. Plan: [Modulator modules](../../plans/studio/studio.md).

A modulation (`Modulation { source outlet destination key depth }` in `Graph.modulations`, added with `Graphs::modulate`) joins a control outlet to one automatable parameter. On every sample both renderers add the outlet's value times the depth to the parameter's value, clamped to its declared range, before the component renders; the component waits for its modulator in the schedule, so a loop through modulation is a `Cycle`. A repeated outlet and parameter (`OccupiedInput`), a missing endpoint (`MissingNode`), a non-control outlet (`InvalidPort`), an undeclared parameter (`MissingParameter`), and a non-automatable parameter or a depth beyond ±10⁶ (`InvalidParameter`) are refused, and the graph is unchanged. A Studio patch stores its modulations in `Routing.modulations`; a song saved before modulations existed opens with none, and a modulator that only moves a dial is heard through that dial.

The envelope (`synth.envelope`, `EnvelopeModules::component`) has one notes inlet and one control outlet. Its attack, decay and release are 0 to 10 s, and its sustain and velocity depth are 0 to 1. A note-on with velocity above zero takes the envelope from the level it is at back into attack, and that note becomes the held one. Only the held note's note-off, or a zero-velocity note-on, releases it. Each frame applies that frame's notes, then advances the curve one sample. The outlet is the level times `1 - depth + depth × velocity`. A block refuses forged state, out-of-range or unordered notes, more than 1,024 notes, settings outside the curve's ranges and an unconnected inlet, each with its reason.

The LFO (`synth.lfo`) has a rate of 0 to 20 Hz, a shape selector, a phase offset (0 to 1 cycle), a square width (0.01 to 0.99) and a depth (0 to 1). The shapes are 0 sine, 1 triangle, 2 ramp up, 3 ramp down, 4 square, 5 sample and hold and 6 smoothed random. The random shapes draw one seeded Park–Miller value per whole cycle: sample and hold keeps it for the cycle, and smoothed random glides linearly to the next cycle's value. The outlet is `1 - depth + depth × shape` at the running phase plus the offset. The kernel keeps its phase and its whole cycles run, so any block partition plays the same values. A shape selector that is not a whole number from 0 to 6, or a setting outside its range, is refused with its reason.

LFO timing settings are set by hand and never modulation targets; Studio's panel shows `sync`, `polarity` and `retrigger` as switches and `shape` and `division` as lists of names: `sync` (0 hertz, 1 tempo-synced), `division` (0 to 17: whole, half, quarter, eighth, sixteenth and thirty-second notes, each straight, dotted and triplet), `tempo` (20 to 400 bpm), `fade` (0 to 10 s, automatable), `polarity` (0 unipolar, 1 bipolar), `origin` (0 to 86,400 s into the song) and `retrigger` (1 restarts the cycle on each note, 0 runs free from `origin`). A synced or free-running LFO reads whole cycles of its sample count as a ratio of whole numbers, so a cycle that ends on a frame ends exactly however long the song runs. Fade-in scales the depth from none to full; a bipolar outlet is `depth × (2 × shape − 1)`. Studio sets every LFO's `tempo` to the song's and its `origin` to the note's start in seconds, so a free-running LFO continues the song's cycle on any note.

## Verification and delivery [SYNTH-VERIFY]

- [x] Extract reusable synthesis from Perception without introducing a UI dependency into the package.
- [x] Run Perception's existing full interaction/voice suite before and after extraction.
- [x] Collect foundational and recent primary research with implementation experiments.
- [x] Add independent package tests and package governance/coverage integration (package journeys and a 90% minimum own-source line coverage gate).
- [x] Implement typed graph construction/validation, routing, chaining and explicit feedback scheduling; the mono reference graph now executes sources, mixing, filters, gain and delay feedback.
- [x] Expose component parameters/state through typed Signals and verify independent component IDs, applied revisions and rejected stale edits; concurrent publication remains pending.
- [x] Implement stateful reference DSP and reproducible sample-accurate block processing, including parameter automation and per-component peak/RMS observations.
- [ ] Verify generated native callback allocation/locking behaviour and target-device deadlines.
- [ ] Establish spectral, stability, continuity, polyphony and overload evidence.
- [ ] Integrate Perception and Light Orchestra through the same reusable engine.
- [ ] Add VST3 hosting after the component/graph boundary is verified.

Test complete instrument journeys with many notes, automation events and routing changes. Use isolated numerical tests where mathematical or real-time isolation is necessary. Compare against independent analytical or high-precision references ([SYNTH-TEST-SPECTRUM] spectrum and pitch probes checked in `ProbeMath.lean` and `clip_journeys.ospml`); record seeds, sample rates, block partitions and tolerances. Keep exact PCM goldens only where cross-target numerical behaviour is defined, and retain listening artefacts under `target/` for review. Screenshot tests belong to consuming applications, not this UI-free library.

## Rendering and real-time contract [SYNTH-RENDER] [SYNTH-PERFORMANCE]

Preparation takes sample rate, channel layout, maximum block size, voice/component counts and event capacity. Rendering uses caller-owned/preallocated buffers and explicit component state. The callback performs no allocation/free, GC, blocking locks, file/network I/O, logging, model loading or unbounded work. Osprey compilation to native code by itself does not prove this property; inspect and instrument the generated callback path. If current runtime facilities cannot satisfy it, report the gap and keep that path outside the callback.

Events carry sample offsets and stable ordering within a block. Note ownership, retrigger, sustain, per-note expression, voice stealing and release policy are explicit. Automation supports ramps with declared interpolation, avoiding accidental block-rate steps. Different legal block partitions of one event timeline must yield equivalent sound and final state within a documented numerical tolerance.

Initial production rate targets are 44.1, 48 and 96 kHz, with irregular block sizes including 1, 31, 64, 127, 256 and 1024 samples. Real-time synthesis requires a bounded lookahead buffer ahead of the hardware callback so blocks finish without starving output: Perception targets **≤ 5 ms** of lookahead by default and keeps that lookahead **user-adjustable** to trade latency against headroom for heavier graphs or slower CPUs ([DAW-TRANSPORT-LOOKAHEAD]), separate from any individual module's declared algorithmic latency (such as brickwall limiters or STFT processors). A platform may negotiate other rates only through checked preparation. Rate changes, device loss, transport jumps and reset have defined state transitions. Peak CPU, callback deadline misses, latency, memory and output quality are measured separately on named hardware. No hard-real-time guarantee is implied by a desktop operating system.

Invalid configuration is rejected before activation. Runtime failures return a typed fault and bounded diagnostics. A host may explicitly choose to silence a failed stream, but it must also surface the failure; silence is not a fabricated successful render. Non-finite input, parameter overflow and numerical instability have specified handling and tests.

## Stateful multichannel blocks [SYNTH-RENDER-BLOCKS]

`ClipKernels.block` accepts and returns independent per-channel kernel state alongside interleaved samples at the hosted path's 48 kHz rate. Unequal block partitions retain oscillator/LFO phase, filter integrators and delay history. The component must exactly match its prepared graph entry, and state identities, channel counts and block capacities are checked before processing. The existing whole-clip entry point initializes state and delegates to this same implementation.

`GraphClips.start`, `next` and `replied` schedule those states across complete acyclic graph blocks. A typed pending request owns the frozen graph, current block buffers and kernel states; only its named external node can supply the checked response. The graph clock advances once the entire block completes. MIDI note ownership and the 128-frame automation grid use that absolute clock, including unequal block sizes and positions beyond the bounded whole-clip window. A continuing graph that loses or duplicates required kernel state is rejected.

This is producer-side, allocating reference execution. It does not establish allocation-free device callbacks, persistent VST sessions in Perception, graph-wide streaming scheduling or uninterrupted device playback; those integration steps remain required.

### Block-rate rendering [SYNTH-RENDER-BLOCK]

`BlockRenderer`, `BlockKernels`, `BlockInstrumentKernels` and `BlockTableKernels` render whole blocks of frames in one pass using closed-form oscillator phase anchored at a whole frame count and chunked delay-line shifts, matching the per-sample DSP contracts across arbitrary block splits (`Renderer::sooner` picks automation and note split points).

A Studio note reads its controls once a tick of 64 frames, counted from its own onset, so the same note sounds the same wherever in the song it starts and whatever blocks a device asks for. What a tick makes past a block's end waits for the next block. v0.10.0 counted ticks from each 8,192-frame block, so a note's sweep moved with its place in the song.
