# The engine [SYNTH-RENDER-BLOCK] [SYNTH-ADVANCED-CORE-SIGNALS]

RENDER-BLOCK is rendering in blocks: every module has one block kernel, and any way of cutting a render into blocks gives the same sound. CORE-SIGNALS is what the renderer and the screen tell each other without locks: control writes, activity and snapshots.

↑ [All synth modules](README.md)

### EngineMath [SYNTH-MODULES-ENGINEMATH]

Generated exact-arithmetic formulas for the engine's DSP and block-rendering primitives: degree-10 Maclaurin cosine polynomial and Lagrange remainder bound, closed-form oscillator phase ramp, first-order allpass recurrence, fractional delay tap and waveguide/bow/wavetable kernel coordinates, automation event selection (`soonerFrame`), block-split meter accumulation, shaper/tail timings, stereo downmix, linear mixing, resampling playback step and 8-bit PCM normalization. Shaper latency summation, meter splitting, event selection and playback-rate scaling are our own design.

- **Papers:** [NIST DLMF §4.19](https://dlmf.nist.gov/4.19), eq. (4.19.2): degree-10 Maclaurin series for $\cos x$ with Lagrange remainder $x^{12}/12!$; [Puckette periodic](https://msp.ucsd.edu/techniques/latest/book-html/node14.html): closed-form periodic phase advance; [Puckette wavetable](https://msp.ucsd.edu/techniques/latest/book-html/node27.html): wavetable read position and frame morphing; [Smith bowed string](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html): neck/bridge waveguide delay split; [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): 8-bit offset-binary PCM normalization
- **Definition:** [engine_math.lean](../../../../src/synth/src/engine_math.lean), which generates the Osprey: `cosPoly10`, `cosPoly10TailBound`, `rampPhase`, `tapPosition`, `bowSectionDelay`, `pickDelay`, `tableReadPos`, `tableLerpScaled`, `mergedEnergy`, `mergedPeak`, `rmsFromEnergy`, `sampleEnergy`, `modeEnergy`, `shaperLatency`, `scaledTail`, `monoDownmix`, `playbackStep`, `tailAtRate` and `pcmNorm8`
- **Proof:** `cosPoly10EvenAndRemainderUnder6e7`, `closedFormPhaseMatchesStepByStep`, `instrumentKernelParity`, `wavetableReadParity`, `metersIgnoreBlockCuts`, `activityEnergyNonNegative`, `timingsLatencyAndTailExact`, `waveMathExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves even degree-10 cosine symmetry with remainder below $5 \times 10^{-7}$ on $[-\pi/2, \pi/2]$, step-by-step and block-split phase parity, kernel tap/waveguide/wavetable bounds, meter split associativity and exact RMS, independent oversample + ADAA latency summation, and exact PCM/downmix/resampling identities; leaves out floating-point rounding
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### EngineLayout [SYNTH-MODULES-ENGINELAYOUT]

Generated exact-arithmetic formulas for the engine's RIFF/WAVE headers, 32-bit two's-complement PCM words, VST3 worker wire framing, MIDI event ordering, interleaved buffer indexing, kernel storage sizing, latency path alignment, 128-frame automation alignment, snapshot coalescing, lifecycle tail stepping, Kahn topological dependency countdown, linear control scaling and bypass gain. Buffer layouts, storage caps, alignment grids, coalescing counters and bypass unity gain are our own design.

- **Papers:** [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): 8-bit and float32 RIFF payload sizes, byte rate and word-padded chunk offsets; [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): ordered note-on/note-off offsets and non-overlapping step gates
- **Definition:** [engine_layout.lean](../../../../src/synth/src/engine_layout.lean), which generates the Osprey: `riffSize8`, `riffSizeFloat32`, `wavByteRate`, `waveChunkEnd`, `waveRiffPayload`, `signed32`, `packetBytes`, `windowOffset`, `chunkCap256`, `noteOffOffset`, `stepOnset`, `clampedGate`, `interleavedSlot`, `limiterStorageLen`, `spectralStorageLen`, `alignWait`, `gridAlign128`, `coalescedSkipped`, `releaseNext` and `atLeastOne`
- **Proof:** `waveFileHeaderSizesExact`, `signed32IsTwosComplement`, `hostPacketTransportAndWindowOrder`, `midiEventsStayOrdered`, `interleavedLayoutAndKernelStorage`, `latencyCompensationAlignsPaths`, `snapshotCoalescingAndLifecycleTail`, `countFloorIsPositive` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): WAV headers have their true sizes, signed words are two's complement, events and packets stay in order, every interleaved place is inside its buffer, and paths of different latency line up; on exact whole numbers, so sizes near 2^63 are left out
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Activities [SYNTH-MODULES-ACTIVITIES]

Off-audio-path activity snapshots reporting sounding voice counts, capacity pressure, freeze status and stored DSP energy for physical strings, modal banks, spectral streams and FDN reverbs. The activity record schema and −120 dB modal threshold are our own design.

- **Papers:** none, our own design: UI-free activity snapshots and stored-energy metering
- **Definition:** [activities.ospml](../../../../src/synth/src/activities.ospml): `squared` calls `EngineMath::sampleEnergy` and `modes` calls `EngineMath::modeEnergy`
- **Proof:** `activityEnergyNonNegative` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves sample and complex-mode energies are non-negative, sign/axis symmetric and vanish at silence
- **Test:** [observation_journey.ospml](../../../../src/synth/tests/observation_journey.ospml)

### BlockInstrumentKernels [SYNTH-MODULES-BLOCKINSTRUMENTKERNELS]

Chunked block kernels for multi-delay and complex instrument processors (`Reverb`, `Waveguide`, `Bowed`, `PhaseOperator`) using pre-dropped read-only delay-line views bounded by the shortest delay. Chunked `listDrop` delay shifting is our own design.

- **Papers:** [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): four-line FDN Householder reflection; [Schroeder 1961](https://doi.org/10.1109/tau.1961.1166351): series input diffusers; [Smith bowed string](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html): split neck/bridge waveguide delay lines
- **Definition:** [block_instrument_kernels.ospml](../../../../src/synth/src/block_instrument_kernels.ospml): `tapPrep` calls `EngineMath::tapPosition`, `guideLoop` calls `EngineMath::pickDelay`, `bowedBlock` calls `EngineMath::bowSectionDelay`, alongside `ChirpStages`, `Reflections`, `Glides`, `LoopLosses` and `PhaseMath`
- **Proof:** `instrumentKernelParity` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves delay-line tap coordinates stay in `[0, len - 1]`, neck + bridge bow delays sum identically to `loopD`, and waveguide pickup delay stays in `[0.5 * tuning, tuning]`; called DSP formulas are additionally proven in `ChirpStages.lean`, `Reflections.lean`, `Glides.lean`, `LoopLosses.lean` and `PhaseMath.lean`
- **Test:** [block_kernel_journeys.ospml](../../../../src/synth/tests/block_kernel_journeys.ospml)

### BlockKernels [SYNTH-MODULES-BLOCKKERNELS]

Native $O(n)$ per-block DSP kernels for every scalar-state and modulated processor in the single block engine (`Delay`, `FractionalDelay`, `StrikeComb`, `Allpass`, `LossFilter`, `Smoother`, `Resonator`, `Exciter`, `Shaper`, `Shifter`, `Filter`, `HighPassFilter`, `Oscillator`, `Amplifier`). Block-level parameter pre-binding and modulation-lane dispatch are our own design.

- **Papers:** [Zavalishin 2020](https://web.archive.org/web/20260201221722/https://www.native-instruments.com/fileadmin/ni_media/downloads/pdf/VAFilterDesign_2.1.2.pdf): trapezoidal SVF stages; [Rader 1967](https://doi.org/10.1109/PROC.1967.5634): coupled-form resonator recurrence; [Smith loss](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html): one-zero loop loss; [Regalia 1988](https://doi.org/10.1109/5.3286): first-order allpass recurrence
- **Definition:** [block_kernels.ospml](../../../../src/synth/src/block_kernels.ospml): `advancePhase` calls `EngineMath::rampPhase`, `allpassLoop` calls `AllpassStages::first`, `lossLoop` calls `LoopLosses::lost` and `svfStage` calls `VoiceMath`
- **Proof:** `firstAllpass` in [AllpassStages.lean](../../../../src/proofs/synth/exact/AllpassStages.lean) and `closedFormPhaseMatchesStepByStep` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves the first-order allpass lossless, unity at DC and half the rate and a pure delay at zero, and exact closed-form phase parity across steps and block splits; called SVF/mode/loss formulas are additionally proven in `VoiceMath.lean`, `CoupledModes.lean` and `LoopLosses.lean`
- **Test:** [block_kernel_journeys.ospml](../../../../src/synth/tests/block_kernel_journeys.ospml)

### BlockRenderer [SYNTH-MODULES-BLOCKRENDERER]

Perception's single node-level block engine: every graph (`GraphClips` and `Renderer`) executes every node through `BlockRenderer::channel` with anchored closed-form oscillator/LFO phase ramps and native block kernels. Anchored phase-ramp partitions and 32-frame control-rate fallback sub-blocks are our own design.

- **Papers:** [Puckette periodic](https://msp.ucsd.edu/techniques/latest/book-html/node14.html): closed-form periodic phase accumulation
- **Definition:** [block_renderer.ospml](../../../../src/synth/src/block_renderer.ospml): `rampAt` calls `EngineMath::rampPhase`, driving `oscChannel`, `lfoBlock` and `samplePlayerBlock`
- **Proof:** `closedFormPhaseMatchesStepByStep` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves closed-form `anchor + frames * step` equals step-by-step accumulation on every frame and stays invariant under arbitrary block splits; called SVF and interpolation formulas are additionally proven in `VoiceMath.lean`
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### BlockTableKernels [SYNTH-MODULES-BLOCKTABLEKERNELS]

Native block kernels for `TableOscillator` combining pre-selected mipmap tables with closed-form phase when unmodulated, a fixed-frequency modulated fast path, and a 4-inlet per-sample control scan. The fixed-frequency pre-selected mipmap fast path is our own design.

- **Papers:** [Puckette wavetable](https://msp.ucsd.edu/techniques/latest/book-html/node27.html): bandlimited wavetable oscillator lookup and frame morphing
- **Definition:** [block_table_kernels.ospml](../../../../src/synth/src/block_table_kernels.ospml): `readTable` and `readTableFast` call `EngineMath::tableReadPos`; `tableStaticLoop` and `tableFastLoop` call `EngineMath::tableLerpScaled`
- **Proof:** `wavetableReadParity` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves read coordinates stay strictly inside `[0, size)` and amplitude-scaled frame morphing hits both endpoints and stays bounded between adjacent frames
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### ClipInputs [SYNTH-MODULES-CLIPINPUTS]

Checked audio, event and control input resolution for rendered graph clips without implicit channel conversions or silent missing-cable fallbacks. Typed port contract matching and split-outlet extraction are our own design.

- **Papers:** none, our own design: checked clip cable routing and interleaved sample lookup
- **Definition:** [clip_inputs.ospml](../../../../src/synth/src/clip_inputs.ospml): `interleavedAt` computes flat indices via `EngineLayout::interleavedSlot`, alongside `completed`, `audioPort`, `tapped`, `routed`, `sourceChannel`, `layout` and `requestAt`
- **Proof:** `interleavedLayoutAndKernelStorage` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves every valid `(frame, channel)` maps strictly inside `[0, frames * channels)` with zero overlap
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### ClipKernels [SYNTH-MODULES-CLIPKERNELS]

Multichannel offline component executor that deinterleaves wired inlets, runs independent per-channel DSP state through `BlockRenderer::channel`, and interleaves channel outputs back into a `NodeClip`. Per-channel state isolation and length-keyed recording checks are our own design.

- **Papers:** none, our own design: multichannel deinterleave, per-channel kernel execution and interleave packing
- **Definition:** [clip_kernels.ospml](../../../../src/synth/src/clip_kernels.ospml): `downmixPairs` calls `EngineMath::monoDownmix`, `deinterleave` reads via `ClipInputs::interleavedAt` (`EngineLayout::interleavedSlot`), and `packed`/`blockWith` manage per-channel states
- **Proof:** `waveMathExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): the mono mix it makes is the mean of both channels, never louder than the louder one; leaves out slicing and per-channel states, which have tests only
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### ClipLayouts [SYNTH-MODULES-CLIPLAYOUTS]

Exact port-layout contracts and pre-allocation memory/delay bounds for the multichannel graph executor, rejecting mismatched bus widths and oversized clips before any buffer is allocated. All port rules and capacity budgets (16M sample cache, 1.92M delay samples) are our own design.

- **Papers:** none, our own design: exact processor port contracts and pre-allocation memory caps
- **Definition:** [clip_layouts.ospml](../../../../src/synth/src/clip_layouts.ospml): `bounded` checks the total cache footprint via `EngineLayout::interleavedSlot`, alongside `supported`, `optional`, `connected`, `channels` and `validClipAt`
- **Proof:** `interleavedLayoutAndKernelStorage` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves frame-by-channel sample sizing and per-processor storage bounds stay non-negative and strictly within declared budgets
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### Commands [SYNTH-MODULES-COMMANDS]

Typed UI/controller parameter-write receipts transitioning from `Pending` to `Applied` (with incremented snapshot revision) or `Rejected` (preserving the prior snapshot unchanged). The command receipt state machine is our own design.

- **Papers:** none, our own design: immutable pending/applied/rejected parameter command receipts
- **Definition:** [commands.ospml](../../../../src/synth/src/commands.ospml): `pending` and `resolve` delegate validation and revision increment to `Parameters::apply`
- **Proof:** `aCommandSettlesOnce` in [Commands.lean](../../../../src/proofs/osprey/Commands.lean): a command settles as applied or as rejected, with the right snapshot either way, and settling it again changes nothing
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml)

### Components [SYNTH-MODULES-COMPONENTS]

UI-free factories for every built-in synth processor, producing validated `Node` descriptors with named parameters, units, bounds and typed ports. Component parameter layouts and defaults are our own design.

- **Papers:** none, our own design: UI-free synth node factories and parameter descriptors
- **Definition:** [components.ospml](../../../../src/synth/src/components.ospml): constructs every built-in `Node` and `Cable` descriptor shared by graphs, Studio patches and tests
- **Proof:** `anOptionIsThereOnce` in [Components.lean](../../../../src/proofs/osprey/Components.lean): an option is in a module exactly once however often it is given, and nothing else of the module changes; leaves out the ranges and labels of the built-in modules, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Descriptors [SYNTH-MODULES-DESCRIPTORS]

Declares normalized `0–1` control scaling (logarithmic for positive-minimum Hertz/Seconds, linear otherwise), routed control-inlet combination rules (`Replacing`, `Multiplying`, `Exponential`, `Unmodulated`) and human-readable processor titles. All scaling rules and titles are our own design.

- **Papers:** none, our own design: normalized control scaling and inlet modulation descriptors
- **Definition:** [descriptors.ospml](../../../../src/synth/src/descriptors.ospml): `fromControl`, `toControl`, `scale`, `modulation` and `title`
- **Proof:** `bothWaysUseOneScale`, `everyRuleHasAControlInput` in [Descriptors.lean](../../../../src/proofs/osprey/Descriptors.lean): a control is read on the scale it is shown with, and every routing rule leads to a control input the module has; leaves out the titles
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml)

### EffectKernels [SYNTH-MODULES-EFFECTKERNELS]

Block-level parameter decoding and packed DSP state layouts for `Shaper`, `Shifter`, `Formant`, `Compressor` and `Limiter` in the shared block engine. Packed state vector sizes and block wrappers are our own design.

- **Papers:** none, our own design: packed block-kernel state layouts for nonlinear and dynamics effects
- **Definition:** [effect_kernels.ospml](../../../../src/synth/src/effect_kernels.ospml): `limiterStorage` calls `EngineLayout::limiterStorageLen`, alongside `compressorBlock`, `limiterBlock`, `formantBlock`, `configure` and `prepare`
- **Proof:** `interleavedLayoutAndKernelStorage` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves limiter state storage `27 + 3 * lookahead` stays at least `30` floats and grows strictly with lookahead
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Faults [SYNTH-MODULES-FAULTS]

Typed error detail extraction across the synth's five `Fault` classes (`InvalidConfiguration`, `ExhaustedCapacity`, `MissingResource`, `IncompatibleLayout`, `NumericalFailure`). The five-class typed fault union is our own design.

- **Papers:** none, our own design: five-class typed synth fault detail extraction
- **Definition:** [faults.ospml](../../../../src/synth/src/faults.ospml): `detail` matches all five `Fault` variants exhaustively
- **Proof:** `everyRefusalKeepsItsWords` in [Faults.lean](../../../../src/proofs/osprey/Faults.lean): the sentence a module refuses with is the one `detail` gives back, in all five classes
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### FitReports [SYNTH-MODULES-FITREPORTS]

Reproducible training and held-out evaluation wrapper over `Fitting`, enforcing labelled licensed 48 kHz clips with distinct training and evaluation sources before scoring. The training/evaluation separation protocol and report record are our own design.

- **Papers:** none, our own design: distinct-source training and held-out evaluation harness
- **Definition:** [parameters.ospml](../../../../src/synth/src/parameters.ospml): `FitReports::fit` validates metadata, FFT length, normalised samples and distinct source identities before calling `Fitting::fit` and `Fitting::evaluate`
- **Proof:** `theScoreIsFromAClipTheFitNeverSaw` in [FitReports.lean](../../../../src/proofs/osprey/FitReports.lean): the fit is given the training clip alone and the score is measured on the other, different clip
- **Test:** [graph_journeys.ospml](../../../../src/synth/tests/graph_journeys.ospml)

### GpuLaunch [SYNTH-MODULES-GPULAUNCH]

Shared GPU accelerator mode selection (`OSPREY_GPU`), handled `GpuBackend`/`GpuFallback` CPU fallback launcher, and device-legal float32 trigonometric and arithmetic kernels (`cosTurn`, `sinTurn`, `power32`, `abs32`, `max32`) with max error below $6 \times 10^{-7}$. The fallback effect launcher and quadrant reduction are our own design; `cosHalf` evaluates the float32 rounding of the degree-10 Maclaurin cosine polynomial.

- **Papers:** [NIST DLMF §4.19](https://dlmf.nist.gov/4.19), eq. (4.19.2): degree-10 Maclaurin series for $\cos z$ with alternating-series Lagrange remainder $x^{12}/12!$
- **Definition:** [gpu_launch.ospml](../../../../src/synth/src/gpu_launch.ospml): `cosApprox` calls `EngineMath::cosPoly10`, `cosErrorBound` calls `EngineMath::cosPoly10TailBound`, and `cosHalf` evaluates the exact same Horner polynomial in `float32` for Metal/OpenCL kernels
- **Proof:** `cosPoly10EvenAndRemainderUnder6e7` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves even symmetry, exact rational values at `0`, `1` and `2`, and Lagrange remainder bound $\le 5 \times 10^{-7} < 6 \times 10^{-7}$ across the entire first quadrant $[-\pi/2, \pi/2]$; float32 device rounding parity is verified across all 64 angles by tests
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### GrainGraph [SYNTH-MODULES-GRAINGRAPH]

Parameter decoding, source-region validation and persistent stereo graph execution for `Granular` nodes in `GraphClips`, checking source length compatibility per block and sample-by-sample equality on graph edits. Length-keyed block compatibility and stereo interleaving are our own design.

- **Papers:** none, our own design: graph-node adapter over `GrainClouds` with fast per-block length checks
- **Definition:** [grain_graph.ospml](../../../../src/synth/src/grain_graph.ospml): `prepare`, `compatible`, `sameSource`, `block` and `interleaved` bridge `Granular` graph nodes to `GrainClouds`
- **Proof:** `spreadClippedInDomain`, `asrPartitionValid` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): a spread stays inside its range around the centre, and a grain's fade in, hold and fade out fill its life without overlap, for every setting it reads; leaves out the check that a cloud fits its graph, which has tests only
- **Test:** [grain_cloud_journeys.ospml](../../../../src/synth/tests/grain_cloud_journeys.ospml)

### GraphClips [SYNTH-MODULES-GRAPHCLIPS]

Checked multichannel graph block executor supporting feedforward graphs, delay-backed feedback cycles (split into spans bounded by the shortest feedback delay), supplied source clips (`nextFed`) and pausing at external VST3 nodes (`BlockWaiting`/`replied`). The span-splitting scheduler and pause/resume protocol are our own design.

- **Papers:** none, our own design: checked multichannel graph executor with feedback span splitting and external pausing
- **Definition:** [graph_clips.ospml](../../../../src/synth/src/graph_clips.ospml): `start`, `next`, `nextPrepared`, `nextFed`, `replied`, `renderSnapshot`, `spanLimit`, `advanceLooped` and `single`
- **Proof:** `every` in [EmittedSmallerInt.lean](../../../../src/proofs/ir/EmittedSmallerInt.lean): the compiled choice behind `spanLimit` is the smaller of two lengths for every 64-bit input, so a span never outruns a feedback delay or the block; leaves out running the nodes in order and pausing for a plug-in, which have tests only
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### GraphLoops [SYNTH-MODULES-GRAPHLOOPS]

Detects delay nodes scheduled ahead of their own input (closing a feedback cycle), detects hosted external plug-ins, and slices rendered multichannel clips and note windows for feedback span execution. Schedule-order feedback detection and clip stretching are our own design.

- **Papers:** none, our own design: feedback-delay detection and multichannel clip windowing
- **Definition:** [graph_loops.ospml](../../../../src/synth/src/graph_loops.ospml): `stretch` computes interleaved sample offsets via `EngineLayout::interleavedSlot`, alongside `isLooped`, `hasLooped` and `hasExternal`
- **Proof:** `interleavedLayoutAndKernelStorage` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves stretched interleaved frame offsets stay strictly inside `[0, frames * channels)`
- **Test:** [sweep_journey.ospml](../../../../src/synth/tests/sweep_journey.ospml)

### GraphRebase [SYNTH-MODULES-GRAPHREBASE]

Live graph-edit state migration (`rebased`) preserving DSP memory of unchanged components whose layout and storage still match, starting new components silent, dropping removed state, and refusing invalid graphs or mid-stream grain-cloud additions. Storage-matched live state migration is our own design.

- **Papers:** none, our own design: transactional live state migration across edited graphs
- **Definition:** [graph_rebase.ospml](../../../../src/synth/src/graph_rebase.ospml): `fits` matches per-channel delay storage against `RenderInputs::storage` (`EngineLayout::limiterStorageLen`/`spectralStorageLen`), and `rebased` migrates `GraphState`
- **Proof:** `survivorsPlayOn` in [GraphRebase.lean](../../../../src/proofs/osprey/GraphRebase.lean): after an edit the clock, rate and plug-ins are as they were, every surviving module keeps its state, and no state is added twice; leaves out which modules survive, which has tests only
- **Test:** [rebase_journey.ospml](../../../../src/synth/tests/rebase_journey.ospml)

### GraphSweeps [SYNTH-MODULES-GRAPHSWEEPS]

Renders a block whose controls move across sub-steps by stepping only the moving nodes (and blending reverb mix-only moves without re-running the tank) while steady nodes render the whole block at once. Selective node stepping and reverb mix-only blending are our own design.

- **Papers:** none, our own design: selective sub-block stepping for parameter sweeps
- **Definition:** [graph_sweeps.ospml](../../../../src/synth/src/graph_sweeps.ospml): `moving`, `separable` and `block` partition only moving components while preserving feedback delay spans
- **Proof:** `linearExact` in [Interpolation.lean](../../../../src/proofs/synth/exact/Interpolation.lean): a moving reverb mix is the input at 0, the tank at 1 and never outside the two; leaves out stepping only the nodes that move, which is tested against rendering every step in full
- **Test:** [sweep_journey.ospml](../../../../src/synth/tests/sweep_journey.ospml)

### Graphs [SYNTH-MODULES-GRAPHS]

Immutable graph editor and checked Kahn topological scheduler (`prepare`) with leftist-heap declaration-order tie-breaking, explicit delay-closed feedback detection, typed port compatibility and modulation cycle refusal. The immutable graph validation and leftist-heap Kahn schedule are our own design.

- **Papers:** none, our own design: immutable graph edits and deterministic Kahn topological scheduling
- **Definition:** [graph.ospml](../../../../src/synth/src/graph.ospml): `add`, `connect`, `modulate`, `remove`, `disconnect`, `rewire`, `checked` and `prepare`
- **Proof:** `lookupsAnswerWhatWasAsked` in [Graphs.lean](../../../../src/proofs/osprey/Graphs.lean): a lookup answers the first module of that identity and the first parameter of that key, or refuses; on the compiled code, [EmittedChannelCount.lean](../../../../src/proofs/ir/EmittedChannelCount.lean): 1 to 64 channels and nothing else. Leaves out cable editing and the schedule, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### HostModulation [SYNTH-MODULES-HOSTMODULATION]

Attaches normalized control cables transactionally to external VST3 nodes and emits sample-accurate 128-frame automation grids plus manual dial stamps across arbitrary block partitions. Transactional control attachment and 128-frame grid anchoring are our own design.

- **Papers:** none, our own design: 128-frame clock-anchored VST parameter automation and manual control stamps
- **Definition:** [host_modulation.ospml](../../../../src/synth/src/host_modulation.ospml): `aligned` computes the next 128-frame boundary via `EngineLayout::gridAlign128`, alongside `connect`, `window`, `points`, `stamps` and `edits`
- **Proof:** `latencyCompensationAlignsPaths` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves 128-frame grid alignment stays in `[0, 127]` and completes every positive remainder to exact `128`, keeping automation anchored across unequal block splits
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### HostPackets [SYNTH-MODULES-HOSTPACKETS]

Encodes bounded interleaved IEEE float32 audio, MIDI note events and float64 automation into the VST3 worker's 256-frame little-endian wire protocol, enforcing event ordering and a 1 MiB decoded transport cap. The 256-frame packet framing and 1 MiB transport cap are our own design.

- **Papers:** [IEEE 754](https://doi.org/10.1109/IEEESTD.2019.8766229): binary32 sample and binary64 parameter wire representations
- **Definition:** [host_packets.ospml](../../../../src/synth/src/host_packets.ospml): `fitsTransport` computes wire byte size via `EngineLayout::packetBytes`, `windowed` re-times events via `EngineLayout::windowOffset` and `chunk` caps packets via `EngineLayout::chunkCap256`
- **Proof:** `hostPacketTransportAndWindowOrder` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves exact 12/24/16/4-byte wire widths, exact inverse origin re-timing preserving event order, and `[1, 256]` chunk capping
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### HostResponses [SYNTH-MODULES-HOSTRESPONSES]

Decodes untrusted VST3 worker audio replies, verifying the `4F535631` handshake, exact channel/note layout, constant latency, exact 256-frame chunking, finite IEEE float32 samples and zero trailing bytes. The reply framing and validation protocol are our own design.

- **Papers:** [IEEE 754](https://doi.org/10.1109/IEEESTD.2019.8766229): binary32 audio sample decoding and finiteness validation
- **Definition:** [host_responses.ospml](../../../../src/synth/src/host_responses.ospml): `clip`, `handshake`, `blocks`, `count` and `sameNotes`
- **Proof:** `everyTaken`, `everyIdle` in [EmittedHostSameNotes.lean](../../../../src/proofs/ir/EmittedHostSameNotes.lean): on the compiled code, a plug-in's answer about notes is taken only when it matches; [EmittedHostChunkCount.lean](../../../../src/proofs/ir/EmittedHostChunkCount.lean): a chunk is what remains, at most 256. Leaves out decoding the packets, which has tests only
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### Hosted [SYNTH-MODULES-HOSTED]

Converts validated VST3 worker descriptors into routable `External` graph nodes and inserts exact sample delays on parallel audio paths (`compensated`) so every branch arrives at the same sample within the 1.92M-sample delay budget. Descriptor validation and parallel path alignment are our own design.

- **Papers:** none, our own design: external plug-in node descriptors and acyclic parallel path latency compensation
- **Definition:** [hosted.ospml](../../../../src/synth/src/hosted.ospml): `alignedWire` computes wait delays via `EngineLayout::alignWait`, alongside `component`, `latency`, `inputIs` and `compensated`
- **Proof:** `latencyCompensationAlignsPaths` and `every` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean) and [EmittedHostedLater.lean](../../../../src/proofs/ir/EmittedHostedLater.lean): proves every inserted wait is non-negative and `arrival + wait = max target arrival` so parallel paths meet at the exact same sample, and proves compiled `later` for every 64-bit input
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### Kinds [SYNTH-MODULES-KINDS]

Stable algorithm kind identifiers (`"synth.oscillator"`, `"external:..."`), version numbers (`2` for coupled resonators/modal banks, `1` otherwise), keyboard-pitch predicates and load compatibility checks. The kind string registry and versioning policy are our own design.

- **Papers:** none, our own design: stable processor kind identifiers and algorithm version compatibility
- **Definition:** [kinds.ospml](../../../../src/synth/src/kinds.ospml): `keyFrequency`, `noteSource`, `kind`, `version` and `compatible`
- **Proof:** `every` in [EmittedKindVersion.lean](../../../../src/proofs/ir/EmittedKindVersion.lean): on the compiled code, for every processor: version 2 for a resonator and a modal bank, whose sound changed, and 1 for every other; leaves out the kind names, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Lifecycles [SYNTH-MODULES-LIFECYCLES]

Explicit render instance lifecycle (`Ready` → `Running` → `Releasing(remaining)` → `Ready` / `Disposed`) enforcing prepared sample rate and block bounds, resetting to silent position 0, and rendering at most the graph's summed latency + tail before returning to `Ready`. The lifecycle state machine is our own design.

- **Papers:** none, our own design: explicit prepare/activate/render/release-tail/reset/dispose instance lifecycle
- **Definition:** [lifecycles.ospml](../../../../src/synth/src/lifecycles.ospml): `sounding` sums latency and tail via `EngineMath::soundingTotal`, `afterRelease` steps remaining tail via `EngineLayout::releaseNext`, alongside `prepared`, `next`, `tail` and `block`
- **Proof:** `snapshotCoalescingAndLifecycleTail` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean) and `timingsLatencyAndTailExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves release-tail countdown stays non-negative, never exceeds remaining tail and terminates at `0` (`Ready`), while total release duration sums declared tail and latency
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### MidiClips [SYNTH-MODULES-MIDICLIPS]

Deterministic sample-positioned MIDI note and formula-melody event windows (`timeline`, `window`), clamping step gates to step length so consecutive notes never overlap or reorder across block cuts. Formula-melody step gating and half-open windowing are our own design.

- **Papers:** [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): MIDI pitch (`0–127`), velocity (`0–1`) and note-on/note-off pairing
- **Definition:** [midi_clips.ospml](../../../../src/synth/src/midi_clips.ospml): `struck` computes note-off via `EngineLayout::noteOffOffset`, `stepEvents` computes onsets via `EngineLayout::stepOnset`, and `sequenced` clamps gates via `EngineLayout::clampedGate`
- **Proof:** `midiEventsStayOrdered` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves every positive gate puts note-off strictly after note-on and clamped step gates always end at or before the next step's note-on
- **Test:** [formula_journey.ospml](../../../../src/synth/tests/formula_journey.ospml)

### ModuleSwitches [SYNTH-MODULES-MODULESWITCHES]

Defines module bypass behavior when a component's `enabled` switch is off: audio effects pass their dry input through, generators and looped delays emit silence, panners pass unity gain `1.0`, and bypassed VST plug-ins skip worker calls. Per-module bypass semantics are our own design.

- **Papers:** none, our own design: uniform per-module enable/bypass semantics for effects, sources, panners and plug-ins
- **Definition:** [module_switches.ospml](../../../../src/synth/src/module_switches.ospml): `panAt`, `switchedOff`, `offSamples` and `plugInOff`
- **Proof:** `offMeansSilentOrUntouched`, `anEffectThatIsOffIsBypassed` in [ModuleSwitches.lean](../../../../src/proofs/osprey/ModuleSwitches.lean): a module that is off is silent if it only makes or passes on sound or sits in a loop, and hands its input on untouched otherwise; leaves out plug-ins, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Observations [SYNTH-MODULES-OBSERVATIONS]

UI-free reactive reads of applied `Observation` snapshots via Osprey's `Signal<Observation>` effect, supporting single-parameter lookups, component meter reads and node/key-filtered coherent projections. The Signal observation API and filtered views are our own design.

- **Papers:** none, our own design: reactive Signal snapshot reads and coherent node/key projections
- **Definition:** [observations.ospml](../../../../src/synth/src/observations.ospml): `snapshot`, `parameter`, `component`, `selected` and `subscribed`
- **Proof:** `aSelectionIsExactlyWhatWasAsked` in [Observations.lean](../../../../src/proofs/osprey/Observations.lean): a selection holds every value that was asked for and no other, at the same revision and frame
- **Test:** [graph_journeys.ospml](../../../../src/synth/tests/graph_journeys.ospml)

### OperatorKernels [SYNTH-MODULES-OPERATORKERNELS]

Decodes and prepares constant per-block `PhaseOperator` controls (shape selector `0–3`, pulse controls, FM depth/spread, feedback, oversampling) once per block, falling back to `LiveOperator` when parameters are incomplete or modulated. Block-level operator preparation is our own design.

- **Papers:** none, our own design: per-block constant control decoding for `PhaseOperator`
- **Definition:** [operator_kernels.ospml](../../../../src/synth/src/operator_kernels.ospml): `configure` and `prepare` validate all 14 phase-operator parameters and dispatch into `PhaseOperators::configure`
- **Proof:** `everyControlIsReadByName`, `theShapeControlPicksTheShape` in [OperatorKernels.lean](../../../../src/proofs/osprey/OperatorKernels.lean): each of the fourteen settings is used for what its name says, and the shape control takes 0 to 3 and nothing else; leaves out falling back to `LiveOperator`, which has tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### OscInputs [SYNTH-MODULES-OSCINPUTS]

Pure, network-free OSC-in module engine validating address prefixes, tracking held-note ownership across frame-ordered note and silence events, releasing all held notes on stop/removal, and rendering 8 linearly smoothed (20 ms) normalized control outlets. Prefix validation, held-note tracking and 8-outlet smoothing are our own design.

- **Papers:** none, our own design: pure OSC-in note ownership and 8-channel 20 ms smoothed control outlets
- **Definition:** [osc_inputs.ospml](../../../../src/synth/src/osc_inputs.ospml): `validPrefix`, `initial`, `block` and `releaseAll`
- **Proof:** `every` in [EmittedOscPatternByte.lean](../../../../src/proofs/ir/EmittedOscPatternByte.lean): on the compiled code, for every byte: a space or one of `#*,?[]{}` is refused in an address, and nothing else; leaves out smoothing and note release, which have tests only
- **Test:** [osc_input_journeys.ospml](../../../../src/synth/tests/osc_input_journeys.ospml)

### Outcomes [SYNTH-MODULES-OUTCOMES]

Shared total `Result<T, Fault>` combinator library (`carried`, `mapped`, `provided`, `requiring`, `every`, `folded`, `integer`, `chosen`, `counted`) ensuring errors propagate verbatim and fractional control selectors are never silently truncated. The typed fault-propagation combinator set is our own design.

- **Papers:** none, our own design: total `Result<T, Fault>` chaining and exact whole-number selector decoding
- **Definition:** [outcomes.ospml](../../../../src/synth/src/outcomes.ospml): error constructors, monadic `carried`/`mapped`/`every`/`folded` combinators and exact `integer`/`chosen`/`counted` checks
- **Proof:** `chainingIsLawful`, `nothingPassesUnchecked`, `foldingStopsAtTheFirstRefusal`, `everyKeepsEachAnswer`, `aSelectorPicksItsOption` in [Outcomes.lean](../../../../src/proofs/osprey/Outcomes.lean): chaining obeys the monad laws, the first refusal is the answer, and a selector is taken only when it is a whole number with an option
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Parameters [SYNTH-MODULES-PARAMETERS]

Initializes default parameter snapshots and validates `ParameterChange` writes against declared inclusive bounds, matching sample position and exact revision before publishing an immutable incremented snapshot. Revision-guarded parameter publication is our own design.

- **Papers:** none, our own design: immutable revision-guarded parameter snapshot updates
- **Definition:** [parameters.ospml](../../../../src/synth/src/parameters.ospml): `applied` raises the snapshot's revision, alongside `initial`, `validValue`, `valueIn`, `names` and `apply`
- **Proof:** `onlyACurrentEditInRangePasses`, `anEditChangesOneValue`, `aNewPatchStartsAtItsSettings` in [Parameters.lean](../../../../src/proofs/osprey/Parameters.lean): an edit made for another revision, or outside the range, is refused, and one that passes changes that value alone
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Patches [SYNTH-MODULES-PATCHES]

Reproducible reference patches built exclusively from public `Components` and `Graphs::checked` routes (plucked string, struck metal, morphing wavetable, stiff additive, spectral freeze/morph/motion, grain clouds, feedback shifter, phase network and macros). All reference patch topologies and macro presets are our own design.

- **Papers:** none, our own design: validated reference synth patches and macro mappings
- **Definition:** [patches.ospml](../../../../src/synth/src/patches.ospml): `built`, `adjusted`, `summary` and 15 validated reference patch builders
- **Proof:** `presetsMoveOnlyWhatTheyName` in [Patches.lean](../../../../src/proofs/osprey/Patches.lean): a preset changes the settings it names and nothing else of a module; leaves out the reference patches themselves, which have tests only
- **Test:** [clip_journeys.ospml](../../../../src/synth/tests/clip_journeys.ospml)

### PcmWords [SYNTH-MODULES-PCMWORDS]

Little-endian hexadecimal word encoding (`byte`, `le16`, `le32`, `float32`, `float64`, 256-entry `byteTable`) and checked uppercase decoding (`read32`, `sample`, `signed`, `unsigned`) shared by WAV export and VST3 worker packets. The uppercase hex framing and lookup table are our own design.

- **Papers:** [IEEE 754](https://doi.org/10.1109/IEEESTD.2019.8766229): binary32 and binary64 IEEE bit representations and 32-bit two's-complement conversion
- **Definition:** [pcm_words.ospml](../../../../src/synth/src/pcm_words.ospml): `signed` calls `EngineLayout::signed32`, alongside `unsigned`, `le16`, `le32`, `float32`, `float64`, `read32` and `sample`
- **Proof:** `signed32IsTwosComplement` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): the signed reading of every 32-bit word is its two's complement; leaves out the hexadecimal digits, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### PhysicalKernels [SYNTH-MODULES-PHYSICALKERNELS]

Decodes and prepares constant per-block `Exciter`, `Modal` and `Waveguide` controls once per block, returning typed fixed-config variants or `LivePhysical` when parameters are incomplete or modulated. Block-level physical control decoding is our own design.

- **Papers:** none, our own design: per-block constant control decoding for `Exciter`, `Modal` and `Waveguide`
- **Definition:** [physical_kernels.ospml](../../../../src/synth/src/physical_kernels.ospml): `configureExciter`, `prepareExciter`, `configureModal`, `prepareModal`, `configureGuide` and `prepare`
- **Proof:** `aBodyIsReadByName`, `aStringIsReadByName` in [PhysicalKernels.lean](../../../../src/proofs/osprey/PhysicalKernels.lean): each setting of a struck body and of a string is used for what its name says, and the body control takes 0 to 3 and nothing else; leaves out the exciter and falling back to `LivePhysical`, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Ranges [SYNTH-MODULES-RANGES]

Shared inclusive-range checks, audio-rate bounds (`8–384 kHz`), sample finiteness guards (`±1e6`), Lehmer seed checks, MIDI note bounds (`0–127`), ceiling division and typed configuration/layout guards. All domain thresholds and guard helpers are our own design.

- **Papers:** none, our own design: shared inclusive domain bounds and typed configuration/layout guards
- **Definition:** [ranges.ospml](../../../../src/synth/src/ranges.ospml): `within`, `lengthWithin`, `finite`, `withinOrZero`, `bounded`, `audioRate`, `guard`, `checked`, `guardLayout`, `smallerInt`, `validSeed`, `ceilDiv`, `shareOf`, `zeroToOne`, `midiNote`, `normalised` and `nearest`
- **Proof:** `every` in [EmittedRangesWithin.lean](../../../../src/proofs/ir/EmittedRangesWithin.lean): on the compiled code, for every 64-bit input: `low` to `high`, both included, and nothing else; likewise [EmittedValidSeed.lean](../../../../src/proofs/ir/EmittedValidSeed.lean) and [EmittedSmallerInt.lean](../../../../src/proofs/ir/EmittedSmallerInt.lean). Leaves out the checks on lists, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### RenderInputs [SYNTH-MODULES-RENDERINPUTS]

Checked component/parameter lookups, allocation-free sample finiteness scans (`checkedSample`, `checkedSamples`), per-processor persistent storage sizing (`storage`) and initial `KernelState` allocation (`initialState`, `initial`). The storage table and finiteness bounds are our own design.

- **Papers:** none, our own design: checked render lookups, sample publication guards and kernel storage allocation
- **Definition:** [render_inputs.ospml](../../../../src/synth/src/render_inputs.ospml): `storage` aggregates `EffectKernels::limiterStorage` (`EngineLayout::limiterStorageLen`) and `SpectralKernels::storage` (`EngineLayout::spectralStorageLen`), alongside `component`, `parameter`, `checkedSamples` and `initialState`
- **Proof:** `noBadSampleLeaves`, `aScheduledModuleIsThere` in [RenderInputs.lean](../../../../src/proofs/osprey/RenderInputs.lean): one sample that is not finite refuses its whole block, a good block is passed on unchanged, and a scheduled module is found or refused; leaves out the storage sizes, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### RenderKernels [SYNTH-MODULES-RENDERKERNELS]

Resolves each scheduled node's fixed per-block controls (filter coefficients, phase operator, physical model, spectral stream, additive bank), modulation flag, switchable flag and state slot once per block before invoking `BlockRenderer`. Per-block schedule resolution is our own design.

- **Papers:** none, our own design: per-block component schedule preparation and state-slot lookup
- **Definition:** [render_kernels.ospml](../../../../src/synth/src/render_kernels.ospml): `schedule` builds the prepared per-block component record for `BlockRenderer::channel`
- **Proof:** `circuitSolved`, `prewarped` in [VoiceMath.lean](../../../../src/proofs/synth/exact/VoiceMath.lean): the filter coefficients it works out once for a block solve the filter's circuit for every cutoff and resonance; leaves out finding each node's state and choosing between fixed and live controls, which have tests only
- **Test:** [block_kernel_journeys.ospml](../../../../src/synth/tests/block_kernel_journeys.ospml)

### Renderer [SYNTH-MODULES-RENDERER]

Mono reference graph renderer executing prepared graphs across arbitrary block partitions and sample-accurate automation event splits, accumulating per-node peak and RMS meters and publishing `Observation` snapshots. Event-boundary block splitting and meter accumulation are our own design.

- **Papers:** none, our own design: block-partitioned mono graph rendering, automation splitting and peak/RMS metering
- **Definition:** [renderer.ospml](../../../../src/synth/src/renderer.ospml): `observed` calls `EngineMath::rmsFromEnergy`, `meterOf` and `joinedMeter` call `EngineMath::mergedPeak`/`mergedEnergy`/`sampleEnergy`, alongside `start`, `block`, `taps`, `sooner` and `automated`
- **Proof:** `metersIgnoreBlockCuts` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean), and `every` in [EmittedSooner.lean](../../../../src/proofs/ir/EmittedSooner.lean): a meter reads the same however a render is cut into blocks, and the compiled `sooner` picks the next automation frame for every 64-bit input; leaves out floating-point rounding, and the sound across a cut, which is tested bit for bit
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml)

### Repatch [SYNTH-MODULES-REPATCH]

Transactional reference-engine graph replacement at block boundaries, preserving DSP state and parameter values for unchanged compatible components, resetting replaced processors, incrementing revision by `1` and rejecting any incompatible edit atomically. Block-boundary state migration is our own design.

- **Papers:** none, our own design: atomic block-boundary graph replacement with compatible state preservation
- **Definition:** [repatch.ospml](../../../../src/synth/src/repatch.ospml): `values` raises the snapshot's revision, and `apply` migrates states transactionally
- **Proof:** `onlyASurvivorKeepsItsState`, `onlySurvivorsKeepTheirValues` in [Repatch.lean](../../../../src/proofs/osprey/Repatch.lean): only a module that is the same in both patches keeps its state and its settings; every other one starts fresh
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### Resources [SYNTH-MODULES-RESOURCES]

Content-derived resource identities for samples, impulse responses and wavetables using 64-bit FNV-1a over whole metadata and IEEE float64 sample words so any single-bit change invalidates a saved reference. The FNV-1a word order and identity schema are our own design.

- **Papers:** [RFC 9923](https://datatracker.ietf.org/doc/html/rfc9923), §2: the FNV-1a hash, here over whole 64-bit words
- **Definition:** [resources.ospml](../../../../src/synth/src/resources.ospml): `atLeastOne` guards frame division via `EngineLayout::atLeastOne`, alongside `sample`, `table` and `matches`
- **Proof:** `countFloorIsPositive` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): the channel count it divides by is at least 1 and otherwise as given; leaves out the hash, which has tests only
- **Test:** [wave_journeys.ospml](../../../../src/synth/tests/wave_journeys.ospml)

### SampleResources [SYNTH-MODULES-SAMPLERESOURCES]

Immutable interleaved mono/stereo sample banks with metadata validation, stereo-to-mono frame averaging, WAV decoding integration and root-pitch transposition rate calculation capped at `16×`. Metadata limits and the `16×` rate cap are our own design.

- **Papers:** [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): interleaved mono/stereo PCM frames; [RP-036](https://midi.org/default-pan-formula): balanced stereo-to-mono downmix convention
- **Definition:** [sample_resources.ospml](../../../../src/synth/src/sample_resources.ospml): `monoAt` calls `EngineMath::monoDownmix` and `playbackRate` calls `EngineMath::playbackStep`, alongside `metadata`, `frames`, `prepare`, `mono`, `fromWave` and `decodeWave`
- **Proof:** `waveMathExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves stereo downmix preserves `[-1, 1]` headroom and playback rate equals `1` at matched rate/pitch and scales linearly with rate and frequency
- **Test:** [wave_journeys.ospml](../../../../src/synth/tests/wave_journeys.ospml)

### Seek [SYNTH-MODULES-SEEK]

Zero-allocation linear search (`first`) and match counting (`count`) over lists, avoiding intermediate filtered-list allocations on the audio rendering hot path. Allocation-free index scanning is our own design.

- **Papers:** none, our own design: zero-allocation linear list search and predicate counting
- **Definition:** [graph.ospml](../../../../src/synth/src/graph.ospml): `Seek::first` and `Seek::count`
- **Proof:** `searchFindsTheFirstMatch`, `countIsEveryMatch` in [Seek.lean](../../../../src/proofs/osprey/Seek.lean): the search ends at the first match, and the count is the number of matches
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Sequences [SYNTH-MODULES-SEQUENCES]

Total, non-failing list utilities (`take`, `drop`, `indices`, `mapIndexed`, `combined`, `halved`, `shifted`, `zeros`, `filled`, `chunks`, `joined`, `laid`, `flattened`, `copies`, `windowCount`, `replaced`) keeping flat contiguous memory (`laid`) for fast audio kernel scans. Contiguous piece laying and list helpers are our own design.

- **Papers:** none, our own design: total list helpers, contiguous `laid` packing and hop-spaced window counting
- **Definition:** [sequences.ospml](../../../../src/synth/src/sequences.ospml): every list helper
- **Proof:** `copyingKeepsEveryItem`, `replacingChangesOneItem`, `fillingPadsWithSilence`, `halvingJoinsBothPasses` in [Sequences.lean](../../../../src/proofs/osprey/Sequences.lean): taking, joining and flattening lose, repeat and reorder nothing, replacing an item changes that one alone, a filled block has its exact length with silence past the last sample, and halving runs both passes over every pair in order, which the FFT proofs rest on; leaves out `combined`, `chunks`, `laid` and `windowCount`, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### SnapshotSlots [SYNTH-MODULES-SNAPSHOTSLOTS]

Constant-storage, lock-free single-slot observation buffer retaining only the newest coherent `Observation` and reporting the exact number of publications skipped (`coalesced`) by a slower UI subscriber. Single-slot coalescing accounting is our own design.

- **Papers:** none, our own design: constant-space coalescing snapshot slot for renderer-to-UI observation
- **Definition:** [snapshot_slots.ospml](../../../../src/synth/src/snapshot_slots.ospml): `publish` increments via `EngineLayout::nextRevision` and `skipped` computes missed updates via `EngineLayout::coalescedSkipped`
- **Proof:** `snapshotCoalescingAndLifecycleTail` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves `coalescedSkipped` is `0` when caught up or 1 ahead, non-negative, and satisfies `coalesced + 1 = published - delivered` whenever ahead
- **Test:** [observation_journey.ospml](../../../../src/synth/tests/observation_journey.ospml)

### SpectralKernels [SYNTH-MODULES-SPECTRALKERNELS]

Block-level parameter decoding, persistent storage sizing (`5 * size + 4` floats) and conservative per-sample FFT butterfly cost accounting (`budget = 1024`) for `Spectral` STFT graph nodes. Storage sizing and the 1,024-butterfly graph budget are our own design.

- **Papers:** none, our own design: STFT node storage sizing, parameter decoding and per-sample butterfly budget
- **Definition:** [spectral_kernels.ospml](../../../../src/synth/src/spectral_kernels.ospml): `storage` calls `EngineLayout::spectralStorageLen` and `cost` calls `EngineLayout::spectralCostRate`, alongside `configure`, `prepare` and `affordable`
- **Proof:** `interleavedLayoutAndKernelStorage` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves spectral storage stays at least `9` floats and per-sample cost at `hop = size / 4` simplifies to exact `12 * stages`
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### TableKernels [SYNTH-MODULES-TABLEKERNELS]

Decodes and prepares constant per-block `Additive` partial-bank settings (frequency, count, tilt, parity, decay, damping, amplitude, stiffness, stretch, retrigger interval) once per block, precomputing stiff partial coefficients when fixed. Block-level additive control preparation is our own design.

- **Papers:** none, our own design: per-block constant control decoding and coefficient preparation for `Additive`
- **Definition:** [table_kernels.ospml](../../../../src/synth/src/table_kernels.ospml): `configure` and `prepare` validate all 10 additive controls and precompute `PartialBanks::stiffCoefficients`
- **Proof:** `stiffRatioIsEquationOne` in [TableMath.lean](../../../../src/proofs/synth/exact/TableMath.lean): the partials it works out once for a block are those of a stiff string, equation (1) of Fletcher, Blackham and Stratton; leaves out reading the controls and falling back to `DynamicPartials`, which have tests only
- **Test:** [engine_module_journeys.ospml](../../../../src/synth/tests/engine_module_journeys.ospml)

### Timelines [SYNTH-MODULES-TIMELINES]

Accumulates a tapped graph node's output samples block by block (`extended`) while advancing its `Rendered` audio state. Block-by-block tapped lane concatenation is our own design.

- **Papers:** none, our own design: block-by-block tapped sample timeline accumulator
- **Definition:** [renderer.ospml](../../../../src/synth/src/renderer.ospml): `Timelines::extended` appends each tapped block's samples while carrying the updated `Rendered` state
- **Proof:** `blocksFollowOneAnother` in [Timelines.lean](../../../../src/proofs/osprey/Timelines.lean): block after block, the first lane of each follows the last in order, and one block without a lane refuses them all
- **Test:** [capture_journey.ospml](../../../../src/synth/tests/capture_journey.ospml)

### Timings [SYNTH-MODULES-TIMINGS]

Declares fixed input-to-output latency and post-input decay tail in samples at the 48 kHz graph rate for every component so hosts can align parallel routes and budget release tails. Sums waveshaper 2× oversampling FIR delay (`15` samples) and ADAA delay (`0.5` samples) independently so oversampling without ADAA still reports its real 15-sample delay. The component timing schedule is our own design.

- **Papers:** none, our own design: per-component algorithmic latency and $-60\text{ dB}$ decay-tail declarations at 48 kHz
- **Definition:** [timings.ospml](../../../../src/synth/src/timings.ospml): `shaperLatency` calls `EngineMath::shaperLatency` and `scaled` calls `EngineMath::scaledTail`, alongside `latency` and `tail`
- **Proof:** `timingsLatencyAndTailExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves oversampling and ADAA delays sum independently (`0`, `0.5`, `15`, `15.5`), scaled tails are non-negative and linear, and total release duration equals `tail + latency`; real impulse delay matching declared latency is verified by tests
- **Test:** [timing_journey.ospml](../../../../src/synth/tests/timing_journey.ospml)

### WaveFiles [SYNTH-MODULES-WAVEFILES]

Pure RIFF/WAVE hex encoder for 8-bit mono previews (`mono8`) and IEEE float32 mono/stereo/multichannel audio (`interleaved`, `stereoFloat`, `monoFloat`) with WAVEFORMATEX `cbSize = 0` and `fact` chunk headers. The uppercase hex streaming byte-table encoder is our own design.

- **Papers:** [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): RIFF/WAVE chunk sizes, 8-bit word padding and WAVEFORMATEX + `fact` float32 headers; [IEEE 754](https://doi.org/10.1109/IEEESTD.2019.8766229): binary32 sample encoding
- **Definition:** [wave_files.ospml](../../../../src/synth/src/wave_files.ospml): `mono8` computes RIFF payload via `EngineLayout::riffSize8`, and `floatHeader` computes RIFF payload and byte rate via `EngineLayout::riffSizeFloat32` and `EngineLayout::wavByteRate`
- **Proof:** `waveFileHeaderSizesExact` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves 8-bit RIFF payload equals total size minus 8 (`count + pad + 36`), float32 RIFF payload equals `50 + 4 * count` (`58 + 4 * count - 8`), and byte rate equals `rate * channels * sampleBytes`
- **Test:** [hosted.ospml](../../../../src/synth/tests/hosted.ospml)

### WaveImport [SYNTH-MODULES-WAVEIMPORT]

Bounded RIFF/WAVE PCM and IEEE float32 importer (`decode`, `header`) supporting 8/16/24/32-bit PCM and float32 mono/stereo clips from 8 to 192 kHz, refusing truncated headers, bad magic tags, mismatched byte rates, misaligned frame counts, extended formats and out-of-range samples. The 8 MiB file cap and 1,024-chunk limit are our own design.

- **Papers:** [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): RIFF/WAVE header, chunk word-alignment, `fmt ` block-align/byte-rate checks and `data` chunk decoding
- **Definition:** [wave_samples.ospml](../../../../src/synth/src/wave_samples.ospml): `header` checks `EngineLayout::waveRiffPayload`, `nextChunk` advances via `EngineLayout::waveChunkEnd` and `checkedFormat` checks `EngineLayout::wavByteRate`
- **Proof:** `waveFileHeaderSizesExact` in [EngineLayout.lean](../../../../src/proofs/synth/exact/EngineLayout.lean): proves valid RIFF payload equals `total - 8`, byte rate equals `rate * channels * sampleBytes`, and word-padded chunk offsets advance monotonically; malformed file refusals are verified exhaustively by tests
- **Test:** [wave_journeys.ospml](../../../../src/synth/tests/wave_journeys.ospml)

### WaveMath [SYNTH-MODULES-WAVEMATH]

Normalised integer PCM decoding, stereo-to-mono downmix, two-input linear mixer, equal-power multi-lane panning, root-pitch resampling step, duration in seconds and 48 kHz tail rescaling. Equal-power adjacent-lane interpolation and 48 kHz tail rescaling are our own design.

- **Papers:** [WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html): 8-bit offset-binary and signed two's-complement PCM normalization; [RP-036](https://midi.org/default-pan-formula): cosine equal-power stereo panning
- **Definition:** [wave_math.ospml](../../../../src/synth/src/wave_math.ospml): `pcm` (8-bit) calls `EngineMath::pcmNorm8`, `tailFrames` calls `EngineMath::tailAtRate`, alongside `mono`, `mixed`, `panGain`, `playbackRate` and `seconds`
- **Proof:** `waveMathExact` in [EngineMath.lean](../../../../src/proofs/synth/exact/EngineMath.lean): proves 8-bit PCM decode/encode bijection in `[-1, 1]`, downmix headroom preservation, linear mixing, unity matched playback rate and exact 48 kHz tail rescaling; `mono`, `mixed`, `playbackRate`, `panGain` and `seconds` are additionally proven on the reflected Osprey in `ProductionAudio.lean.in` and `ProductionControl.lean.in`
- **Test:** [wave_journeys.ospml](../../../../src/synth/tests/wave_journeys.ospml)
