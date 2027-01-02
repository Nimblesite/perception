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

### AcidSynths [SYNTH-MODULES-ACIDSYNTHS]

Monophonic TB-303-inspired acid bassline synthesizer combining PolyBLEP saw/square oscillators, 60 ms legato RC slide portamento, accent-boosted 4-pole ZDF ladder filter squelch and asymmetric overdrive. The accent cutoff/resonance boost amounts and overdrive curve are our own design.

- **Papers:** [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227), Table I: PolyBLEP sawtooth and square waveforms; [Zavalishin 2020](https://web.archive.org/web/20260201221722/https://www.native-instruments.com/fileadmin/ni_media/downloads/pdf/VAFilterDesign_2.1.2.pdf), §5.5: 4-pole zero-delay-feedback ladder filter; [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (7): one-pole slide and decay time constants
- **Definition:** [acid_synths.ospml](../../../../src/synth/src/acid_synths.ospml) and [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): `stepSample` sweeps cutoff via `InstrumentExact::acidCutoff` and boosts resonance via `InstrumentExact::acidResonance`
- **Proof:** `acidSweepAndAccentInRange` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean): swept cutoff stays inside `[25, 0.42 * sampleRate]` for every audio rate, holds `cutoffHz` at zero envelope, and accented resonance stays inside `[0, 3.95]`; leaves out binary64 rounding and the step sequencer loop
- **Test:** [acid_synth_journeys.ospml](../../../../src/synth/tests/acid_synth_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### DrumSynths [SYNTH-MODULES-DRUMSYNTHS]

Pure parametric analog drum synthesizers (`kick`, `snare`, `hat`): pitch-swept 808-style kick with beater click, dual-body plus high-pass-noise snare, and 6-oscillator inharmonic metallic hi-hat. The exponential pitch drop, beater click, snare synthesis and six metallic ratios are our own parametric design inspired by TR-808 circuits.

- **Card:** DrumInstrument
- **Papers:** [Werner, Abel and Smith 2014](https://dafx14.fau.de/papers/dafx14_kurt_james_werner_a_physically_informed,_ci.pdf): TR-808 bass drum architecture; [Werner, Abel and Smith cymbal 2014](https://speech.di.uoa.gr/ICMC-SMC-2014/images/VOL_2/1453.pdf): 6-oscillator TR-808 metallic cymbal bank architecture
- **Definition:** [drum_synths.ospml](../../../../src/synth/src/drum_synths.ospml) and [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): `decayAt` calls `InstrumentExact::drumDecay` and `stepKick` sweeps pitch via `InstrumentExact::kickPitch`
- **Proof:** `kickPitchDropsMonotonically` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean): exponential decay starts at `1`, stays in `[0, 1]` and drops monotonically, keeping kick pitch inside `[baseHz, pitchStartHz]` while dropping monotonically from `pitchStartHz` toward `baseHz`; leaves out binary64 rounding and the noise snare/hat filters
- **Test:** [drum_synth_journeys.ospml](../../../../src/synth/tests/drum_synth_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### FmSynths [SYNTH-MODULES-FMSYNTHS]

Four-operator multi-algorithm phase-modulation FM synthesizer with 2-sample averaged self-feedback on operator 4, eight routing algorithms and electric-piano/bell presets. The eight 4-operator routing topologies, 2-sample feedback scaling and presets are our own design.

- **Papers:** [Chowning 1973](https://aes.org/publications/elibrary-page/?id=1954), JAES 21(7), pp. 526–534: sinusoidal phase/frequency modulation synthesis
- **Definition:** [fm_synths.ospml](../../../../src/synth/src/fm_synths.ospml) and [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): `evalOp` calls `InstrumentExact::fmOperatorOut` and `routeSample` computes self-feedback via `InstrumentExact::fmFeedbackPhase`
- **Proof:** `fmFeedbackBounded` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean): 2-sample averaged self-feedback stays within `[-pi * feedback, pi * feedback]` (at most `±pi`), cancels opposite-phase Nyquist oscillations to `0`, and every operator output stays inside `[-1, 1]`; leaves out binary64 rounding and the 8-algorithm routing table
- **Test:** [fm_synth_journeys.ospml](../../../../src/synth/tests/fm_synth_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### SuperOscillators [SYNTH-MODULES-SUPEROSCILLATORS]

Anti-aliased 1-to-9-voice stereo PolyBLEP unison oscillator with symmetric detune spread, equal-power stereo width, constant-power voice normalization, deterministic phase scatter and a mono sub-octave sine anchor. Linear symmetric voice spacing across `[-1, 1]`, seeded scatter and the sub-octave anchor are our own design.

- **Papers:** [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227), Table I: PolyBLEP unison waveforms; [Szabó 2010](https://www.adamszabo.com/internet/adam_szabo_how_to_emulate_the_super_saw.pdf): detuned multi-saw unison oscillator; [MIDI RP-036](https://midi.org/default-pan-formula): cosine/sine equal-power stereo panning; [Puckette, Superposing Signals](https://msp.ucsd.edu/techniques/latest/book-html/node13.html), §1.6: constant-power voice superposition
- **Definition:** [super_oscillators.ospml](../../../../src/synth/src/super_oscillators.ospml), [oscillator_exact.lean](../../../../src/synth/src/oscillator_exact.lean) and [unison_gains.lean](../../../../src/synth/src/unison_gains.lean): `voicePos` calls `OscillatorExact::unisonPosition`, `voiceTable` calls `InstrumentExact::centsFrequency` and `UnisonGains`
- **Proof:** `unisonVoicesMirror` in [OscillatorExact.lean](../../../../src/proofs/synth/exact/OscillatorExact.lean), `equalDivisionMultipliesToPeriod` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean), `equalPower`, `unitPower` in [UnisonGains.lean](../../../../src/proofs/synth/exact/UnisonGains.lean): the voices are evenly spaced from -1 to 1 and mirror each other, as many cents up as down meet in the played note, and panning and voice normalization keep the power; leaves out binary64 rounding
- **Test:** [super_osc_journeys.ospml](../../../../src/synth/tests/super_osc_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### StringVoices [SYNTH-MODULES-STRINGVOICES]

Polyphonic pool of up to 16 digital waveguide strings with release tails and explicit voice stealing (preferring idle voices, then longest-released, then oldest held). The voice-stealing priority ranking is our own design.

- **Papers:** [Karplus and Strong 1983](https://doi.org/10.2307/3680062), CMJ 7(2): plucked-string delay-loop synthesis; [Jaffe and Smith 1983](https://doi.org/10.2307/3680063), CMJ 7(2): extended plucked-string waveguide voices
- **Definition:** [string_voices.ospml](../../../../src/synth/src/string_voices.ospml): `rank` orders the strings a new note may take, and `victim` takes the highest
- **Proof:** `theNewestStringGoesLast` in [Voices.lean](../../../../src/proofs/osprey/Voices.lean): a silent string goes before any that sounds, a released one before any still held, the one released longest ago and the oldest held one before newer ones, so the newest note is the last to go; leaves out picking the highest rank and the sound of the strings
- **Test:** [string_journey.ospml](../../../../src/synth/tests/string_journey.ospml)

### PolyVoices [SYNTH-MODULES-POLYVOICES]

Polyphonic voice allocator supporting 1 to 16 voices, five stealing and mono-legato policies, CC64 sustain pedal hold/release, pitch bend and exponential portamento glide. The stealing policies and mono-legato note stack are our own design.

- **Papers:** [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): MIDI note-on/off, CC64 sustain pedal and pitch-bend messages; [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (7): one-pole exponential portamento glide via `Glides`
- **Definition:** [poly_voices.ospml](../../../../src/synth/src/poly_voices.ospml) and [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): `voiceFrequency` calls generated `InstrumentExact::polyBentNote`
- **Proof:** `polyBentNoteBounded`, `towardStays` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean) and [Glides.lean](../../../../src/proofs/synth/exact/Glides.lean): pitch bend stays inside `[currentNote - bendRange, currentNote + bendRange]` with zero shift at centre wheel, and portamento glide never overshoots its target; leaves out binary64 rounding and voice stealing/slot counting, which have tests only
- **Test:** [poly_voice_journeys.ospml](../../../../src/synth/tests/poly_voice_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### MidiOscillators [SYNTH-MODULES-MIDIOSCILLATORS]

Monophonic last-note-priority oscillator driven by sample-accurate MIDI clip events with a 5 ms release tail and per-note-identity ownership checks so unrelated note-offs never cut off the held note. The 5 ms release tail and note-identity ownership rule are our own design.

- **Card:** MidiOscillator
- **Papers:** [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification): MIDI note-on and note-off event semantics; [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227), Table I: band-limited oscillator waveforms rendered via `BlockRenderer`
- **Definition:** [midi_oscillators.ospml](../../../../src/synth/src/midi_oscillators.ospml): `event` starts, releases or keeps the voice
- **Proof:** `onlyItsOwnNoteOffEndsANote` in [Voices.lean](../../../../src/proofs/osprey/Voices.lean): a note-off of another number, channel or identity changes nothing, its own one sends the voice to its release with its pitch and velocity kept, and a note-on always takes the voice; leaves out the release envelope
- **Test:** [instrument_module_journeys.ospml](../../../../src/synth/tests/instrument_module_journeys.ospml)

### MicrotonalTunings [SYNTH-MODULES-MICROTONALTUNINGS]

Microtonal scale and Scala `.scl` tuning engine supporting arbitrary equal divisions (12/19/24/31/53-EDO), 5-limit Just Intonation, Pythagorean tuning, 13-step Bohlen–Pierce tritave (3:1) and custom `.scl` files.

- **Papers:** [Scala .scl format](https://www.huygens-fokker.org/scala/scl_format.html): `.scl` scale file syntax for cents and integer ratios; [Mathews et al. 1988](https://doi.org/10.1121/1.396622), JASA 84(4), pp. 1214–1222: 13-step Bohlen–Pierce 3:1 tritave scale
- **Definition:** [microtonal_tunings.ospml](../../../../src/synth/src/microtonal_tunings.ospml) and [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): `equalDivision` calls `InstrumentExact::edoDegreeCents` and `noteToHz` calls `InstrumentExact::centsFrequency`
- **Proof:** `equalDivisionMultipliesToPeriod` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean): stepping `steps` equal divisions sums to exact `periodCents`, octave divisions multiply `rootHz` by exact `2`, intervals compose multiplicatively, and a Bohlen–Pierce tritave multiplies `rootHz` by exact `3`; leaves out binary64 rounding and `.scl` text parsing
- **Test:** [microtonal_journeys.ospml](../../../../src/synth/tests/microtonal_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### UnisonGains [SYNTH-MODULES-UNISONGAINS]

Generated constant-power voice gain `1 / sqrt voices` and MIDI RP-036 equal-power cosine/sine stereo panning gains for unison oscillators.

- **Papers:** [MIDI RP-036](https://midi.org/default-pan-formula): cosine/sine equal-power stereo pan law; [Puckette, Superposing Signals](https://msp.ucsd.edu/techniques/latest/book-html/node13.html), §1.6: uncorrelated equal-power superposition gain `1 / sqrt N`
- **Definition:** [unison_gains.lean](../../../../src/synth/src/unison_gains.lean): `UnisonGains::level`, `UnisonGains::left` and `UnisonGains::right`
- **Proof:** `equalPower`, `unitPower` in [UnisonGains.lean](../../../../src/proofs/synth/exact/UnisonGains.lean): left² + right² = gain² at every pan angle, and `voices * level(voices)² = 1` with non-negative gain for every positive voice count; leaves out binary64 rounding
- **Test:** [instrument_module_journeys.ospml](../../../../src/synth/tests/instrument_module_journeys.ospml)

### InstrumentExact [SYNTH-MODULES-INSTRUMENTEXACT]

Generated mathematical core of the instrument and voice-management modules: acid filter sweep and accent clamps, parametric drum exponential decay and kick pitch drop, 2-sample averaged FM feedback and operator sine, polyphonic pitch bend, and equal-division microtonal cents/Hz conversion. Acid limits, parametric kick drop and FM feedback scale are our own design.

- **Papers:** [Välimäki, Pekonen and Nam 2012](https://doi.org/10.1121/1.3651227); [Zavalishin 2020](https://web.archive.org/web/20260201221722/https://www.native-instruments.com/fileadmin/ni_media/downloads/pdf/VAFilterDesign_2.1.2.pdf); [Werner, Abel and Smith 2014](https://dafx14.fau.de/papers/dafx14_kurt_james_werner_a_physically_informed,_ci.pdf); [Chowning 1973](https://aes.org/publications/elibrary-page/?id=1954); [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification); [Scala .scl format](https://www.huygens-fokker.org/scala/scl_format.html); [Mathews et al. 1988](https://doi.org/10.1121/1.396622)
- **Definition:** [instrument_exact.lean](../../../../src/synth/src/instrument_exact.lean): generates `InstrumentExact`
- **Proof:** `acidSweepAndAccentInRange`, `kickPitchDropsMonotonically`, `fmFeedbackBounded`, `polyBentNoteBounded`, `equalDivisionMultipliesToPeriod` in [InstrumentExact.lean](../../../../src/proofs/synth/exact/InstrumentExact.lean): all 5 theorems replayed across `gc`, `arc` and `wasm32` with zero axioms and judged REAL by Mutant Kit with 100% mutation score; leaves out binary64 rounding
- **Test:** [instrument_module_journeys.ospml](../../../../src/synth/tests/instrument_module_journeys.ospml)

### OscillatorExact [SYNTH-MODULES-OSCILLATOREXACT]

Where each voice of a unison sits between -1 and 1. The even spacing is our own design.

- **Papers:** [Puckette, Superposing Signals](https://msp.ucsd.edu/techniques/latest/book-html/node13.html), §1.6: detuned copies of one tone; [Szabó 2010](https://www.adamszabo.com/internet/adam_szabo_how_to_emulate_the_super_saw.pdf): the supersaw, whose spacing is a curve and not ours
- **Definition:** [oscillator_exact.lean](../../../../src/synth/src/oscillator_exact.lean): `unisonPosition`
- **Proof:** `unisonVoicesMirror` in [OscillatorExact.lean](../../../../src/proofs/synth/exact/OscillatorExact.lean): the voices are evenly spaced from -1 to 1 and mirror each other; leaves out binary64 rounding
- **Test:** [instrument_module_journeys.ospml](../../../../src/synth/tests/instrument_module_journeys.ospml)
