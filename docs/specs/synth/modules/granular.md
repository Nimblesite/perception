# Granular

Sound made of many short grains of a recording. The family is specified in [SYNTH-ADVANCED-GRAINS](../advanced.md).

↑ [All synth modules](README.md)

### GranularMath [SYNTH-MODULES-GRANULARMATH]

Generated exact-arithmetic formulas for the granular family: Park–Miller bounded uniform draws, clipped parameter spreads, ASR sustain budget, censored inter-onset gaps, and four-grain quarter-staggered Hann overlap-add weights. The ASR sustain budget and the limits of the gaps are our own design.

- **Papers:** [Park 1988](https://doi.org/10.1145/63039.63042): Park–Miller uniform generator domain $[1, 2^{31}-2]$; [Truax 1988](https://doi.org/10.2307/3679938): real-time granular density, spreads and stochastic timing; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (27a): raised-cosine Hann window with 75% overlap-add constant sum
- **Definition:** [granular_math.lean](../../../../src/synth/src/granular_math.lean), which generates the Osprey: `uniformDraw`, `clippedLow`, `clippedHigh`, `asrSustain`, `capGap`, `grainWindowGain` and `grainComplementGain`
- **Proof:** `uniformDrawBounded`, `spreadClippedInDomain`, `asrPartitionValid`, `gapsStayInRange`, `fourOverlappedWindowsSumToOne` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): draws, spreads and gaps stay in their ranges, the three stages of a grain fill it exactly, and the windows of four overlapping grains sum to 1; leaves out binary64 rounding
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainMath [SYNTH-MODULES-GRAINMATH]

Core sample-grain arithmetic: periodic cursor wrapping, MIDI RP-036 equal-power stereo pan, linear ASR windowing, Park–Miller PRNG state advance, jittered and censored exponential inter-onset intervals, uniform draws and spread clamps. The linear ASR window and censored exponential gap bounds are our own design.

- **Papers:** [Roads 1978](https://doi.org/10.2307/3680222): granular synthesis addressing and weighting; [RP-036](https://midi.org/default-pan-formula): equal-power stereo pan law $\cos((\text{pan}+1)\pi/4)$, $\sin((\text{pan}+1)\pi/4)$; [Park 1988](https://doi.org/10.1145/63039.63042): minimal standard generator with multiplier 48271 modulo $2^{31}-1$; [Truax 1988](https://doi.org/10.2307/3679938): stochastic granular inter-onset intervals
- **Definition:** [grain_math.ospml](../../../../src/synth/src/grain_math.ospml): `exponentialInterval` calls `GranularMath::capGap`, alongside `leftGain`, `rightGain`, `asr`, `uniform` and `nextSeed`
- **Proof:** `uniformDrawBounded`, `gapsStayInRange` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): proves uniform draw bounds and `[1, maximum]` censored interval bounds; equal-power pan, density, ASR interior and boundary samples are additionally proven on the reflected Osprey in `ProductionAudio.lean.in` and `ProductionSpectral.lean.in`
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainWindows [SYNTH-MODULES-GRAINWINDOWS]

Bounded Hann and linear ASR grain envelopes shared by direct grain playback and graph components. The Hann window follows Harris (1978, eq. 27a); the linear ASR envelope and its sustain budget are our own design.

- **Papers:** [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (27a): raised-cosine Hann window $\frac{1}{2}(1 - \cos(2\pi n/(N-1)))$
- **Definition:** [grain_windows.ospml](../../../../src/synth/src/grain_windows.ospml): `valid` checks `GranularMath::asrSustain`, `hann` computes the Hann window and `value` dispatches Hann or ASR
- **Proof:** `asrPartitionValid` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): proves positive attack and release with non-negative sustain partition the grain lifetime with zero overlap; Hann and ASR endpoint/interior behaviour are also verified in `ProductionFft.lean.in` and `ProductionSpectral.lean.in`
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainDistributions [SYNTH-MODULES-GRAINDISTRIBUTIONS]

Bounded uniform per-grain parameter variation using five separately retained Park–Miller random streams (position, rate, duration, amplitude, pan). The prime-offset multi-stream seeding scheme is our own design.

- **Papers:** [Park 1988](https://doi.org/10.1145/63039.63042): Park–Miller PRNG state update; [Truax 1988](https://doi.org/10.2307/3679938): stochastic variation of grain parameters within bounded ranges
- **Definition:** [grain_distributions.ospml](../../../../src/synth/src/grain_distributions.ospml): `spread` calls `GranularMath::uniformDraw`, `seeded` initialises the five streams and `events` samples ordered batches
- **Proof:** `uniformDrawBounded` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): proves every uniform draw from a valid seed stays inside `[low, high]` and hits both endpoints and midpoint; stream advancement and discrete duration rounding are verified by tests
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainSpreads [SYNTH-MODULES-GRAINSPREADS]

Symmetric parameter variation widths around a grain control center, clipped cleanly at the valid control domain boundaries. Symmetric boundary-clipped range spreads are our own design.

- **Papers:** [Truax 1988](https://doi.org/10.2307/3679938): bounded parameter ranges for real-time granular synthesis
- **Definition:** [grain_spreads.ospml](../../../../src/synth/src/grain_spreads.ospml): `bound` calls `GranularMath::clippedLow` and `GranularMath::clippedHigh`, and `around` constructs a validated `GrainDistribution`
- **Proof:** `spreadClippedInDomain` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): proves both clipped endpoints stay within `[low, high]` around `center`, hold `center` at width 0 and span at most `2 * width`
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainScheduler [SYNTH-MODULES-GRAINSCHEDULER]

Deterministic periodic, jittered and bounded-exponential grain onset scheduler producing strictly increasing sample positions across arbitrary block sizes. Exact sample-clock block scheduling with deterministic Park–Miller seeding is our own design.

- **Papers:** [Roads 1978](https://doi.org/10.2307/3680222): automated grain onset scheduling; [Truax 1988](https://doi.org/10.2307/3679938): real-time granular stream density and timing
- **Definition:** [grain_scheduler.ospml](../../../../src/synth/src/grain_scheduler.ospml): `onset` writes down one onset and moves the clock, and `block` emits all onsets within `[position, position + frames)`
- **Proof:** `onsetsMoveForward` in [Grains.lean](../../../../src/proofs/osprey/Grains.lean): the next onset comes exactly the drawn interval after the last, at least one sample on, and an interval below 1 or past the end of the clock is an error; block boundaries and seeds have tests only
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### PitchMarks [SYNTH-MODULES-PITCHMARKS]

Causal pitch-mark detector emitting one onset at each rising zero crossing of a bipolar reference signal with no lookahead. Pitch-synchronous epoch marking follows Moulines and Charpentier (1990); causal rising zero-crossing detection without lookahead is our own design.

- **Papers:** [Moulines 1990](https://doi.org/10.1016/0167-6393(90)90021-Z): pitch-synchronous waveform epoch marks for overlap-add synthesis
- **Definition:** [grain_scheduler.ospml](../../../../src/synth/src/grain_scheduler.ospml): `collect` marks a sample at or above zero after one below zero, and remembers the last sign for the next block
- **Proof:** `marksAreTheRisingCrossings` in [Grains.lean](../../../../src/proofs/osprey/Grains.lean): over a whole block the marks are exactly the samples at or above zero whose neighbour before, in this block or the one before it, was below zero, and the clock moves one sample per sample
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainTimings [SYNTH-MODULES-GRAINTIMINGS]

Inter-onset timing policies supporting bounded periodic jitter and discrete censored exponential gaps. Stochastic inter-onset density follows Truax (1988); the `[1, maximum]` rounded and censored inverse-CDF exponential interval is our own design.

- **Papers:** [Truax 1988](https://doi.org/10.2307/3679938): stochastic and periodic inter-onset timing in real-time granular synthesis
- **Definition:** [grain_timing.ospml](../../../../src/synth/src/grain_timing.ospml): `interval` draws a periodic gap with jitter, or an exponential one cut by `GranularMath::capGap`
- **Proof:** `gapsStayInRange` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): an exponential gap lies in `[1, maximum]` and is otherwise left as drawn; leaves out the periodic gaps, which have tests only
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### Grains [SYNTH-MODULES-GRAINS]

Fixed-capacity sampled grain pool with stereo equal-power placement, independent cursor/lifetime state, retired-source draining and reject-new overload policy. The fixed-capacity reject-new pool (1 to 256 voices), retired-source drain and voice-major block renderer are our own design.

- **Papers:** [Gabor 1947](https://doi.org/10.1038/159591a0): acoustical quanta (time–frequency grains); [Roads 1978](https://doi.org/10.2307/3680222): digital granular synthesis from sampled sound
- **Definition:** [grains.ospml](../../../../src/synth/src/grains.ospml): `canAdmit`, `trigger` and `admitAt` keep the pool within its capacity, and `scheduled` renders voice-major blocks
- **Proof:** `aFullPoolKeepsItsGrains` in [Grains.lean](../../../../src/proofs/osprey/Grains.lean): `trigger` never takes the pool past its capacity, a full pool refuses the new grain and keeps every grain it has, and one with room adds the grain last under the next identity; `admitAt`, retired sources and block splits have tests only
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainClouds [SYNTH-MODULES-GRAINCLOUDS]

Lockstep grain cloud composing a `Grains` playback pool, a `GrainScheduler` onset clock and `GrainDistributions` variation streams so all three clocks advance atomically or fail together. Lockstep composition of player, scheduler and variation state is our own design.

- **Card:** GrainCloud
- **Papers:** [Roads 1978](https://doi.org/10.2307/3680222): granular cloud synthesis; [Truax 1988](https://doi.org/10.2307/3679938): real-time granular stream clouds
- **Definition:** [grain_clouds.ospml](../../../../src/synth/src/grain_clouds.ospml): `schedule` refuses a player and a scheduler at different samples, and `rendered` hands both clocks on together
- **Proof:** `aCloudHasOneClock` in [Grains.lean](../../../../src/proofs/osprey/Grains.lean): onsets are scheduled only while both clocks stand at the same sample, and a block hands on both clocks or, on an error, neither; the sound has tests only
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GrainCapture [SYNTH-MODULES-GRAINCAPTURE]

Single-writer immutable ring-buffer capture with freeze/thaw snapshot semantics for live granular resampling outside the audio callback. The ring-buffer capture and freeze/thaw snapshot lifecycle are our own design.

- **Papers:** none, our own design: ring-buffer capture with freeze/thaw snapshot promotion into a `SampleResource`
- **Definition:** [grain_clouds.ospml](../../../../src/synth/src/grain_clouds.ospml): `retained` keeps the newest samples; `config` and `retainedFrames` also have proofs on the compiled code
- **Proof:** `aCaptureKeepsTheNewest` in [Grains.lean](../../../../src/proofs/osprey/Grains.lean): a capture is everything it held and then the block, less the oldest samples past its capacity, in order and with none missing; on the compiled code, `EmittedGrainCaptureConfig` and `EmittedGrainRetained`
- **Test:** [granular_module_journeys.ospml](../../../../src/synth/tests/granular_module_journeys.ospml)

### GranularDelays [SYNTH-MODULES-GRANULARDELAYS]

Real-time stereo granular pitch-cloud delay streaming four quarter-staggered Hann-windowed grains over a stereo ring buffer with ±12 semitone pitch shifting, reverse playback, deterministic spray scatter, stereo spread and freeze. Spray scatter, stereo pan alternation, freeze hold, saturated feedback and the `cloud` preset are our own design.

- **Papers:** [Truax 1988](https://doi.org/10.2307/3679938): real-time overlapping granular streams; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (27a): raised-cosine Hann window with 75% overlap-add constant unity sum
- **Definition:** [granular_delays.ospml](../../../../src/synth/src/granular_delays.ospml): `hannWin` evaluates `GranularMath::grainWindowGain` on the first half-cycle and `GranularMath::grainComplementGain` on the second half-cycle across four quarter-staggered grains
- **Proof:** `fourOverlappedWindowsSumToOne` in [GranularMath.lean](../../../../src/proofs/synth/exact/GranularMath.lean): proves each half-scaled Hann window stays in $[0, 0.5]$ and all four quarter-staggered overlapped windows sum identically to $1$ at every phase; FFT pitch-shift bloom, freeze sustain and block-split parity are verified by tests
- **Test:** [granular_delay_journeys.ospml](../../../../src/synth/tests/granular_delay_journeys.ospml)
