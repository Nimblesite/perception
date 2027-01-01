# Oscillators and instruments [SYNTH-ADVANCED-PHASE] [SYNTH-ADVANCED-TABLES]

Phase shaping, wavetables and additive partials, and the instruments built on them.

↑ [All synth modules](README.md)

### PhaseMath [SYNTH-MODULES-PHASEMATH]

The formulas that bend an oscillator's phase: a window that closes at both ends of a cycle, phase distortion around a breakpoint, and wave pulses. Mixing an operator's last two samples for feedback, and changing its frequency in a straight line, are our own design.

- **Papers:** [Smart 2025](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf), eqs. (1) and (3)–(9): the carrier, ramp, window, windowed modulation, phase distortion, wave pulse and the two-segment operator
- **Definition:** [phase_math.lean](../../../../src/synth/src/phase_math.lean), which generates the Osprey: `carrier` is eq. (1), `window` (5), `windowedPhase` (6), `distorted` (7), `pulse` (8) and `wavePulse` (9); `modulated` and `instantaneous` are our own
- **Proof:** `carrierIsSquaredWindow`, `distortsAroundTheBreakpoint`, `segmentDrivesBoth`, `pulseIsBoundedModulation`, `pulsesKeepTheirSegments`, `feedbackIsTheMean`, `sweepIsCentred` in [PhaseMath.lean](../../../../src/proofs/synth/exact/PhaseMath.lean): for every phase and breakpoint, a distorted cycle runs from 0 through ½ to 1 and mirrors, a pulse is silent at both ends and never exceeds its index, and each pulse sounds in its own segment alone; leaves out floating-point rounding and aliasing
- **Test:** [phase_journeys.ospml](../../../../src/synth/tests/phase_journeys.ospml)

### PhaseOperators [SYNTH-MODULES-PHASEOPERATORS]

One operator: a ramp is shaped (plain, distorted, windowed or with two wave pulses), takes phase modulation and feedback, and drives a cosine. It can restart on a sync edge and can run at twice the rate. Sync, feedback and the allowed ranges are our own design. It is not band-limited, so breakpoints near 0 or 1 and large indices alias.

- **Card:** PhaseOperator
- **Papers:** [Smart 2025](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf), eqs. (1) and (3)–(9): the operator and its four shapes
- **Definition:** [phase_operators.ospml](../../../../src/synth/src/phase_operators.ospml): `shaped` picks eq. (6), (7) or (9) from `PhaseMath`, and `next` runs the ramp of eq. (3) and the carrier of eq. (1)
- **Proof:** `distortsAroundTheBreakpoint`, `pulsesKeepTheirSegments` in [PhaseMath.lean](../../../../src/proofs/synth/exact/PhaseMath.lean): the distorted and the two-pulse shape, for every phase; leaves out the running ramp, sync and the half-band filter, which have tests only
- **Test:** [phase_journeys.ospml](../../../../src/synth/tests/phase_journeys.ospml)

### Waves [SYNTH-MODULES-WAVES]

The shapes behind the oscillators and the performance timbres: sine, sawtooth, pulse and triangle with their jumps and corners softened to lower aliasing, key to pitch, and the wrap of a phase. The glass, bass, hollow and modulated timbres, the tone and warp controls, the cutoff sweep and the release are our own design.

- **Papers:** [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227), Table I: the correction one sample either side of a jump (first-order polyBLEP); [Esqueda, Välimäki and Bilbao 2015](https://new.eurasip.org/Proceedings/Eusipco/Eusipco2015/papers/1570104119.pdf), Table 1: the correction one sample either side of a corner (polyBLAMP)
- **Definition:** [waves.lean](../../../../src/synth/src/waves.lean), which generates the Osprey: `blep` is Table I for a jump of two, `blamp` is Table 1 for a corner whose slope rises by two, and `saw`, `pulse` and `triangle` apply them
- **Proof:** `blepIsTableOne`, `blampIsTableOne`, `wrapStaysInTheCycle`, `sawIsAnOddRamp`, `pulseIsTwoSaws`, `triangleHasOddHarmonics`, `partialsStopAtHalfTheRate`, `timbresFadeAndStayInRange`, `modulatedIsPhaseModulation`, `ringMakesTwoSidebands`, `keysAreEqualSteps`, `controlsReachBothEnds`, `releaseFallsToSilence` in [Waves.lean](../../../../src/proofs/synth/exact/Waves.lean): both corrections are the papers' tables, and every shape and timbre is what its name says; leaves out floating-point rounding, and how much aliasing is left
- **Test:** [wave_journeys.ospml](../../../../src/synth/tests/wave_journeys.ospml) and [oscillator_journeys.ospml](../../../../src/synth/tests/oscillator_journeys.ospml)

### Oscillators [SYNTH-MODULES-OSCILLATORS]

A sine, sawtooth, pulse or triangle at a fixed pitch, one sample at a time. Its phase carries on from block to block. It refuses a pitch from half the sample rate up, and a pulse narrower than 1% or wider than 99%; those limits are our own design.

- **Card:** Oscillator
- **Papers:** [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227), Table I: the corrected sawtooth and pulse; [Esqueda, Välimäki and Bilbao 2015](https://new.eurasip.org/Proceedings/Eusipco/Eusipco2015/papers/1570104119.pdf), Table 1: the corrected corners of the triangle
- **Definition:** [oscillators.ospml](../../../../src/synth/src/oscillators.ospml): `next` advances the phase and `shaped` picks the waveform from `Waves`
- **Proof:** `blepIsTableOne`, `blampIsTableOne`, `sawIsAnOddRamp`, `pulseIsTwoSaws`, `triangleHasOddHarmonics` in [Waves.lean](../../../../src/proofs/synth/exact/Waves.lean): the waveforms it plays; leaves out its running phase, which has tests only
- **Test:** [oscillator_journeys.ospml](../../../../src/synth/tests/oscillator_journeys.ospml)

### Performance [SYNTH-MODULES-PERFORMANCE]

Four light timbres for playing live: glass, bass, hollow and modulated. One control sets the tone, and another fades in ring modulation by the seventh partial.

- **Papers:** none, our own design: no source is recorded for the mixes of partials or the two controls
- **Definition:** [performance.ospml](../../../../src/synth/src/performance.ospml): `wave` picks a timbre from `Waves` and ring-modulates it
- **Proof:** `timbresFadeAndStayInRange`, `modulatedIsPhaseModulation`, `ringMakesTwoSidebands` in [Waves.lean](../../../../src/proofs/synth/exact/Waves.lean): no setting makes a timbre louder than 1, and ring modulation makes exactly two sidebands; leaves out floating-point rounding
- **Test:** [graph_journeys.ospml](../../../../src/synth/tests/graph_journeys.ospml)

### TableMath [SYNTH-MODULES-TABLEMATH]

The formulas of wavetables and additive partials: one harmonic, the classic spectra, a stiff string's partials, and the gains that shape a bank. The fade below half the sample rate, a count of partials that is no whole number, tilt, the balance of odd and even, decay, normalising and the octave control are our own design.

- **Papers:** [Fletcher, Blackham and Stratton 1962](https://doi.org/10.1121/1.1918192), eq. (1): the partials of a stiff string; [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html), §1.7: the Fourier series; [Puckette, Sawtooth wave](https://msp.ucsd.edu/techniques/latest/book-html/node189.html), §10.3.1: a sawtooth's harmonics; [Puckette, Square and symmetric triangle waves](https://msp.ucsd.edu/techniques/latest/book-html/node191.html), §10.3.3: those of a square and a triangle
- **Definition:** [table_math.lean](../../../../src/synth/src/table_math.lean), which generates the Osprey: `stiffRatio` is Fletcher's eq. (1) with a stretch of our own, `harmonic` is one term of the series, and the three spectra are Puckette's at twice the height
- **Proof:** `harmonicIsAFourierTerm`, `levelsStayBelowTheLimit`, `nothingSoundsAboveTheFade`, `countFadesItsLastPartial`, `stiffRatioIsEquationOne`, `tiltIsAPowerLaw`, `parityParts`, `decayReachesMinusSixty`, `normalisedNeverExceedsAmplitude`, `classicSpectra`, `largerIsTheMaximum`, `octavesMirror` in [TableMath.lean](../../../../src/proofs/synth/exact/TableMath.lean): every formula, for every input; leaves out floating-point rounding
- **Test:** [table_journeys.ospml](../../../../src/synth/tests/table_journeys.ospml), against the frequencies the piano paper calculated

### Wavetables [SYNTH-MODULES-WAVETABLES]

A waveform drawn from its harmonics, kept at several levels, each with half the harmonics of the one above. Playback takes the richest level that stays below 0.45 of the sample rate, reads it with straight lines between samples, and crossfades between neighbouring frames. The levels and the limit are our own design.

- **Card:** Wavetable
- **Papers:** [Puckette, The Wavetable Oscillator](https://msp.ucsd.edu/techniques/latest/book-html/node27.html), §2.1: a table drawn from a Fourier series, read by a phase, and the crossfade of two tables; [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html), §1.7: the series
- **Definition:** [wavetables.ospml](../../../../src/synth/src/wavetables.ospml): `prepare` and `classic` add up the harmonics, `selectLevel` picks the level and `next` plays it
- **Proof:** `harmonicIsAFourierTerm`, `levelsStayBelowTheLimit`, `classicSpectra` in [TableMath.lean](../../../../src/proofs/synth/exact/TableMath.lean): no level it may pick has a harmonic above 0.45 of the rate, and the classic frames are the published series; leaves out the sum over all harmonics and the reading between samples, which have tests
- **Test:** [table_journeys.ospml](../../../../src/synth/tests/table_journeys.ospml)

### PartialBanks [SYNTH-MODULES-PARTIALBANKS]

Up to 64 sine partials added together, in harmonic, stiff-string or chosen ratios. Each keeps its own phase, so an edit never makes it click. Partials fade out before half the sample rate, and the sum never passes the amplitude set.

- **Card:** Additive
- **Papers:** [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html), §1.7: additive synthesis from a bank of sines; [Fletcher, Blackham and Stratton 1962](https://doi.org/10.1121/1.1918192), eq. (1): the stiff-string layout
- **Definition:** [partial_banks.ospml](../../../../src/synth/src/partial_banks.ospml): `next` and `block` add the partials, weighted by the gains of `TableMath`
- **Proof:** `nothingSoundsAboveTheFade`, `countFadesItsLastPartial`, `stiffRatioIsEquationOne`, `tiltIsAPowerLaw`, `parityParts`, `decayReachesMinusSixty`, `normalisedNeverExceedsAmplitude` in [TableMath.lean](../../../../src/proofs/synth/exact/TableMath.lean): the gain and ratio of each partial, and the limit on the sum; leaves out adding the partials up, which has tests
- **Test:** [table_journeys.ospml](../../../../src/synth/tests/table_journeys.ospml)
