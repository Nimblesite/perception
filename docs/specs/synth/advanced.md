# Synth package: grains and advanced synthesis

## Grain envelopes [SYNTH-ADVANCED-GRAINS-WINDOWS]

`GrainControls.window` is a generated `GrainWindow`: `HannWindow` or `AsrWindow(attack, release)`. ASR fractions are finite, positive and sum to at most one; they divide the `duration - 1` sample interval into linear attack, unity sustain and linear release. Both shapes explicitly return zero at the first and last sample. Discrete short grains may miss the continuous peak. Each voice retains its shape and fractions for its lifetime, so graph control changes affect subsequent triggers only. Graph selectors accept exactly 0 (Hann) or 1 (ASR); invalid settings return errors before block rendering. Strict compilation is evidence of integration only; rendered envelope and boundary verification remains pending.

## Asynchronous grain timing [SYNTH-ADVANCED-GRAINS-TIMING]

`GrainScheduler.prepare(position, timing, seed)` accepts generated `PeriodicTiming(period, jitter)` or `ExponentialTiming(mean, maximum)` policies. Exponential mean is finite in [1, 1048576] output samples; maximum is an integer in [1, 1048576]. Each onset advances the retained Park–Miller seed once and samples `ceil(-mean * ln(1 - seed / 2147483647))`, clamped to [1, maximum]. This deliberately bounded, discretised renewal process has a changed mean and probability mass at the cap; it is not an exact Poisson process. The first onset is immediate, no two scheduler onsets share a sample, and each block emits at most 2048 onsets. Switching policy preserves the pending onset and seed; only subsequent gaps use the new policy. Invalid policies and exhausted sample clocks return errors without publishing partial state. Grain Cloud uses the same scheduler and publishes its applied policy through `GrainCloudObservation`. Compilation and source review do not establish statistical or audio correctness; verification remains pending.

## Grain overload and observations [SYNTH-ADVANCED-GRAINS-OVERLOAD]

The grain pool uses reject-new admission. `Grains.trigger` returns `Result<GrainAdmission, ...>` with the next pool and an explicit `accepted` flag. Valid requests at capacity return `accepted=false` without replacing, truncating or restarting any existing grain. Scheduled rendering consumes rejected events, counts them and advances normally; invalid controls/state or exhausted counters still fail the whole immutable operation. Valid requests increment revision; accepted requests also increment the identity counter, so rejected count is their difference. The pool invariant requires revision to be at least the identity counter.

`GrainObservation` exposes active count, capacity, cumulative requested/accepted/rejected counts, zero stolen count, and lifetime-average requested/accepted events per rendered frame. Before the first rendered frame density is zero, while counts remain available. Consumers multiply by the host sample rate for grains/second; these are observed averages, not the configured scheduler rate or an instantaneous estimate. The existing Signal effect publishes this coherent snapshot outside audio rendering. Source review and compilation do not prove audible overload recovery; rendered evidence remains pending.

## Independent grain variation [SYNTH-ADVANCED-GRAINS-DISTRIBUTIONS]

`GrainDistribution` holds ordered minimum/maximum playback controls with identical window settings. Both ends must pass source/control validation. `GrainSeeds` retains one checked seed per source position, playback rate, duration, amplitude and pan. `GrainDistributions.events` accepts at most 2048 ordered nonnegative sample positions, advances each stream once per event, and returns the complete event batch plus next seeds. Empty batches do not advance randomness; fixed ranges still do. Duration is inclusive discrete uniform; other values use bounded linear uniform interpolation. Playback-rate variation is not a semitone-uniform pitch distribution. Equal initial seeds intentionally correlate streams, and finite generator bins have quantisation bias.

`GrainClouds.variedBlock` composes onset scheduling, variation and existing grain rendering as one immutable operation. The returned `GrainCloudState` owns the pool, onset clock and five parameter seeds; caller publication is atomic at this boundary; any error returns neither partial result. Rejected onsets consume their draws and are counted by the player. Existing grains retain their previously sampled controls. Library and graph integration have passed strict compilation; native editor and rendered statistical/replay evidence remain pending.

Graph variation [SYNTH-ADVANCED-GRAINS-DISTRIBUTIONS-GRAPH]: `positionSpread`, `rateSpread`, `durationSpread`, `gainSpread` and `panSpread` default to zero and define symmetric widths clipped to the graph parameter domains. Duration width is an exact integer. `variationSeed` initialises five offset seed states only when preparing a new cloud; subsequent blocks retain those states. The inspector consumes these ordinary descriptors without a second control schema. Changing widths does not reseed or alter active grains. Source-position spread is limited to [0, sourceSize−1], matching the graph center control. Invalid bounds/seed configuration returns an error. Native interaction and audio remain unverified for this integration.

Seeds and spreads: every seed lies in [1, 2147483646]. `GrainDistributions.seeded` derives the five initial states with fixed offsets (0, 104729, 130363, 155921, 196613) modulo the seed domain; it does not promise statistical independence. The graph renders every cloud, zero-spread included, through `variedBlock`, so each scheduled request advances all five streams even when capacity rejects it. Constant-control `GrainClouds.block` requests no variations and leaves the parameter seeds unchanged.

## Granular reference engine [SYNTH-ADVANCED-GRAINS-PLAYBACK]

`Grains.prepare(source, capacity)` accepts 2–1,048,576 finite mono samples in [-1, 1] and a pool capacity of 1–256. `Grains.trigger(pool, controls)` returns a `GrainAdmission` receipt containing `pool` and `accepted`; callers must retain its returned pool. Capacity available means `accepted=true` and a new grain at the current sample position. A full pool returns `accepted=false`, increments the rejected-request count and preserves every existing voice. This explicit reject-new policy keeps scheduled playback advancing instead of failing the block. Active identities are monotonic, unique and never reused within a pool.

`GrainControls` is generated from [grains.td](../../../src/synth/grains.td):

| Control | Unit and accepted range | Behaviour |
| --- | --- | --- |
| `window` | `HannWindow` or `AsrWindow(attack, release)` | Shape is retained for the grain lifetime |
| `start` | Source samples, 0 inclusive to source length exclusive | Fractional initial source position |
| `rate` | Source samples per output sample, -16 to 16 | Negative reverses; zero holds a position |
| `duration` | Output samples, 3–65,536 | Lifetime is independent of rate |
| `amplitude` | Linear gain, 0–1 | Multiplies the grain window |
| `pan` | -1 to 1 | Equal-power placement from left to right |

`Grains.next(pool)` returns a stereo sample and next state. `Grains.block(pool, frames)` returns 1–2,048 stereo frames and next state; cursors and lifetimes carry across calls. The source wraps periodically, including interpolation from its last sample to its first. Both Hann and linear ASR windows have explicit zero endpoints. ASR attack and release are positive fractions of `duration - 1` whose sum cannot exceed one; the remainder is sustain. With very short grains, discrete sampling may miss a narrow peak. Graph parameters `window` (0 Hann, 1 ASR), `attack` and `release` affect newly triggered grains only; unsupported selectors and invalid ASR fractions return errors. Linear interpolation is **not bandlimited**; pitch changes can alias. The caller supplies rate conversion when source and output sample rates differ. Stereo files use a mono downmix.

`Grains.withRegion(pool, region)` selects the absolute, half-open source frame range `[first, limit)` for future triggers. The default covers the entire source. `LoopSource` interpolates the last frame toward the first and wraps in either direction. `OneShotSource` holds the final interpolation tap on the last frame and ends the voice when its cursor exits the region. At zero rate the grain holds its position until its window ends. Changing the region leaves active voices on their original range and boundary policy.

`GrainCapture.prepare(capacity, sampleRate)` creates a bounded mono capture. Call `write` with 1–2,048 finite normalised samples per block. It keeps the newest `capacity` frames (2–1,048,576) and counts all accepted frames. After at least two frames, `freeze` creates an immutable snapshot. `resource` prepares it with a name and MIDI root for the same granular factory that accepts a WAV. `thaw` continues from the same write position. This allocating reference path runs outside the device callback.

Call `Grains.replaceSource(pool, samples)` between render blocks to change the mono source. Active grains finish on the previous buffer. New triggers use the replacement immediately and address its full length with the current boundary policy. The pool releases the previous buffer after its last voice finishes and rejects a second replacement while that buffer still has voices. A failed replacement preserves the pool, clock and admission counts.

Overlapping grains sum without clipping or automatic loudness compensation. Up to `capacity` unity-gain grains can sum constructively; reserve output headroom or use a downstream gain/limiter. The pool rejects new grains on exhaustion rather than stealing an audible grain. Invalid controls, malformed active voices and exhausted counters return errors. Preparation validates the complete source; playback checks samples as they are read.

`Grains.observation(pool)` exposes current and retiring source lengths, the selected region, bounded per-voice cursor/age/region snapshots, request revision, rendered sample position, active count, capacity, requested/accepted/rejected/stolen counts and lifetime-average requested/accepted events per rendered frame. Multiply these densities by the output sample rate for grains/second. At position zero both densities are zero because no duration has elapsed; counts still report requests. Stolen count is always zero under reject-new. A host publishes this snapshot through its handler for `Signal<GrainObservation>`; `Grains.observe()` reads that effect without importing UI code. Revision advances on every valid request, including capacity rejection; accepted count and stable IDs advance only when a voice starts. Invalid requests return errors and leave all counts unchanged. Sample position advances on rendering. Publication and subscriber scheduling belong outside the audio callback.

The allocating reference engine is covered by the synth package journeys. Device callback performance, sustained playback and native control verification are tracked in the [advanced synthesis plan](../../plans/studio/studio.md).

`PitchMarks.prepare(position)` starts a separate causal scheduler for a clean bipolar reference with one upward zero crossing per fundamental period. Feed `PitchMarks.block` 1–2,048 reference samples at the output rate. It marks the first nonnegative sample after a negative one, including across blocks. It needs no lookahead and quantises the crossing to the next sample. It begins marking after the first negative sample. Feed the absolute positions to `GrainScheduler.events` or `GrainDistributions.events`. The reference must supply its fundamental explicitly or have one upward crossing per period. Harmonics, noise and DC offsets can create extra or missing marks. This mode does not estimate fundamental frequency from arbitrary recordings.

For an editable starting patch, use `Patches.grainCloud()` for scattered grains, `Patches.rhythmicGrains()` for a 25 Hz pulse through a resonator, or `Patches.frozenTexture()` for overlapping grains from a frozen A1 capture. Each returns a checked graph with a fixed seed and an LFO cable. Follow the cable to adjust level motion in the cloud and frozen patches or cutoff motion in the rhythmic patch. Render at 48 kHz with `GraphClips.start`, then pass the returned state to `GraphClips.next`.

### Sample-timed grain scheduling [SYNTH-ADVANCED-GRAINS-SCHEDULING]

`GrainScheduler.prepare(position, timing, seed)` creates an independent onset clock. `PeriodicTiming(period, jitter)` retains periodic/jittered scheduling: `period` is 1–1,048,576 output samples, `jitter` is 0 up to `period - 1`, and `seed` is 1–2,147,483,646. The first onset is at `position`. Zero jitter gives a strictly periodic stream; positive jitter varies each following interval within `[period - jitter, period + jitter]`, with at least one sample between onsets. `ExponentialTiming(mean, maximum)` selects asynchronous gaps: `ceil(-mean * ln(1 - seed / 2147483647))`, clamped to `[1, maximum]`. Mean is finite in [1, 1048576] and maximum is an integer in [1, 1048576]. Rounding and capping change the realized mean and create mass at the cap; this is a bounded renewal process, not an exact Poisson process or pitch-synchronous analysis. The configured mean is the underlying exponential scale, not a promise of measured density.

`GrainScheduler.block(clock, frames)` emits absolute positions in `[clock.position, clock.position + frames)` and the next clock, for 1–2,048 frames. An onset exactly at the block end belongs to the next block. The next onset and random state persist across calls, so changing block lengths does not restart either. The generator uses the recurrence `seed = (48271 * seed) mod 2147483647`; each onset advances it once, including when jitter is zero. Mapping its finite state space into interval bins has finite discrete bias; this is not a cryptographic generator. Recreate the clock with the same initial seed to reset the sequence, or a different seed to start another sequence. Parameter edits to an existing clock affect intervals computed after its already scheduled next onset.

`GrainScheduler.events(positions, controls)` maps onsets to `GrainEvent` values. Callers can instead construct events with independently varied source position, rate, duration, amplitude and pan. `Grains.scheduled(pool, frames, events)` applies them **before** rendering their exact sample. Events must be sorted by absolute position, belong to the current half-open block interval, and number at most 2,048. Equal-position events preserve their input order; stale, unsorted and next-block events are rejected rather than silently discarded. `Grains.block` uses this same render path with no events.

When connecting scheduler and player, start them at the same sample position. Retain both returned states only after rendering succeeds; capacity rejection consumes the scheduled event and updates observations while existing grains finish their envelopes. Malformed events or exhausted counters return errors with no partial state to publish. Save the entire clock, including `nextOnset` and the current seed, to resume a patch. These implementations have passed static checking; partition-equivalence and audible scheduling verification remain deferred with automated testing paused.

`GrainClouds.prepare(source, capacity, timing, seed, variationSeed)` composes both primitives at sample zero. `GrainClouds.block(cloud, controls, frames)` checks clock alignment and returns stereo buffers plus one combined next state only when scheduling and playback both succeed. New controls affect newly triggered grains; existing grains retain their controls. A block with no onsets does not apply the supplied controls. `GrainClouds.observation` combines playback activity with the applied timing policy and the next onset, and `GrainClouds.observe` reads its UI-independent Signal. This convenience composition uses the same player/timeline path; it introduces no alternate DSP algorithm.

### Granular graph node

The library side of the Grain cloud module ([SYNTH-ADVANCED-GRAINS-INTEGRATION](../studio/patch-editor.md)).

`Components.granular(identity, resource, capacity, seed)` creates a stereo source node with checked sample metadata/data and twenty-one parameter descriptors: `start`, `rate`, `duration`, `gain`, `pan`, `period`, `jitter`, `window`, `attack`, `release`, `timing`, `maximumGap`, `positionSpread`, `rateSpread`, `durationSpread`, `gainSpread`, `panSpread` `variationSeed`, `regionStart`, `regionEnd` and `boundary`. Region bounds use whole source frames and exclude the end. Boundary 0 loops and 1 plays once. A saved node without any region descriptors keeps the original full-source loop. Timing selects 0 for periodic jitter or 1 for bounded exponential; `period` supplies the integer mean in exponential mode and `maximumGap` caps its gaps. `jitter` affects only periodic mode. `GraphClips` stores typed per-node memory: independent scalar-channel states or one stereo grain-cloud state. The cloud uses `GrainGraph` to decode exact integer timing fields and interleave the same `GrainClouds` output. Its source memory, capacity and sample clock are checked when continuing a graph. A downstream external-node suspension retains already-rendered cloud memory at the end of the pending block; completing the worker response does not render the cloud twice.

The current graph/device rate is 48 kHz and the grain block limit is 2,048 frames. Source sample storage counts toward the graph's existing bounded storage budget. The library node accepts a prepared `SampleResource`, including resources decoded by `SampleResources.decodeWave`; Perception Studio supplies the file chooser and uses MIDI 60 as the import root. Sample-source graph nodes, scheduler event ports and audio-rate modulation adapters remain planned. The node is available in Perception Studio's module picker, with built-in source data and the existing parameter inspector; live graph edits still take effect on playback restart.

Block rendering validates pool and voice invariants once at entry, and uses a private loop that preserves them while consuming checked events. Public `next` and `trigger` calls retain their own validation; sample reads still reject nonfinite/out-of-range source data. Native grain audition has completed through the stereo device path, but the device reported empty-queue callbacks. Continuous throughput and exact output correctness remain unverified; the reduced validation work has no measured speedup claim yet.

### WAV import limits and tuning [SYNTH-ADVANCED-GRAINS-IMPORT]

`WaveImport.decode` accepts one complete little-endian RIFF/WAVE file of 12 bytes to 8 MiB, holding PCM 8, 16, 24 or 32-bit or IEEE float32 samples, mono or stereo, at 8–192 kHz, with 2 to 1,048,576 complete frames. Every other encoding, `WAVE_FORMAT_EXTENSIBLE`, three or more channels, a block alignment or byte rate that disagrees with the format, duplicate or truncated chunks, more than 1,024 chunks, and float samples that are not finite or lie outside [-1, 1] are refused with a message. Unknown chunks are skipped, and odd-length chunks are read with their padding byte. The resource retains both original sample words in each stereo frame. Grain Cloud prepares its mono source with `(left + right) / 2` (`WaveMath.mono`). Swapping the channels changes the resource identity. Nothing is resampled. The resource keeps its own rate, and `SampleResources.playbackRate` sets the grain rate to `(source rate / output rate) · (note frequency / root frequency)`. Perception Studio imports every WAV with root MIDI 60 (C4), so C4 plays the file at its recorded pitch, C5 at twice its speed, and a note that needs a rate above 16 is refused. The scan position (`start`, region bounds and spread) is never changed by pitch. Grains read the source with linear interpolation, which is not bandlimited, so large upward transpositions can alias. Perception Studio replaces a sample only while playback is stopped. Choosing a sample during playback is refused with a message, and Undo and Redo restore the previous resource whole.

## Advanced synthesis proposal [SYNTH-ADVANCED]

The 2026-11-17 proposal defines package behavior and Perception UI requirements. Numerical defaults below are initial engineering choices to validate. The [source collection](research.md#sources-neural-granular-and-physical-synthesis-synth-research-focused) supplies the sources. The [delivery plan](../../plans/synth/advanced.md#advanced-synthesis-delivery-plan-studio-advanced-plan) records dependencies and acceptance evidence. For current implementation and verification status, see the [active synthesis checklist](../../plans/studio/studio.md).

### Shared package contract [SYNTH-ADVANCED-CONTRACT]

Extend the existing typeDiagram graph, render and host schemas with versioned processor variants, processor-specific state, assets and faults. Reuse `Graphs`, `Parameters`, `Observations`, `Repatch`, `Renderer` and `GraphClips`. Reject state whose processor kind, instance, asset generation or prepared format differs. Preserve older processor tags, parameter meanings and patch behavior during migration.

Preparation accepts sample rate, maximum block size, channel layout, voice/event limits and memory budget. It validates assets and allocates all required storage. Initial validation covers 44.1, 48 and 96 kHz and blocks from 1 to 2048 frames. Model-specific constraints may narrow that set and must be visible. Use the prepared format throughout scalar and graph rendering, including `ClipKernels.rendered`. Rate changes require a new preparation transaction. Existing playback continues until the replacement is accepted at a documented boundary.

Every module refusal is a typed `Fault` (`dsp.td`): `InvalidConfiguration` (a setting, state or request outside its declared range), `ExhaustedCapacity` (a buffer, clock or rate limit that cannot hold the request), `MissingResource` (an absent node, parameter, state, input, or a missing or malformed sample file), `IncompatibleLayout` (ports, channels, outputs or retained state that do not fit) or `NumericalFailure` (a nonfinite or out-of-range value). Each carries the sentence a host shows, read with `Faults.detail`. Graph validation keeps its own `GraphFault` union. Hosts convert a fault to text only at their display boundary.

The reference lifecycle is `Lifecycles` ([SYNTH-ADVANCED-CORE-MODELS], `Stage`, `Transition` and `Instance` in `render.td`). `prepared` validates the rate (8,000 to 384,000 Hz) and largest block (1 to 8,192 frames) and returns a Ready instance with silent state at frame 0. Activate moves Ready to Running. ReleaseTail moves Running to Releasing with the graph's tail: every node's declared tail and latency summed, rescaled from 48 kHz to the prepared rate and rounded up. A releasing block renders at most the remaining tail and returns to Ready when it is spent. Reset returns any live stage to Ready with silent state. Prepare re-prepares a Ready instance at a new rate or block, silent, and is refused while Running or Releasing. Dispose ends any live stage and drops its state. Every other transition, and a block of 0 frames or over the prepared size, is an explicit error that leaves the caller's instance unchanged.

Processing receives absolute sample position, an ordered event window, immutable parameter revisions and retained state. Events at the end of a block belong to the next half-open window. Same-frame order uses a stable sequence number. Reject zero-length blocks explicitly. Irregular block splits must preserve the event schedule and seeded random sequence. Observations include applied revision, audio position, resource use, latency, underruns and a typed lifecycle state.

The package owns DSP state and typed asset/model descriptions. Host effects own file selection, decoding, model execution, job scheduling, persistence and devices. Decode JSON into typed data at those boundaries. Define canonical windows, resamplers, damping, mode evolution, force projection and neural output parameterization as native Osprey functions under the synth package source root. Pin the source equations and applicable Mathlib statements, and derive the definitions used by the Lean proofs from the production Osprey syntax trees.

Check byte/frame/channel products before allocation or indexing. Validate finite parameters, decoded samples and model outputs. Assets carry a stable content hash, frame count, sample rate, channel layout, license/provenance and generation. Readers retain a generation through their last use. Accept validated tensor/operator formats with bounded dimensions and operator allowlists. Reject executable deserialization and arbitrary model-side imports. Faults identify the node and operation, including invalid asset, incompatible model, capacity, deadline, nonfinite state and unavailable backend.

Device callbacks exclude model loading, inference scheduling, allocation, disk access and blocking synchronization. Measure producer and callback budgets separately. A failed producer returns a typed fault and publishes a diagnostic. The device reports its fade/mute policy and counts lost frames. Keep errors visible through Stop until acknowledgement. Cancellation releases workers and assets exactly once. Reject stale replies for removed nodes.

### Granular processor [SYNTH-ADVANCED-GRANULAR]

Use one grain kernel for a timestamped-note sample instrument and a live-input processor with a bounded capture ring. Both output stereo with explicit mono conversion when needed. Each grain retains asset generation, start frame, fractional read position, read increment, age, duration, envelope, pan and amplitude. Grain decisions use a per-node seed and absolute spawn index. Existing window, timing and overload behavior is specified above.

| Parameter | Proposed musical controls and defaults |
| --- | --- |
| Position and region | 0–1 within a nonempty validated region, default 0.5. Display corresponding sample time. |
| Size | 2–500 ms, default 50 ms, at least two output frames. |
| Density | 0–200 grains/second, default 20. Zero stops births while active grains finish. |
| Pitch | −24 to +24 semitones, default 0. Include sample-rate conversion in the read increment. |
| Scan | −4 to +4 region lengths/second, default 0. Scan changes future birth positions independently of pitch. |
| Scatter | Position spread 0–1, pitch spread 0–12 semitones, defaults 0. Bound and seed each draw. |
| Direction and window | Forward, reverse or seeded mixture. Default Hann. Verify level and boundaries for each additional window. |
| Pan and level | Spread 0–1, default 0.5. Output gain 0–1, default 0.25. Stereo balance preserves source channels. |
| Capacity | Default 128 active grains per instance across at most 16 note voices. Display prepared limits. |

Apply birth parameters at grain start. Smooth gain and mix at sample rate. Density changes preserve fractional scheduler phase. Tempo sync stores a rational musical duration and uses transport tempo for future births. Active grains survive tempo changes. Manual events share scheduled-event capacity accounting.

A grain reads its source inside a region `[first, limit)` under one of two policies ([SYNTH-ADVANCED-GRAINS-BOUNDARY]); wrap is the default. **Loop** (`LoopSource`, wrap): the cursor advances by the rate and wraps into the region, forward or reverse (`GrainMath.regionCursor`), and the interpolation tap after the last frame is the region's first frame. **One-shot** (`OneShotSource`, stop): the cursor advances without wrapping, the tap after the last frame repeats the last frame, and a grain whose cursor leaves the region ends. **Reverse** is a negative rate under either policy. **Interpolation** is linear between the two taps (`Interpolation.linear`), not bandlimited. Reflect is not implemented. Every interpolation tap obeys the policy, including reverse traversal and one-frame regions; `regionJourney` covers loop and one-shot, forward, reverse and held. Select and measure a bandlimited resampler before claiming production pitch shifting. Grain envelopes reach zero at both endpoints. Define the bounded denominator and maximum gain for window-overlap normalization in the Lean oracle.

Drop new births in deterministic order at capacity, increment a visible counter and publish a capacity observation. Preserve active tails. Note-off stops births for that voice and releases existing grains. Voice stealing releases the oldest voice through a fixed 5 ms ramp. Capacity changes require preparation.

Live Freeze pins a bounded snapshot of the selected region. Sample Freeze holds the scan position. Both continue grain evolution. Prepare bounded storage for live grains to retain their source until completion. Reject a birth visibly if retention fails. Enforce capture boundaries and minimum read lag against uninitialized or overwritten data. Sample replacement preserves old references through their tails. Invalid loads retain the last accepted asset.

### Physical processors [SYNTH-ADVANCED-PHYSICAL]

Provide Exciter, Modal Body, String and Tube processor kinds. The proposed Modal Body set includes bar, plate and membrane models with explicit boundary conditions, mode ratios and shapes. Record source equations and assumptions. A user-defined modal table supplies finite frequency, decay and input/output weights. Reject unsupported geometry or excitation at preparation.

Support strike, pluck, bow and blow gestures with note velocity, pressure, contact position and external audio. Bound strike/pluck pulse duration and energy. Bow friction and reed/airflow excitation feed back through the body. The combined processor owns the bounded solver and its maximum iterations. Report exhaustion as a typed failure. Generic graph cycles retain the existing delay rule.

Modal Body retains displacement and velocity per mode. Contact and observation positions determine input and pickup weights. Provide normalized energy and an exact damped-transition reference for fixed parameter intervals. Fade modes near Nyquist, initially across 0.45–0.49 times sample rate. Measure and constrain energy changes during material morphs as well as checking static poles.

String uses a fractional-delay waveguide with loss, dispersion, excitation and pickup position. Tube declares open/open or open/closed terminations and its radiation model. Pitch calibration includes filter and fractional-delay phase. Record membrane/plate boundary conditions and expose prepared frequency and decay ranges in a capability descriptor.

| Control | Initial contract |
| --- | --- |
| Pitch | MIDI or 20–4000 Hz, default 220 Hz, intersected with the model's prepared range. |
| Decay | T60 of 0.02–30 seconds, default 2 seconds. Expose frequency-dependent damping separately. |
| Brightness/material | 0–1, default 0.5. Document the physical mapping per model. |
| Contact/pickup | 0–1, defaults 0.25 and 0.5. Nodal positions can cancel modes. |
| Modes/voices | Initial maximum 64 modes per voice and 16 voices. Resource changes require preparation. |
| Coupling | 0–1, default 0, mapped to a validated passive connection. |

Coupled bodies exchange energy bidirectionally with a common clock and joint state. Expose topology and stability limits. Prove or numerically bound the discrete energy balance across damping, excitation and automation. Examine internal state before the final output limiter.

### Neural processors and generated assets [SYNTH-ADVANCED-NEURAL]

A neural waveform generator is optional and later: no instrument, patch or test depends on one, and none ships until it declares its own latency, memory budget and degradation behaviour (what plays when the model is missing, late or fails) as a separate contract.

Define separate lifecycles for RAVE-style audio-to-latent timbre transfer, DDSP harmonic/noise voices driven by pitch/loudness or MIDI, neural codec encoding/decoding of typed assets, and text-to-sound jobs producing immutable samples. Each capability needs a real supported model path.

A model manifest carries content hash, format/runtime versions, family, input/output channels, sample rate, input normalization, frame/hop sizes, lookahead, receptive history, latent/codebook dimensions, parameter names/ranges, reset behavior, maximum output frames, memory budget, license and available training-data provenance. Show missing provenance. Reject incompatible model/codec pairs. Distinguish discrete codebook indices from latent tensors and allow interpolation only where the model defines it.

Preparation loads and warms the model, validates outputs, measures target-device execution and establishes latency. Chunk adapters retain context and overlap across graph blocks. Delay the dry path by algorithmic latency for wet/dry mixing. Prepare model replacements independently and commit with a bounded block-boundary crossfade. Unavailable runtimes and unsupported models expose an actionable fault and disable Play for that node.

DDSP Audio mode exposes pitch confidence and voiced/unvoiced status. At low confidence apply the documented voiced-gain release while preserving the noise path. MIDI mode uses note expression and bypasses analysis. Manifest ranges govern pitch shift, harmonic/noise balance and input gain. RAVE axes use manifest labels or numbered dimensions. Physical meanings and pitch preservation need evaluation.

Codec import/export retains codebook version, quantizer count, sample rate, frame length and channel layout. Bounds-check tokens before lookup. Bandwidth changes select a supported configuration and trigger preparation. Failed decoding reports the job and preserves the previous asset. Decoded, recorded and generated samples share the validated playback lifecycle.

Text generation takes prompt, seed, duration, model revision and model-specific guidance. Initial duration is 1–30 seconds, default 5, capped by backend capability. Track Idle, Queued, Running, Cancelling, Ready and Failed by stable job ID. Cancellation and timeout invalidate late results. Ready enables separate Preview and Insert sample actions. Save exact audio and generation metadata because backends can differ for a given seed. External services require explicit configuration and visible upload scope.

### Prompt-driven instruments [SYNTH-ADVANCED-NEURAL-INSTRUMENT]

A `PromptInstrument` track plays its MIDI with a sound described in words. The model is the instrument: it streams audio and hears each note as it comes. No model is built in or preferred.

**One process a model.** An adapter `src/toolchain/models/<maker>.py` wraps a ready-made model behind one line protocol, so adding a model changes no Osprey code. Its manifest (`ModelManifest` in `src/studio/models.td`) is `<maker>.json` beside it, read by Studio and the adapter alike. It then reads one JSON event a line:

| Event | Fields |
|---|---|
| `context` | the whole `TrackContext`: title, tempo, meter, timing spans, sample rate, key with its confidence, a chord a bar, the track's notes |
| `prompt` | `text`, `seed`, `settings` (the value each setting starts on), `drums` (every note is a hit), `live` (notes come as they are played) |
| `note` | `pitch`, `velocity`, `on`, `frame` |
| `control` | `address` (a setting's key), `value`, `frame` |
| `lyrics` | `text`, `words` of `text`, `start`, `end` |
| `voice` | `id`, or `recording`, a path |
| `render` | `frames` |
| `stop` | |

`frame` is the transport's 48 kHz frame, or -1 for now. An audio model answers `render` with exactly that many frames of interleaved stereo little-endian float32 on standard output; a note model answers with `note` events at or after the window's start. A note that arrives after its frame is dropped and counted, never played late. News (`ready`, measured `speed`) goes to standard error.

**The context is the song's.** A project names no key, so the key is the best fit of the pitched tracks' note lengths to the Krumhansl-Kessler profiles, and carries its correlation as `confidence`. Each bar's chord is the triad its notes spell, or `none`.

**On the MIDI clock.** Notes are placed on transport frames, never by a timer. A model answers a note late and hears it on a coarse step, so the adapter runs it ahead of the transport, finds where each attack came out and reads the sound from the offset that puts the attack on its frame. Keys played live cannot be heard ahead, so they keep the model's own delay.

**No pretending.** The manifest's `uses` says how each part reaches the model: `input` (a real model input), `words` (added to the prompt), `applied` (done to the audio afterwards) or `ignored`. Studio shows that beside the model's name, licence and needs, with the speed measured on this computer.

### The model and its settings are patch parameters [SYNTH-ADVANCED-NEURAL-SETTINGS]

An AI instrument's patch is one module wired to the output. Its first dial picks the provider and model. The others are the numbers that model says it takes: Magenta RealTime 2 has temperature, top-k and how strongly it is held to the prompt, the notes and the drum hits, whether the bar's chord tones may join its notes, and its output gain. They are turned like any dial, by hand or by a prompt, and are saved with the project.

- A manifest's `settings` gives each one a key, label, range, starting value and when a change is heard: `playing` (from the frame it changes on) or `start` (from the next Play).
- Changing the model keeps the prompt and every setting both models have, held to the new model's range. The rest start where the new model starts them. A track that is given a model, loses it or changes it while the song plays keeps the sound it has, and the new one is heard from the next Play.
- `moves` change a setting at a beat, so a render and a play hear the same automation.
- A value past the range, a setting the model does not have or a model that is not listed is refused.
- A dial turned while a model is ahead of the play is heard from the first frame not made yet. A track made whole before the play keeps the sound it has, and the dial is heard on the next Play. A loop of written notes is made in its first pass and repeats it exactly ([DAW-TRANSPORT-LOOP]), so a dial turned in a later pass is heard on the next Play too. A track with a note module hears new notes and dials in every pass.
- Effects go on the bus the instrument plays into, not in its patch. A send carries the instrument's sound to a second bus at the send's level.

### The render clock waits [DAW-RENDER-CLOCK]

A song is played in blocks of frames. Its clock is the count of frames made, never the wall's, so rendering stretches time to fit the computer: a block is mixed only when every track has made its part, and a slower computer takes longer and writes the same bytes. Every track, note, control and model reads that one clock.

- Rendering prints how far the song has come and its speed beside real time, such as `played 3 of 22 s at 0.14x real time`.
- A model's sound is kept in `<folder>/models/<key>/take.raw`, keyed by the track context, prompt and settings, so an unchanged track is read back instead of made again.
- An audio device cannot wait. Before live playing, a model is timed: at 1.5 times real time or faster it plays live, otherwise its whole track is made first, to the last frame the play can reach, and `<folder>/progress.txt` says how far it has come.
- Every track's model name is checked before any model starts, so a song with a bad one starts none.
- A model ends with its play: when the song is over, when another track's model stops, and within a second when the renderer is stopped or killed.
- `src/toolchain/models/install.sh` installs Magenta RealTime 2 for the app and for a checkout. The installed app carries the adapters and their manifests, and its launcher names their folder in `PERCEPTION_ADAPTERS`.

### Combined grain and body method [SYNTH-ADVANCED-HYBRID]

The hypothesis is that body-state-dependent grain contacts give the player control over attack texture and resonant memory within one evolving instrument. Neural granular synthesis, differentiable modal synthesis, integrated granular/modal haptics and neural event-driven instruments constrain originality claims. [Prior-art comparison](research.md#combining-the-methods-and-assessing-originality-synth-research-hybrid)

Represent each grain as a finite contact gesture with time, duration, location, latent descriptor, force envelope and energy allowance. Select a recorded microtexture or decode a learned one into prepared bounded storage. Contact location projects force into spatial modes. Every grain acts on the same displacement/velocity state, which the pickup reads. Previous-tick modal energy summaries and contact history influence subsequent selection and timing.

At a fixed 128-frame control tick, summarize the body state. Evaluate a bounded controller using the summaries, player's gesture, material descriptor and seeded event index. Validate event times, positions, durations and energy allocations. At each sample, accumulate contact forces through modal input weights, advance the damped state and read the pickup. Retain the absolute control clock across block splits. One tick of feedback delay resolves the dependency.

Allocate the finite per-tick excitation budget using nonnegative normalized weights. Compute discrete work against current velocity. Choose force amplitude through a bounded calculation and debit the allowed energy increment, including positive work from changes in modal frequency, mass or basis. If no valid update fits, retain prior body parameters and report a constrained update. Check the energy inequality in Lean against the native Osprey update before optimizing.

Train offline on licensed contact recordings and synthetic bodies. Learn grain-selection/latent trajectories and contact parameters through the differentiable reference renderer. Keep train/validation/test splits disjoint by recording and body geometry. Use multiresolution spectral, onset, decay, pitch and constraint-violation losses. Retain a selectable fixed analytic baseline. Report learned-controller failure and stop its event production.

Evaluate three experiments independently: energy-conditioned contact scheduling, offline inverse estimation of an editable grain dictionary and physical material from reference sound, and text-conditioned generation of a bounded contact/material trajectory for asset inspection before performance. Each has its own manifest, latency contract and failure state.

Initial limits are 64 active contacts, 64 modes, one body voice and stereo pickups. Expose Texture, Contact rate, Contact size, Material, Body memory, Interaction, Energy and Seed, with each mapping or unit visible. Interaction scales body-state features continuously to the open-loop baseline at zero. Body memory maps to T60 and Energy to the per-tick work budget.

Compare ordinary grains routed through a resonator, open-loop contacts, analytic state-dependent contacts, learned contacts without energy features and the full method. Match assets, seeds, modes, excitation budget, latency and loudness. Changing only the initial body state must change subsequent contact traces with Interaction enabled and leave them identical at zero.

### Acceptance contract [SYNTH-ADVANCED-VERIFY]

Extend existing package and Perception journeys. Record fixtures, model hashes, toolchain versions, tolerances and hardware. At declared rates exercise blocks of 1, 17, 64, 127, 128, 257 and 2048 frames and irregular partitions. Compare final states and PCM. Fixed-backend deterministic paths require identical event traces and relative/absolute PCM tolerance of 1e-6 against reference. Measure neural cross-backend tolerances per model.

Granular acceptance covers empty/truncated assets, overflow dimensions, nonfinite samples, one-frame sources, reverse boundaries, freeze/replace during tails, zero/max density, seeded replay, ring wrap, overload counters and cancellation. Require pitch error below 2 cents on calibrated sinusoids. Compare alias energy at transposition extremes to a high-quality reference and establish the quality threshold before promoting a resampler.

Physical acceptance covers impulse spectra, nodal cancellations, pitch/decay sweeps, solver limits, rates, extreme geometry and automation. Target isolated linear-mode frequency error below 2 cents and fitted T60 error below 5 percent. Verify the energy inequality during unforced decays and coupled transitions, including hidden state, against physical and numerical references with known assumptions.

Use genuine licensed fixtures for all four neural capabilities. Cover channel/hop adaptation, pitch confidence, manifest/tensor corruption, codebook indices, resampling, replacement, deadlines, worker loss, cancellation and stale results. Report reconstruction/spectral metrics and level-matched listening by held-out monophonic, polyphonic, transient and noise class. Mocks establish lifecycle evidence only.

Record contact traces, controller inputs, energy debits and mode trajectories for each hybrid ablation. Use held-out bodies and textures, objective onset/decay metrics and randomized loudness-matched listening. Preserve negative results. Adoption requires repeatable controllability or perceptual value within budget. Novelty claims require broader prior-art review.

## Built families [SYNTH-ADVANCED-BUILT]

Every family below is a set of independent, UI-free modules: models are declared in typeDiagram (`physical.td`, `tables.td`, `spectral.td`, `phase.td`, `fitting.td`), formulas live in native Osprey (`PhysicalMath`, `TableMath`, `SpectralMath`, `NonlinearMath`, `PhaseMath`, `FitMath`), and each module has `configure` (typed rejection of invalid controls), `initial` (explicit state) and `next` (one sample). Graph nodes wrap the same modules; the graph runs at 48 kHz and all storage counts against its 1,920,000-sample budget. These are allocating list-based **reference** implementations: nothing here is verified realtime, and spectral and reverb nodes cost milliseconds per sample in the graph renderer. Automated test suites are paused; the evidence quoted is from scratch measurement programs and is recorded in the [plan](../../plans/studio/studio.md).

| Node (`Components`) | Ports | Controls (units) | Latency / state |
| --- | --- | --- | --- |
| `exciter` | → audio | strength (linear 0–1), duration (1–48,000 frames), interval (frames, 0 once), excitation (0 impulse, 1 seeded noise), colour (0 white–1 dark) | Park–Miller seed fixed at preparation |
| `resonator` | audio → audio | frequency (Hz < 0.45 fs), decay (T60 s), gain, response (0 band-pass peak, 1 struck) | two-pole state; edits keep stored energy |
| `modalBank` | audio → audio | body (0 string, 1 bar, 2 membrane, 3 bell), modes (1–8), fundamental (Hz), decay (T60), brightness, strike (0.01–0.99) | 8 slots; modes ≥ 0.45 fs silent; idealised ratios |
| `waveguide` | audio → audio | pitch (20 Hz–0.45 fs), decay (T60), brightness, dispersion (allpass −0.95–0.95), pickup (0–0.5) | capacity bounds the lowest pitch |
| `fractionalDelay`, `lossFilter`, `allpass` | audio → audio | delay (samples), loss gain ≤ 1 and brightness, allpass coefficient | linear interpolation is not bandlimited |
| `wavetable` | → audio | pitch (Hz, negative reverses), position (0–1 morph), level | octave mip levels, exactly bandlimited per level |
| `additive` | → audio | pitch, partials (0–64, fractional fades), tilt, odd/even, decay, damping, inharmonicity B, stretch, retrigger interval | peak-safe sum; partials fade between 0.4 and 0.45 fs |
| `spectral` | audio, optional side → audio | transform (0 pass, 1 freeze, 2 band, 3 shift, 4 smear, 5 morph), hold, low/high (Hz), shift (bins), amount, mix | latency size − 1; dry path aligned |
| `shaper` | audio → audio | curve (tanh, hard, cubic, fold), drive, bias, level, ADAA, 2× oversampling | ADAA ½ sample; oversampling 15 samples |
| `reverb` | audio → audio | size, decay (T60), damping, diffusion, mix, freeze | Householder FDN; freeze is lossless with muted input |
| `shifter` | audio → audio | shift (±5 kHz), ring, mix | Hilbert pair ~20 Hz–0.47 fs |
| `phaseOperator` | optional modulation, sync → audio | frequency, shape (plain, PD, windowed PM, WPPM), breakpoint d, two pulse index/ratio/offset sets, PM depth (cycles), FM spread (Hz), feedback, level | not antialiased |

Sources: Smith, *Physical Audio Signal Processing* (waveguides, loss filters, pick-position combs, allpass dispersion); textbook modal ratios (approximations, not instrument measurements); Fletcher's stiff-string inharmonicity; Allen–Rabiner overlap-add with periodic Hann windows; Parker, Zavalishin and Le Bivic, DAFx 2016 (first-order ADAA); Niemitalo's polyphase Hilbert coefficients; and M. Smart, *Wave Pulse Phase Modulation*, DAFx25, equations (1) and (3)–(9), transcribed exactly in `phase_math.ospml`.

`Fitting` searches chosen automatable parameters offline: it renders candidates through the production `Graphs`/`Renderer` path, scores Hann-windowed log power spectra against a power-of-two target, explores uniformly for a quarter of the budget and then refines with a (1+1)-ES. It is deterministic for a seed, bounded to 16 parameters and 10,000 evaluations, and `start`/`advance` expose single evaluations for progress and cancellation. `apply` returns a separate revalidated graph; the original is never modified. `Patches` builds reproducible example graphs for every family, including a seeded grain cloud exciting a modal body, followed by spectral processing, waveshaping, LFO-controlled gain and reverb (that one needs `GraphClips`, because the mono reference `Renderer` rejects control ports).

### Offline fit provenance [SYNTH-ADVANCED-LEARNED]

`FitReports.fit(graph, config, training, evaluation)` uses the package’s log-spectrum fitter on the training clip. Supply two normalised, mono 48 kHz references of a supported FFT length. Each reference carries a source identifier and licence. The wrapper rejects identical identifiers or identical sample arrays. The caller supplies genuinely independent recordings or disjoint excerpts.

The report carries the method identifier, implementation licence, both source records, search configuration (including seed and bounds), fitted values, training loss history and a separate evaluation loss. Evaluation scores the selected values once and never influences the search. The original graph remains available. Use the fitter’s explicit apply operation to adopt the values.

### Core signals [SYNTH-ADVANCED-CORE-SIGNALS]

`Activities` and `SnapshotSlots` publish bounded activity snapshots and triple-slot state transfers for the advanced families off the audio path, without adding any UI dependency to `@osprey/synth`.

### Physical primitives [SYNTH-ADVANCED-PHYSICAL-PRIMITIVES]

`PhysicalMath`, `DelayLines`, `Interpolation`, `LossFilters`, `Allpasses`, `StrikeCombs`, `Exciters`, `Resonators` and `PhysicalKernels` provide the composable delay, damping, dispersion, excitation and coupled-mode building blocks shared by waveguides and modal bodies.

### Physical instruments [SYNTH-ADVANCED-PHYSICAL-INSTRUMENTS]

`Waveguides`, `BowedStrings`, `ModalBanks`, `Meshes` and `StringVoices` assemble those primitives into tuned strings, bowed junctions, modal bodies and 2-D finite-difference membranes with declared pitch, decay and stability bounds.

### Tables and additive banks [SYNTH-ADVANCED-TABLES]

`TableMath`, `Wavetables`, `PartialBanks` and `TableKernels` provide octave-bandlimited wavetable banks and up-to-64-partial additive banks with Nyquist fade guards, Fletcher inharmonicity and peak-safe normalisation.

### Spectral core [SYNTH-ADVANCED-SPECTRAL-CORE]

`Ffts`, `SpectralMath`, `SpectralFrames`, `SpectralStreams`, `SpectralPartials` and `SpectralKernels` implement Hann-windowed STFT analysis, frame transforms (freeze, band pass, bin shift, smear and Blend/Envelope/Partial morphing) and constant-overlap-add resynthesis.

### Spectral pitch [SYNTH-ADVANCED-SPECTRAL-PITCH]

`SpectralPeaks` provides peak-locked phase-vocoder pitch shifting (Laroche and Dolson, 1999) with optional formant preservation, used by `PitchShifter` and `AutoTune`.

### Nonlinear waveshaping and effects [SYNTH-ADVANCED-NONLINEAR]

`NonlinearMath`, `Waveshapers`, `Oversamplers`, `Shifters`, `Diffusers`, `FeedbackMatrices`, `Reverbs` and `EffectKernels` provide ADAA waveshaping, half-band oversampling, polyphase Hilbert frequency shifting and lossless Householder FDN reverberation.

### Phase modulation and distortion [SYNTH-ADVANCED-PHASE]

`PhaseMath`, `PhaseOperators` and `OperatorKernels` implement phase distortion, phase modulation, windowed phase modulation and Smart's Wave Pulse Phase Modulation (DAFx25) with averaged self-feedback and graph-routable modulation.
