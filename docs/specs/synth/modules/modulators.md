# Modulators, MIDI and sequencing

What moves controls and plays notes.

↑ [All synth modules](README.md)

### ModulatorMath [SYNTH-MODULES-MODULATORMATH]

Generated mathematical core shared by envelopes, LFOs, smoothers, sequencers, arpeggiators, MIDI clocks, modulations, chord voice-leading, Euclidean rhythms, formulas and evolution-strategy fitting. Linear ADSR steps, velocity weighting, power curves, unit clipping, rational step/arp/clock positions, clamped modulations, floored remainder and per-step ES adaptation are our own design alongside the published LFO, one-pole, Bjorklund and MIDI 1.0 formulas.

- **Papers:** [Puckette, Continuous and discontinuous control changes](https://msp.ucsd.edu/techniques/latest/book-html/node61.html): piecewise envelope segments; [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html): periodic LFO waveform shapes; [Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html): one-pole exponential smoothing step; [Toussaint 2005](http://cgm.cs.mcgill.ca/~godfried/publications/banff.pdf): Bjorklund pairing step count; [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): 24-PPQN MIDI clock timing; [Beyer and Schwefel 2002](https://doi.org/10.1023/A:1015059928466), §4.2.1: evolution-strategy step adaptation
- **Definition:** [modulator_math.lean](../../../../src/synth/src/modulator_math.lean), which generates the Osprey: `attackLevel`, `decayLevel`, `releaseLevel`, `velocityWeight`, `curveBlend`, `curvePower`, `unitClip`, `lfoSine`, `lfoTriangle`, `lfoRampDown`, `lfoSquare`, `lfoDrift`, `onePoleStep`, `stepPosition`, `arpPosition`, `clockTickPosition`, `clampedMod`, `lesserCost`, `flooredMod`, `esStepAdapt` and `grooveStepSamples`
- **Proof:** `envelopeNeverJumps`, `velocityWeightUnit`, `multiEnvelopeCurveUnit`, `followerUnitBounded`, `lfoShapesUnit`, `smootherDecayRate`, `stepSequencerZeroDrift`, `arpZeroDrift`, `midiClock24PpqnZeroDrift`, `modulationClamped`, `minimumMotionAndMonotoneFit`, `flooredModInRange`, `evolutionStepAdapt`, `grooveStepSpacingZeroDrift` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): exact real-field properties for every input, judged REAL by Mutant Kit with 100% mutation score; leaves out binary64 rounding
- **Test:** [modulator_module_journeys.ospml](../../../../src/synth/tests/modulator_module_journeys.ospml)

### Envelopes [SYNTH-MODULES-ENVELOPES]

Linear ADSR envelope with legato retrigger from the current level and immediate release from any active stage without waiting for attack or decay to finish.

- **Papers:** [Puckette, Continuous and discontinuous control changes](https://msp.ucsd.edu/techniques/latest/book-html/node61.html): linear piecewise control envelopes
- **Definition:** [envelopes.ospml](../../../../src/synth/src/envelopes.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `attack`, `decay` and `release` advance the level via `ModulatorMath::attackLevel`, `ModulatorMath::decayLevel` and `ModulatorMath::releaseLevel`
- **Proof:** `envelopeNeverJumps` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): every attack, decay and release step stays inside `[0, 1]` and moves by at most one sample step, clamping at 1, sustain and 0 so the level never jumps; leaves out the stage transition state machine and binary64 rounding
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml)

### EnvelopeModules [SYNTH-MODULES-ENVELOPEMODULES]

Monophonic, last-note-priority ADSR patch-graph module gated by its note-event inlet, scaling its curved envelope level by velocity depth. Last-note ownership, velocity weighting and the `4^curve` exponent are our own design.

- **Papers:** [Puckette, Continuous and discontinuous control changes](https://msp.ucsd.edu/techniques/latest/book-html/node61.html): gated piecewise control envelope
- **Definition:** [envelope_modules.ospml](../../../../src/synth/src/envelope_modules.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `weight` evaluates `ModulatorMath::velocityWeight`, `event` enforces last-note priority, and `run` drives `Envelopes::next`
- **Proof:** `velocityWeightUnit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): velocity weighting stays inside `[1 - amount, 1] ⊆ [0, 1]`, equals 1 at zero depth and equals `velocity` at full depth; leaves out event-ownership dispatch and block rendering
- **Test:** [envelope_journeys.ospml](../../../../src/synth/tests/envelope_journeys.ospml)

### MultiEnvelopes [SYNTH-MODULES-MULTIENVELOPES]

1-to-32-segment envelope modulator with per-segment target, duration and `t^(4^c)` power curve, optional forward sustain loop, legato retrigger and click-free release. The `t^(4^c)` curve and forward loop semantics are our own design.

- **Papers:** [Puckette, Continuous and discontinuous control changes](https://msp.ucsd.edu/techniques/latest/book-html/node61.html): multi-segment control envelopes
- **Definition:** [multi_envelopes.ospml](../../../../src/synth/src/multi_envelopes.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `shaped` evaluates `ModulatorMath::curveBlend` over `ModulatorMath::curvePower`
- **Proof:** `multiEnvelopeCurveUnit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): for every positive exponent and `t ∈ (0, 1]`, `curvePower` stays in `[0, 1]` (equalling 1 at `t = 1` and `t` at exponent 1) and `curveBlend` keeps the segment inside `[low, high]`; leaves out segment looping and zero-duration hop settling
- **Test:** [modulator_journeys.ospml](../../../../src/synth/tests/modulator_journeys.ospml)

### EnvelopeFollowers [SYNTH-MODULES-ENVELOPEFOLLOWERS]

Peak/RMS envelope follower with independent attack and release smoothing, multichannel linking and sensitivity scaling into a `[0, 1]` control stream. Sensitivity clipping is our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eqs. (16)–(17): decoupled one-pole attack/release peak and RMS level detectors
- **Definition:** [envelope_followers.ospml](../../../../src/synth/src/envelope_followers.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `stepOne` combines `DynamicsMath::meanSquare`, `Glides::followed` and `ModulatorMath::unitClip`
- **Proof:** `followerUnitBounded` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): every emitted control sample stays within `[0, 1]`, passes in-range levels unchanged and clamps out-of-range values at 0 and 1; leaves out the RMS mean-square loop (attack/release envelope bounds are also proved in `Glides.lean`)
- **Test:** [modulator_journeys.ospml](../../../../src/synth/tests/modulator_journeys.ospml)

### LfoShapes [SYNTH-MODULES-LFOSHAPES]

Seven closed-form unipolar LFO shapes (sine, triangle, ramp up, ramp down, pulse-width square, sample-and-hold and smoothed random drift) with tempo-synced rational beat divisions, fade-in and unipolar/bipolar polarity. The 18-entry division table and fade-in are our own design.

- **Card:** Lfo
- **Papers:** [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html): periodic LFO waveform generators; [Park and Miller 1988](https://doi.org/10.1145/63039.63042): seeded minimal-standard PRNG for per-cycle random draws
- **Definition:** [lfo_shapes.ospml](../../../../src/synth/src/lfo_shapes.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `shaped` dispatches to `ModulatorMath::lfoSine`, `lfoTriangle`, `lfoRampDown`, `lfoSquare` and `lfoDrift`, and `cycles` calls `ModulatorMath::stepPosition`
- **Proof:** `lfoShapesUnit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): sine, triangle, downward ramp, square and smoothed random drift all stay within `[0, 1]` and hit their exact boundary values; leaves out Park–Miller PRNG uniformity and polarity scaling
- **Test:** [lfo_journeys.ospml](../../../../src/synth/tests/lfo_journeys.ospml)

### Smoothers [SYNTH-MODULES-SMOOTHERS]

Control-parameter smoother supporting both exponential one-pole smoothing (`1 - e⁻¹ ≈ 63.2%` after `time` seconds) and constant-rate linear slew (full scale in `time` seconds).

- **Card:** Smoother
- **Papers:** [Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html): one-pole exponential low-pass smoothing recursion
- **Definition:** [smoothers.ospml](../../../../src/synth/src/smoothers.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `moved` steps one-pole smoothing via `ModulatorMath::onePoleStep` and linear slew via `PhysicalMath::slewed`
- **Proof:** `smootherDecayRate` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): each one-pole step multiplies remaining distance to `target` by exact `exp(-1 / (time * rate)) ∈ [0, 1]` (leaving `exp(-1)` after `time * rate` samples, i.e. 63.2% settled) and never overshoots `[low, high]`; leaves out the linear slew branch and binary64 rounding
- **Test:** [modulator_module_journeys.ospml](../../../../src/synth/tests/modulator_module_journeys.ospml)

### StepSequencers [SYNTH-MODULES-STEPSEQUENCERS]

Tempo-synced 1-to-64-step control sequencer with exponential glide and exact rational beat timing across 18 note divisions. The rational beat-position counter and step table are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (7): one-pole exponential glide coefficient
- **Definition:** [step_sequencers.ospml](../../../../src/synth/src/step_sequencers.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `stepTarget` computes exact step position with `ModulatorMath::stepPosition`, and `stepOne` glides via `Glides::toward`
- **Proof:** `stepSequencerZeroDrift` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): rational step position advances linearly with absolute frame count (zero cumulative drift across arbitrary block splits) and advances by exact 1 step per beat-division period; leaves out integer floor wrapping modulo step count
- **Test:** [modulator_journeys.ospml](../../../../src/synth/tests/modulator_journeys.ospml)

### Arpeggiators [SYNTH-MODULES-ARPEGGIATORS]

Zero-drift tempo-synced musical arpeggiator across 8 note-ordering patterns, 1–4 octaves, 18 tempo divisions, odd-step swing and programmable gate length. The 8 patterns, octave expansion and swing offset are our own design.

- **Papers:** [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): MIDI note-on/note-off pitch range 0–127 and event ordering
- **Definition:** [arpeggiators.ospml](../../../../src/synth/src/arpeggiators.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `stepStartFrame` positions every step via `ModulatorMath::arpPosition`
- **Proof:** `arpZeroDrift` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): even steps land on exact `stepIndex * stepLen` with zero cumulative drift across arbitrary block splits, and odd-step swing adds exact `swing * stepLen`; leaves out pattern expansion and nearest-frame integer rounding
- **Test:** [arpeggiator_journeys.ospml](../../../../src/synth/tests/arpeggiator_journeys.ospml)

### ChordEngines [SYNTH-MODULES-CHORDENGINES]

Harmonic chord generator across 14 qualities, inversions, Drop-2/Drop-3/Open voicings, diatonic scale harmonization and minimum-motion voice-leading solver. Voicing layouts and diatonic degree construction are standard harmony / our own design.

- **Papers:** [Tymoczko 2006](https://doi.org/10.1126/science.1126287): minimum-motion voice-leading distance across chord voicings
- **Definition:** [chord_engines.ospml](../../../../src/synth/src/chord_engines.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `pickBetter` compares candidate voice-leading motion costs through `ModulatorMath::lesserCost`
- **Proof:** `minimumMotionAndMonotoneFit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): `lesserCost` never exceeds either candidate cost and always selects the smaller cost, so folding over all candidate inversions and octaves minimizes total semitone motion; leaves out candidate enumeration and voicing construction
- **Test:** [chord_engine_journeys.ospml](../../../../src/synth/tests/chord_engine_journeys.ospml)

### EuclideanRhythms [SYNTH-MODULES-EUCLIDEANRHYTHMS]

Bjorklund Euclidean rhythm generator `E(k, n)` with cyclic rotation, polymetric cycle-length LCM calculator and groove micro-timing MIDI scheduler (MPC swing, downbeat accents, deterministic humanize jitter and step probability). The groove micro-timing features are our own design.

- **Papers:** [Toussaint 2005](http://cgm.cs.mcgill.ca/~godfried/publications/banff.pdf): Bjorklund's pairing algorithm for maximally even musical rhythms
- **Definition:** [euclidean_rhythms.ospml](../../../../src/synth/src/euclidean_rhythms.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `bjorklundLoop` pairs `Ranges::smallerInt` head/remainder groups in exact integer arithmetic, and `schedule` computes step length via `ModulatorMath::grooveStepSamples`
- **Proof:** `grooveStepSpacingZeroDrift` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): groove step spacing multiplies by `stepsPerBeat` to exact one beat `60 * rate / bpm` with zero cumulative drift, stays strictly positive and halves when BPM doubles (integer pairing minimum `Ranges::smallerInt` is proven on the compiled LLVM IR in `EmittedSmallerInt.lean`); leaves out cyclic rotation, LCM and jitter clamping
- **Test:** [euclidean_journeys.ospml](../../../../src/synth/tests/euclidean_journeys.ospml)

### MidiClocks [SYNTH-MODULES-MIDICLOCKS]

Sample-accurate 24-PPQN MIDI timing-clock generator with zero drift, MIDI 1.0 System Realtime / Song Position Pointer (`0xF8`/`0xFA`/`0xFB`/`0xFC`/`0xF2`) wire codec and external clock PLL follower. The 0.25 exponential PLL smoothing gain is our own design.

- **Papers:** [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): 24 pulses per quarter note timing clock, System Realtime status bytes and 14-bit Song Position Pointer
- **Definition:** [midi_clocks.ospml](../../../../src/synth/src/midi_clocks.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `tickFrame` positions every clock tick via `ModulatorMath::clockTickPosition`
- **Proof:** `midiClock24PpqnZeroDrift` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): tick 0 lands at sample 0 and every span of 24 ticks equals exact one beat `60 * rate / bpm` with zero cumulative drift; leaves out ceil frame rounding, byte encoding and PLL tracking
- **Test:** [midi_clock_journeys.ospml](../../../../src/synth/tests/midi_clock_journeys.ospml)

### Macros [SYNTH-MODULES-MACROS]

Pure macro controller mapping one normalised knob amount (0–1) onto 1–32 automatable target parameters through per-target power curves, with optional smoothing and unipolar/bipolar streaming.

- **Papers:** none, our own design: power-curve macro mapping onto typed parameter ranges
- **Definition:** [macros.ospml](../../../../src/synth/src/macros.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `valued` and `curved` map knob amounts onto `[minimum, maximum]` through `ModulatorMath::curveBlend`
- **Proof:** `multiEnvelopeCurveUnit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): `curveBlend` hits both endpoints (`low` at 0, `high` at 1) and stays inside `[low, high]` for every curved factor in `[0, 1]`; leaves out parameter-list graph rewriting (reflected proofs `macroLow`, `macroHigh`, `macroMonotone` and `macroInRange` also live in `ProductionSpectral.lean.in`)
- **Test:** [modulator_journeys.ospml](../../../../src/synth/tests/modulator_journeys.ospml)

### Modulations [SYNTH-MODULES-MODULATIONS]

Validated additive parameter modulation routing control outlets onto automatable node parameters and clamping every modulated parameter value to its declared `[minimum, maximum]` range.

- **Papers:** none, our own design: additive clamped control-to-parameter modulation
- **Definition:** [modulations.ospml](../../../../src/synth/src/modulations.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `moved` applies summed modulation offsets through `ModulatorMath::clampedMod`
- **Proof:** `modulationClamped` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): every modulated parameter value stays within `[low, high]`, leaves an in-range base value unchanged at zero offset and clamps out-of-range offsets at both rails; leaves out routing validation and multi-source lookup
- **Test:** [modulator_module_journeys.ospml](../../../../src/synth/tests/modulator_module_journeys.ospml)

### Formulas [SYNTH-MODULES-FORMULAS]

Recursive-descent parser and total evaluator turning step expressions such as `60 + 12 * sin(t / 4)` into MIDI notes, converting non-finite values to rests and folding out-of-range pitches into 0–127 by whole octaves. The parser is classic recursive descent, not Pratt precedence climbing.

- **Card:** FormulaNotes
- **Papers:** none, our own design: recursive-descent expression parser, floored modulo and whole-octave pitch folding
- **Definition:** [formulas.ospml](../../../../src/synth/src/formulas.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `modulo` and `folded` evaluate `ModulatorMath::flooredMod`
- **Proof:** `flooredModInRange` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): floored remainder stays in `[0, b)` for every positive divisor `b` and in `(b, 0]` for negative `b`, differing from `a` by an exact integer multiple of `b`, so octave folding with `b = 12` always lands inside `[0, 127]`; leaves out parser recursion and float-to-int rounding (lexer digit/letter predicates also have IR proofs in `EmittedFormulaDigit.lean` and `EmittedFormulaLetter.lean`)
- **Test:** [formula_journey.ospml](../../../../src/synth/tests/formula_journey.ospml)

### FitMath [SYNTH-MODULES-FITMATH]

Offline parameter-fitting mathematics: Park–Miller global exploration, log-spectral bin loss, linear/logarithmic parameter normalisation, macro power curves and per-step (1+1)-ES step adaptation (`* 1.5` on improvement, `* 0.82` on failure — Schwefel's contraction factor `~0.817` paired with our own per-step expansion factor giving an equilibrium success rate near 0.329 rather than windowed 1/5).

- **Papers:** [Beyer and Schwefel 2002](https://doi.org/10.1023/A:1015059928466), §4.2.1: evolution-strategy step-size adaptation; [Park and Miller 1988](https://doi.org/10.1145/63039.63042): minimal-standard PRNG for exploration and perturbation
- **Definition:** [fit_math.ospml](../../../../src/synth/src/fit_math.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `adapted` delegates directly to `ModulatorMath::esStepAdapt`
- **Proof:** `evolutionStepAdapt` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): positive step size strictly grows by `1.5` on improvement and strictly shrinks by `0.82` (staying positive) on failure or zero; leaves out PRNG distribution and binary64 rounding (clip, normalisation and logarithmic endpoints also have reflected proofs in `ProductionControl.lean.in`)
- **Test:** [modulation_journeys.ospml](../../../../src/synth/tests/modulation_journeys.ospml)

### Fitting [SYNTH-MODULES-FITTING]

Offline parameter fitter optimizing chosen node parameters against a target block's Hann-windowed log power spectrum via uniform global exploration followed by an elitist (1+1) evolution strategy, returning a separate revalidated graph only when adopted.

- **Papers:** [Beyer and Schwefel 2002](https://doi.org/10.1023/A:1015059928466), §4.2.1: elitist (1+1) evolution strategy
- **Definition:** [fitting.ospml](../../../../src/synth/src/fitting.ospml) and [modulator_math.lean](../../../../src/synth/src/modulator_math.lean): `chosen` compares candidate loss against incumbent best loss through `ModulatorMath::lesserCost`, and `step` adapts via `FitMath::adapted`
- **Proof:** `minimumMotionAndMonotoneFit` in [ModulatorMath.lean](../../../../src/proofs/synth/exact/ModulatorMath.lean): `lesserCost` never exceeds the incumbent loss, so the elitist search's best-loss sequence is monotonically non-increasing across evaluations; leaves out spectral FFT evaluation and graph revalidation
- **Test:** [fit_journey.ospml](../../../../src/synth/tests/fit_journey.ospml)
