# Synth package: DSP, spectral processing and formula melodies

## DSP quality [SYNTH-DSP]

The extracted Perception renderer is a reference/example path: 11,025 Hz, unsigned 8-bit WAV output, naive periodic waves and a fundamental-gain approximation to filtering. It is not the production engine. Production kernels require continuous phase/state, high-resolution floating-point audio, bounded envelopes, smoothing, proper stateful filters and documented antialiasing behaviour. Avoid retaining parallel versions once the production replacement is verified.

Oscillator quality is evaluated under pitch changes, pulse-width modulation, phase modulation, hard sync and negative/near-zero rates where supported. Filters are evaluated under cutoff/resonance automation and feedback. Nonlinear processors require explicit oversampling/ADAA policies and declared latency. Modulation and mixing remain composable rather than being baked into one fixed subtractive voice.

The `Grains` reference kernel [SYNTH-ADVANCED-GRAINS-PLAYBACK] implements immutable mono-source grain pools with stereo summing, periodic linear interpolation, independent lifetime/rate, symmetric Hann or configurable linear ASR windows and equal-power placement. Preparation validates source data and capacity; trigger/render operations reject invalid state and exhausted counters. Its generated models expose coherent sample position, trigger revision and active-count observations through a UI-independent Signal effect. Strict static checking has passed; automated audio verification is paused. `GrainScheduler` now supplies periodic and seeded bounded-jitter onset clocks; `Grains.scheduled` consumes ordered absolute sample events before the corresponding sample, preserving equal-position input order and rejecting events outside the current half-open block. Both clock and player state remain immutable on failure. `Components.granular` and `GrainGraph` now connect that engine to the shared stereo graph renderer with typed retained processor memory. Perception exposes Grain Cloud insertion, its existing parameter inspector, source waveform and keyboard pitch mapping. Independent distributions, resource replacement/file loading, separate scheduler/source nodes, modulation ports and realtime guarantees remain requirements in the advanced plan; manual native insertion/inspector inspection is complete, while audio and automated UI verification remain deferred.

Research candidates include bandlimited/corrected oscillators, wavetable/additive/spectral synthesis, physical/modal models, granular engines, expressive phase shaping and differentiable/learned controls. The detailed implementation and acceptance checklist is the [advanced synthesis plan](../../plans/studio/studio.md) [SYNTH-ADVANCED]. Adoption requires the [research experiments](research.md#research-to-delivery-experiments-synth-research-experiments), not a novelty claim. Training and expensive patch inference remain outside the required audio callback.

### Mathematical sources and proof obligations [SYNTH-DSP-PROOFS]

| Technique | Published result and its application to the library |
| --- | --- |
| Additive synthesis and wavetable oscillators | Puckette derives superposition and describes reading one period of a waveform at a prescribed phase increment. `TableMath.harmonic` supplies the individual partial. A finite sum establishes the spectrum of the constructed period; fractional table reads introduce a separate interpolation error. [Superposing Signals](https://msp.ucsd.edu/techniques/latest/book-html/node13.html) · [The Wavetable Oscillator](https://msp.ucsd.edu/techniques/latest/book-html/node27.html) |
| Mixing and panning | Puckette §1.6 adds two signals sample by sample and expands the square of each sum, so the power of the mix is P{x} + P{y} + 2·COV{x, y}, and scaling a signal by k scales its power by k². Uncorrelated signals add their powers. MIDI RP-036 sets the left gain to cos(π/2·p) and the right to sin(π/2·p); the Pythagorean identity makes the two channel powers sum to one at every position. `ArrangeMath.bused` sends a sample onto a bus at a gain; `panLeft` and `panRight` use p = (pan + 1)/2. [Superposing Signals](https://msp.ucsd.edu/techniques/latest/book-html/node13.html) · [MIDI RP-036 Default Pan Formula](https://midi.org/default-pan-formula) |
| Sample-based granular synthesis | Puckette applies an envelope to a sample reader. In `GrainWindows.hann` the symmetric Hann uses duration minus one in its denominator, so the first and last samples of a grain of length at least three have zero gain. Overall gain depends on the individual onset times and envelopes. [Enveloping samplers](https://msp.ucsd.edu/techniques/latest/book-html/node29.html) |
| Phase modulation and distortion | Smart (DAFx25), equations (1) and (3)–(9), specifies the carrier, ramp, window and two pulse branches used by [phase_math.lean](../../../src/synth/src/phase_math.lean), which generates `PhaseMath`. [Its theorems](../../../src/proofs/synth/exact/PhaseMath.lean) show that equation (9) holds each pulse in its own segment and is equation (7) when both indices are zero. [Wave Pulse Phase Modulation](https://dafx.de/paper-archive/2025/DAFx25_paper_48.pdf) |
| Physical waveguides | Smith derives equation (7.2) by substituting two oppositely travelling waves into the ideal lossless one-dimensional wave equation. Sampling one spatial step per time step yields the unit-delay propagation rule. The loss filter, dispersion and boundary reflection in Osprey each require additional reasoning. [Digital Waveguide Models, Traveling-Wave Solution](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Models.html) |
| Spectral analysis and resynthesis | Allen and Rabiner derive short-time Fourier synthesis. Smith gives the weighted overlap-add condition. For `SpectralMath.hann` applied twice, the squared periodic Hann windows sum to `3N/(8H)` for hop `H = N/4` or `N/8`. Its reciprocal reconstructs unchanged frames wherever all overlapping windows contribute. Stream boundaries need their own padding or normalization argument. [Allen and Rabiner (1977)](https://web.ece.ucsb.edu/Faculty/Rabiner/ece259/Reprints/122_unified_approach_to_STFT.pdf) · [Smith, Weighted Overlap Add](https://www.dsprelated.com/freebooks/SASP/Weighted_Overlap_Add.html) |
| Nonlinear waveshaping | Parker, Zavalishin and Le Bivic (DAFx16), §2, integrate a memoryless transfer curve along a linearly interpolated input. At distinct sample values this gives the divided difference of an antiderivative used by `Waveshapers.shaped`. The midpoint approximation for nearly equal inputs needs a separate error bound for each curve. [Reducing the Aliasing of Nonlinear Waveshaping Using Continuous-Time Convolution](https://dafx.de/paper-archive/2016/dafxpapers/20-DAFx-16_paper_41-PN.pdf) |

These sources state the mathematics. Proofs that Perception's own code follows them are listed under [the production proofs](#proofs-of-handwritten-osprey-bodies-synth-dsp-proofs-production). Models written only to explain the mathematics are listed under [explanatory models](#explanatory-models-synth-dsp-proofs-explanatory) and prove nothing about the code.

#### What counts as a proof [SYNTH-DSP-PROOFS-RULES]

The code is correct by construction. A theorem counts only when it meets every rule in this table. A theorem about a handmade model never counts: it is marked `EXPLANATORY ONLY` or deleted.

| Rule | Counts | Does not count |
| --- | --- | --- |
| **The definitions are the code** | Definitions generated from the shipped source or the compiler's output, or definitions the shipped code is generated from | A model, copy or simplification of the code written by hand |
| **The proof is directly on them** | A statement about those definitions for every input, with no axioms, replayed in Osprey's kernel | Chosen inputs, a statement that only repeats the code, or an assumption the code does not meet |
| **It survives the bullshit detector** | `mutantkit fake-check` says REAL, and breaking the code breaks the theorem under `mutantkit run` | FAKE, UNDECIDED, or a mutant that survives |
| **It comes from research** | The equation or property of a published source, cited by section and number beside the theorem | A property someone made up |

Where a proof is written, in order of preference:

1. **On the Osprey source**: with Osprey's own guarantees, or [translated from the compiler's syntax tree](#proofs-of-the-osprey-source-synth-dsp-proofs-osprey).
2. **In Lean, generating the Osprey** ([below](#formulas-written-in-lean-that-generate-the-osprey-synth-dsp-proofs-generated)), only where the Osprey cannot be proved. The Lean definition is the original. The compiler generates the Osprey from it in every build, and the generated file is never committed or edited, so the two cannot differ.

Theorems about the compiler's output ([IR to Lean](https://www.ospreylang.dev/spec/irtolean/)) add to either one: they show that the compiled code still does what the source says.

Every module's doc comment points to its proof and to the paper behind it, wherever they exist: `Proof:` names the theorems and links their file, `Source:` links the paper with its section or equation. A module with no proof says `Proof: none yet`, so a reader never has to guess.

`mutantkit run` covers the whole proof and test suite together. The mutation score is recorded and only goes up.

A lemma about general algebra may support such a theorem. It is a step in the proof and is never listed or counted as a result about Perception.

#### Formulas written in Lean that generate the Osprey [SYNTH-DSP-PROOFS-GENERATED]

A formula file is a `.lean` file among the synth's sources, such as [stereo_field.lean](../../../src/synth/src/stereo_field.lean). It is the only place the formula is written. The compiler's `osprey math` turns it into Osprey on every build, and the module calls the result.

```mermaid
flowchart LR
  file[stereo_field.lean] -->|every build| code[Osprey that ships]
  file -->|Float read as any ordered field| exact[Exact reading]
  exact -->|theorems| kernel[Lean, then Osprey's kernel]
  exact -->|at Float, closed by rfl| same[Same definition as the file]
  exact -->|changed by Mutant Kit| refuted[An input makes a theorem false]
```

- **Why there are two readings.** Lean cannot reason about its `Float`. The proof build reads the same text again with `Float` standing for any type that has the operations, and Lean checks by `rfl` that this reading at `Float` is the definition in the file.
- **What the theorems cover.** Every ordered field with the laws in [Exact.lean](../../../src/proofs/synth/exact/Exact.lean), the real numbers among them. [Model.lean](../../../src/proofs/synth/exact/Model.lean) proves that the rational numbers have the field laws, so those cannot contradict each other. A file written on `Int64` is read on exact whole numbers instead, with no division. The laws of `sin`, `cos`, `exp`, `log`, `sqrt` and `floor` are the known ones of the real numbers and have no such model yet.
- **What they do not cover.** Rounding, `osprey math` itself, and the module around the formula: its state, loops and checks. Each module's doc comment names what is left.

| Formula file | Theorems | Used by | Source |
| --- | --- | --- | --- |
| [stereo_field.lean](../../../src/synth/src/stereo_field.lean) | [`rebuilt`, `widthMovesSideOnly`, `power`](../../../src/proofs/synth/exact/StereoField.lean): width 1 changes nothing, width scales the side alone, and power splits into middle and side | `StereoImagers`, `Channels` | Blumlein, British patent 394325, 1933 |
| [allpass_stages.lean](../../../src/synth/src/allpass_stages.lean) | [`firstAllpass`, `secondLossless`, `coefficientStable`](../../../src/proofs/synth/exact/AllpassStages.lean): no frequency gains or loses level, and the pole stays inside the unit circle | `Phasers`, `RingModulators` | [Regalia, Mitra and Vaidyanathan (1988)](https://doi.org/10.1109/5.3286) |
| [chirp_stages.lean](../../../src/synth/src/chirp_stages.lean) | [`chirpLossless`, `schroederLossless`](../../../src/proofs/synth/exact/ChirpStages.lean): a chain of these changes the timing of each frequency and the level of none, and so does Schroeder's all-pass around a delay line | `BlockInstrumentKernels`, `Diffusers`, `SpringReverbs` | [Regalia, Mitra and Vaidyanathan (1988)](https://doi.org/10.1109/5.3286); [Schroeder and Logan (1961)](https://doi.org/10.1109/tau.1961.1166351) |
| [crossfeeds.lean](../../../src/synth/src/crossfeeds.lean) | [`energyFed`](../../../src/proofs/synth/exact/Crossfeeds.lean): two delay lines that feed each other never gain energy | `ModDelays` | [Smith, Householder Feedback Matrix](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html) |
| [glides.lean](../../../src/synth/src/glides.lean) | [`towardStays`, `followedStays`](../../../src/proofs/synth/exact/Glides.lean): each step keeps a fixed share of the distance and never overshoots | `AcidSynths`, `BlockInstrumentKernels`, `CombFilters`, `Convolvers`, `EnvelopeFollowers`, `NonlinearMath`, `PolyVoices`, `Reverbs`, `RotarySpeakers`, `ShimmerReverbs`, `SpringReverbs`, `StepSequencers`, `Vocoders`, `Wavefolders` | [Giannoulis, Massberg and Reiss (2012)](https://aes.org/publications/elibrary-page/?id=16354) |
| [onset_shares.lean](../../../src/synth/src/onset_shares.lean) | [`leadIsShare`](../../../src/proofs/synth/exact/OnsetShares.lean): one envelope's lead over another is from 0 up to 1, and 0 when there is none | `TransientShapers` | None found: Perception's own design |
| [unison_gains.lean](../../../src/synth/src/unison_gains.lean) | [`equalPower`, `unitPower`](../../../src/proofs/synth/exact/UnisonGains.lean): panning keeps a voice's power, and any number of voices carry the power of one | `SuperOscillators` | None recorded |
| [ladder_stages.lean](../../../src/synth/src/ladder_stages.lean) | [`trapezoidal`, `loopSolved`](../../../src/proofs/synth/exact/LadderStages.lean): each stage follows the trapezoidal rule, and the feedback uses the fourth stage's output from the same sample | `LadderFilters` | Zavalishin, The Art of VA Filter Design, revision 2.1.2, 2020 |
| [sidebands.lean](../../../src/synth/src/sidebands.lean) | [`oneSideband`, `tremoloSpan`](../../../src/proofs/synth/exact/Sidebands.lean): a shifted cosine has no image, and a tremolo never adds level | `RingModulators`, `Shifters` | [Weaver (1956)](https://doi.org/10.1109/jrproc.1956.275061); no source is recorded for the tremolo |
| [quantizers.lean](../../../src/synth/src/quantizers.lean) | [`onGrid`, `halfStep`](../../../src/proofs/synth/exact/Quantizers.lean): the output is on the grid and within half a step of the dithered input | `BitCrushers` | [Widrow, Kollár and Liu (1996)](https://doi.org/10.1109/19.492748) |
| [voice_math.lean](../../../src/synth/src/voice_math.lean) | [`circuitSolved`, `prewarped`, `dampingUndoesQ`](../../../src/proofs/synth/exact/VoiceMath.lean): the coefficients solve the state-variable circuit for every state and input, with no added delay | `BlockKernels`, `BlockRenderer`, `Filters`, `LadderFilters`, `Phasers`, `Wavefolders` | Zavalishin, The Art of VA Filter Design, revision 2.1.2, 2020 |
| [coupled_modes.lean](../../../src/synth/src/coupled_modes.lean) | [`energyDecays`, `turnsByAngle`](../../../src/proofs/synth/exact/CoupledModes.lean): a mode's energy falls by exactly `radius²` a step, so retuning never adds any, and it sounds at the frequency it is given | `BlockKernels`, `ModalBanks`, `Resonators` | [Rader and Gold (1967)](https://doi.org/10.1109/proc.1967.5634) |
| [loop_losses.lean](../../../src/synth/src/loop_losses.lean) | [`neverGrows`](../../../src/proofs/synth/exact/LoopLosses.lean): the loss is `gain` at 0 Hz and `gain · brightness` at half the rate, and a string's loop cannot grow | `BlockInstrumentKernels`, `BlockKernels`, `BowedStrings`, `LossFilters`, `NoteRenders`, `Waveguides` | [Smith, One-Zero Loss Filter](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html) |
| [dc_blockers.lean](../../../src/synth/src/dc_blockers.lean) | [`offsetDies`](../../../src/proofs/synth/exact/DcBlockers.lean): a constant offset dies away, and the gain at half the rate is `2 / (1 + coefficient)` | `AnalogSumming`, `BitCrushers`, `DrumSynths`, `Gates`, `TapeMachines`, `Wavefolders`, `Waveshapers` | [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html) |
| [hilbert_sections.lean](../../../src/synth/src/hilbert_sections.lean) | [`sectionLossless`](../../../src/proofs/synth/exact/HilbertSections.lean): each section changes phase and never level | `Shifters` | [Regalia, Mitra and Vaidyanathan (1988)](https://doi.org/10.1109/5.3286) |
| [reflections.lean](../../../src/synth/src/reflections.lean) | [`energyKept`](../../../src/proofs/synth/exact/Reflections.lean): the feedback matrix keeps the energy of any number of lines | `BlockInstrumentKernels`, `FeedbackMatrices` | [Smith, Householder Feedback Matrix](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html) |
| [phase_math.lean](../../../src/synth/src/phase_math.lean) | [`distortsAroundTheBreakpoint`, `pulseIsBoundedModulation`, `pulsesKeepTheirSegments`, `feedbackIsTheMean`](../../../src/proofs/synth/exact/PhaseMath.lean): a distorted cycle mirrors around its breakpoint, a pulse starts and ends at zero and never exceeds its index, and each pulse stays in its own segment | `PhaseOperators`, `BlockInstrumentKernels`, `NoteRenders` | [Smart (DAFx25)](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf) |
| [waves.lean](../../../src/synth/src/waves.lean) | [`blepIsTableOne`, `blampIsTableOne`, `sawIsAnOddRamp`, `pulseIsTwoSaws`, `triangleHasOddHarmonics`, `keysAreEqualSteps`](../../../src/proofs/synth/exact/Waves.lean): the corrections at a jump and a corner are the published tables, and each waveform is what its name says | `Oscillators`, `Performance`, `SuperOscillators`, `BlockRenderer`, `MidiOscillators` | [Välimäki, Pekonen and Nam (2012)](https://doi.org/10.1121/1.3651227), [Esqueda, Välimäki and Bilbao (2015)](https://new.eurasip.org/Proceedings/Eusipco/Eusipco2015/papers/1570104119.pdf) |
| [table_math.lean](../../../src/synth/src/table_math.lean) | [`stiffRatioIsEquationOne`, `classicSpectra`, `levelsStayBelowTheLimit`, `nothingSoundsAboveTheFade`, `normalisedNeverExceedsAmplitude`](../../../src/proofs/synth/exact/TableMath.lean): a stiff string and the classic waveforms have the published partials, nothing sounds from 0.45 of the rate up, and a bank is never louder than it was set | `Wavetables`, `PartialBanks`, `BlockTableKernels` | [Fletcher, Blackham and Stratton (1962)](https://doi.org/10.1121/1.1918192), [Puckette](https://msp.ucsd.edu/techniques/latest/book-html/node14.html) |
| [engine_math.lean](../../../src/synth/src/engine_math.lean) | [`closedFormPhaseMatchesStepByStep`, `metersIgnoreBlockCuts`, `waveMathExact` and six more](../../../src/proofs/synth/exact/EngineMath.lean): a block can be cut anywhere without changing phase or meters, and the GPU's cosine is within its stated error | The engine's kernels, `Renderer`, `Timings`, `WaveMath`, `GpuLaunch` | [NIST DLMF §4.19](https://dlmf.nist.gov/4.19) and the papers in [the engine's sections](modules/engine.md) |
| [engine_layout.lean](../../../src/synth/src/engine_layout.lean), on whole numbers | [`waveFileHeaderSizesExact`, `signed32IsTwosComplement`, `interleavedLayoutAndKernelStorage` and five more](../../../src/proofs/synth/exact/EngineLayout.lean): WAV headers have their true sizes, and every place in a buffer is inside it | `WaveFiles`, `PcmWords`, `HostPackets`, `MidiClips`, `ClipInputs`, `Hosted`, `Lifecycles` | [RIFF/WAVE](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html), [MIDI 1.0](https://midi.org/midi-1-0-detailed-specification) |

**Moving the ladder filter here found a bug.** Its feedback left out the factor `1 - part` on what the integrators hold, so `loopSolved` was false of the old code. At 5 kHz it oscillated from resonance 3.5; a four-pole ladder does so only from 4. The steady level was also up to 33% too low at a 10 kHz cutoff. The [ladder journey](../../../src/synth/tests/ladder_journeys.ospml) now checks the exact steady level at four cutoffs.

`make _generated-proofs` checks all of this and runs in CI. Osprey's documentation says its proof kernel wrongly accepted a proof of a false statement up to 0.51.2 ([osprey#946](https://github.com/Nimblesite/osprey/issues/946)), so a theorem counts only when Lean's kernel accepts it as well.

#### Proofs of the Osprey source [SYNTH-DSP-PROOFS-OSPREY]

Most of the engine holds no formula: it searches, chains checks, and edits patches. Its theorems are in [src/proofs/osprey](../../../src/proofs/osprey), one file a module. A line such as `--! Seek::count (items : List α) … : Int` takes that function from the source: `scripts/proof/osprey.py` turns the compiler's own syntax tree of it into Lean on every run, so nobody writes the code twice. Anything it cannot translate exactly stops the run.

- **What the built-in functions mean** is in [Osprey.lean](../../../src/proofs/osprey/Osprey.lean): whole numbers stop at their 64-bit ends, and the lists are as long as memory allows. What a float computes, how long a text is and what two joined texts are is left unknown, so a theorem holds whatever they are.
- **A function that is called but not read** has a `--?` line with its type. The theorem holds whatever that function does.
- **A loop** says within how many steps it ends. A theorem about it also proves that it does.
- **What they do not cover:** the compiler, and the translator itself. The [proofs on compiled code](https://www.ospreylang.dev/spec/irtolean/) cover the compiler for the functions they name.

`make _generated-proofs` replays them in Osprey's kernel on gc, arc and wasm, with no axioms. `make _proof-mutants` makes every wrong version of each function (a swapped comparison, a changed name or number, two answers swapped, a dropped filter), and each has to lose a theorem. The sentence of a refusal is left as it is: the theorems say that it refuses, and tests read the sentence.

#### Every proof matches the code [SYNTH-DSP-PROOFS-MATCH]

A proof matches the actual code, or says exactly where and why it does not. When the two disagree, one of them is usually wrong. Find out which:

- **The code is wrong:** write a failing test, then fix the code.
- **The proof is wrong:** correct it, or delete it.
- **Neither is wrong:** say why they differ. The usual reason is that the proof uses exact arithmetic and the code rounds.

Many production proofs below assume laws of exact arithmetic, such as `(a + b) + c = a + (b + c)`, which binary64 numbers do not obey. They show that the formula is right. They do not bound the rounding, and their modules say "in exact arithmetic only".

#### Explanatory models [SYNTH-DSP-PROOFS-EXPLANATORY]

[`Explanatory.lean`](../../../src/proofs/synth/Explanatory.lean) holds every theorem about a handmade model. Nothing in it is compiled into a module. Each theorem's comment starts with `EXPLANATORY ONLY` and gives:

- `Code:` the code it explains.
- `Mismatch:` where the two disagree, and which is wrong.
- `Cannot generate the code:` why the shipped code cannot be generated from it.
- `Proof on the code:` the theorem about the code itself, or "none yet".

`make _synth-proofs` still checks them, prints them as `EXPLANATORY ONLY`, and fails when a note is missing. Delete a model once the code it explains is proved.

Comparing each model with its code found these errors:

| Model | What was wrong |
| --- | --- |
| `accumulatedPhaseDrift` | **The code.** The model says wrapping a phase is exact. For a tiny negative phase, `Waves.wrap` returned 1.0, outside its promised range of 0 up to but not including 1. It now returns 0.0. |
| `blockPhaseDrift` | The model. The renderer no longer starts each block from a rounded phase. It keeps one anchor and a whole frame count. |
| `blockPartitionExact` | The model. Regrouping rounded additions changes the result. Blocks agree because the code adds whole frame counts and multiplies once. |
| `delayLineBlock` | The model. It passes audio through a delay with no storage. The code returns an error. |
| `blockLoopIsScan` | The model. It leaves out that a step can fail. |
| `chunkedTapExact`, `waveguideHistoryTap` | The model. Both describe an older way of reading delay lines. |
| `stereoPacketSplit`, `stereoFrameAt` | The model. Each packet is a whole WAV file with its own header. |
| `interpolatorEndpoints`, `hannEndpoints` | The model. The code returns end values directly. |

#### Proofs of handwritten Osprey bodies [SYNTH-DSP-PROOFS-PRODUCTION]

The synthesis CI gate parses the shipped `ranges.ospml`, `delay_lines.ospml`, `spectral_math.ospml`, `ffts.ospml`, `spectral_frames.ospml`, `strike_combs.ospml`, `allpasses.ospml`, `nonlinear_math.ospml`, `waveshapers.ospml`, `grain_math.ospml`, `grain_windows.ospml`, `spectral_streams.ospml`, `physical_math.ospml`, `dynamics_math.ospml` and `wave_math.ospml` from the synth package, plus `fit_math.ospml` and the DAW’s `arrange_math.ospml`, `timeline_geometry.ospml`, `canvas_geometry.ospml`, and `dial_math.ospml`, with the Osprey ML frontend. It translates the canonical syntax trees of `Ranges.within`, `withinOrZero`, `audioRate` and `finite`, `FitMath.clip`, `normalised`, `denormalised`, `macroValue`, `logarithmic` and `logarithmicControl`, `Ffts.rotated`, `lowerBin`, `upperBin`, `combined`, `quartet` and `conjugate`, plus `SpectralFrames.scaled`, `turned` and `rotation`, `StrikeCombs.delay`, `StrikeCombs.next`, `Allpasses.next`, the waveshaper’s curve, integral and sample selection, the shaper curves (`NonlinearMath`), waveguide pitch and angle (`PhysicalMath`), compressor and gate detectors (`DynamicsMath`), downmix/mixing/panning/rate (`WaveMath`), and timeline geometry (`TimelineGeometry`), into definitions for the proof kernel. Unqualified helper calls resolve within the source module. The gate rejects a module declaration that shadows a mapped primitive or a call to a local helper whose body was omitted. Unsupported syntax stops the gate. The translator and its mappings for list constructors, records and primitive calls are part of the trust boundary.

These entries only repeat the code, so they detect changes and are not counted as proofs: `rotationArithmetic`, `butterflyHalves`, `quartetCorrect`, `conjugateComponents`, `scaledComponents`, `rotationConjugate`, `strikeDifference`, `allpassStateStep`, `shaperBypass`, `heardTimeClamped`, `dialMovement`, `overlapNormalization`, `advertisedSizesAccepted`, `wavefolderPair`.

| Production proof | Property checked for every input |
| --- | --- |
| `ProductionFft.rotationArithmetic` | The production FFT rotates a bin using the signed twiddle angle and the real and imaginary parts of complex multiplication from `spectral_math.ospml`. Three source mutations check the sign, cross terms, and angle denominator. |
| `ProductionFft.combinedCorrect` | Each paired even/odd bin yields a lower sum and upper difference in input order, with the correct rotation arguments, sign, size and successive indices. Output stops at the shorter input. |
| `halvingJoinsBothPasses` | The list loop `combined` calls, `Sequences.halved`, runs `lower` over every position and pair up to the shorter list, then `upper` over the same. The FFT gate does not translate that loop: it uses this theorem's right-hand side, [`Halves.halved`](../../../src/proofs/osprey/Halves.lean), one definition that both proofs import. The theorem is about the shipped loop, in [Sequences.lean](../../../src/proofs/osprey/Sequences.lean). |
| `ProductionFft.combinedDftBins` | Given the two half-transform bin values, the production combine emits the full-transform bins at roots z and −z. This applies Smith (A.1) to the parsed body under exact scalar algebra and the hypothesis that rotation implements multiplication by z. |
| `heardTimeClamped`, `dialMovement` and `canvasGrabOffset` | The timeline clamps the extrapolated clock to device frame boundaries, the dial uses a vertical two-unit drag threshold, and the canvas recovers the pointer from its grab offset under exact cancellation. |
| `macroLow`, `macroHigh`, `macroMonotone` and `macroInRange` | [STUDIO-INSTRUMENT-PROOF] The native `FitMath.macroValue` gives the low end at amount zero and the high end at amount one, never decreases as the amount rises when the shaping power is monotone and the range runs upward, and so stays inside its range for every amount from zero to one, under the stated zero, unit, cancellation and order laws. CI swaps the power's arguments, reverses the span and moves the base to the high end. |
| `ProductionFft.envelopeSustain` and `ProductionFft.envelopeReleased` | The DAW arrangement renderer applies its native envelope to the sample. After attack, a held note passes the sample; after release, it produces zero under the stated scalar laws. Times in seconds are converted using the actual sample rate. |
| `mixSuperposition`, `mixPower`, `panEqualPower` and `panHardLeft` | [SYNTH-DSP-PROOFS-MIXING] A silent bus that receives x at gain g and y at gain h through the native `ArrangeMath.bused` holds g·x + h·y in either arrival order. Over any two windows of equal length, the summed squares of that mix are g²·Σx² + h²·Σy² + 2·gh·Σxy, which is Puckette’s power-of-a-sum equation scaled by the window length; the proof expands each squared sample as Puckette does and assumes commutative-semiring laws for the scalars. The window fold is a proof model of the per-sample kernel, not the shipped list code. Both native pan gains read the same angle π/4·(pan + 1), RP-036’s π/2·p, so under the Pythagorean identity their squares sum to one; at pan −1 the left gain is one and the right zero. Source edits to the send, either pan coefficient or the pan offset break the proofs. |
| `transformSchedule` and `supportedTransformDepths` | The extracted recursive body reaches its base stage after five to eleven calls on each path for the seven entries in the extracted `Ffts.sizes` table, from 64 through 4096. For any input list and either sign, it reads the even and odd strided halves, propagates read errors, and combines lower and upper butterfly bins in order. The proof unfolds source calls with a depth bound and shows the exhaustion value is unreachable. The arithmetic model treats valid nonnegative frame sizes as natural numbers. |
| `negativeFrameRejected`, `advertisedSizesAccepted` and `validatedTransformSchedule` | The production validator rejects every negative integer and accepts each advertised frame size. Every nonnegative size it accepts has a terminating schedule for either transform sign. |
| `ProductionFft.stridedQuartet` | At unsaturated addresses, the base stage reads the four strided bins in order. It returns the quartet when all four are present and an incomplete-frame error when any read is missing. The model uses zero-based list lookup. |
| `ProductionFft.quartetCorrect` | The fused four-sample base case computes two consecutive radix-two stages, including the twiddle arguments and the order of all four outputs. |
| `ProductionFft.conjugateComponents` and `conjugateTwice` | Conjugation preserves the real component and subtracts the imaginary component from zero. Double conjugation recovers the bin under the stated scalar involution law. |
| `realSamplesConjugate` and `addedDftBin` | For real input, conjugating the finite DFT bin polynomial conjugates its root. Pointwise addition of two frames distributes over the same bin polynomial. Both statements use the shipped complex addition and product, with the shipped conjugation in the first. The proofs assume the listed exact scalar identities. [Smith, DFT symmetry](https://www.dsprelated.com/freebooks/mdft/Symmetry.html) and [DFT Linearity](https://www.dsprelated.com/freebooks/mdft/Linearity.html) |
| `ProductionFft.scaledComponents` and `scaledDftBin` | The frame gain multiplies both components by the same gain. Under distributivity and complex-product homogeneity, applying that production gain before or after a DFT gives the same bin. The proof uses the production complex sum and product bodies. [Smith, Linearity](https://www.dsprelated.com/freebooks/mdft/Linearity.html) |
| `rotationConjugate`, `rotationComponents` and `rotationUnitPower` | The inter-frame rotation takes the current bin times the conjugate of its predecessor. The proof follows the native squared magnitude, square root and both component divisions. A nonpositive magnitude selects (1, 0). On the other branch the squared modulus is one under the stated exact square-root and division laws. Finite components whose squares overflow can produce zero after division by an infinite magnitude. |
| `hannEnergyQuarter` and `hannEnergyEighth` | Four squared samples of the native periodic Hann sum to 3/2 under the stated arithmetic and quarter-turn trigonometric identities. Eight samples, grouped by even and odd shifts, sum to 3. Both assume full overlap. Changing the cosine coefficient in the production body breaks the proof. [Smith, squared-window condition (9.45)](https://www.dsprelated.com/freebooks/SASP/Weighted_Overlap_Add.html) |
| `delayPropagation` and `delayFullTraversal` | Each native delay-line write advances the stored waveform one position and preserves capacity. After one full traversal, arbitrary input samples occupy the entire line in arrival order. This covers integer sample transport. Fractional reads, damping and boundary reflections require additional properties. [Smith, digital waveguide models](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Models.html) |
| `ProductionFft.strikeDifference` and `strikePeriodicNull` | The physical string excitation subtracts the delayed sample and retains the new history. Under the library’s post-push convention it reads at one plus the strike delay. A repeating input cancels when this read returns the current sample and self-subtraction gives zero. A failed read returns the original error. Fractional-delay accuracy is outside this statement. [Smith, Equivalent Forms](https://www.dsprelated.com/freebooks/pasp/Equivalent_Forms.html) |
| `allpassStateStep` and `allpassFactoredStep` | The handwritten `Allpasses.next` evaluates the first-order recurrence and stores the current input and computed output. Under distributivity the recurrence has Smith’s one-multiply form. |
| `allpassTransfer` and `allpassSteadyMagnitude` | Substituting delayed steady-state phasors into that body gives (1 + aq)y = (a + q)x. For a real coefficient, unit-circle delay and nonzero denominator, Smith (5.2) gives equal input and output magnitudes in exact complex arithmetic. [Smith, First-Order Allpass Interpolation](https://www.dsprelated.com/freebooks/pasp/First_Order_Allpass_Interpolation.html) |
| `shaperCurvePair`, `shaperBypass`, `shaperMidpoint` and `shaperQuotient` | All four curve choices dispatch to their matching primitive. The production waveshaper selects the current curve when antialiasing is off, the midpoint curve below the absolute-difference threshold 0.00001, and the divided difference otherwise. |
| `upperClipRails`, `tanhUpperPlateau`, `hardClipPositiveInterval` and `wavefolderPair` | Hard and cubic clipping return +1 above their upper thresholds. The tanh approximation is constant above +20. On the positive hard-clip rail, the antialiased output is +1 for separated samples under the stated cancellation and division laws. The wavefolder and its primitive use the same angle, with the exact binary64 coefficients read from Osprey. [Waveshaper proofs](../../../src/proofs/synth/ProductionWaveshaper.lean.in) |
| `shaperSymmetricInterval` | For any of the four native transfer curves, two opposite samples on the divided-difference branch produce zero under the stated sign, subtraction and division laws. The proof uses the even symmetry of each production antiderivative. |
| `shaperIntervalAverage`, `shaperPrimitiveOffset` and `shaperConstantSegment` | On the divided-difference branch, the fundamental theorem of calculus gives the interval average when the selected primitive integrates the selected curve. A common primitive offset cancels; a segment with constant gain returns that gain. The fallback’s approximation error depends on curve curvature. [Parker et al., equations (8)–(9)](https://www.dafx.de/paper-archive/2016/dafxpapers/20-DAFx-16_paper_41-PN.pdf) |
| `Exact.synth.Interpolation.linearExact` | Generated from `src/synth/src/interpolation.lean` (`a + (b - a) * fraction`, and `a` or `b` itself at 0 and 1). Proven for every input in [Interpolation.lean](../../../src/proofs/synth/exact/Interpolation.lean) (`100%` Mutant Kit): equal to Smith's `(1 - f) * a + f * b`, equation (5.1), for every fraction, exact endpoints, constant preservation, and convexity `[a, b]` for `0 ≤ f ≤ 1` and `a ≤ b`. The two endpoints are written out because `a + (b - a)` need not be `b` in binary64: from −1 to 10⁻¹⁷ it gives 0. [Smith, Linear Interpolation](https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html) |
| `grainAsrBoundarySamples` and `grainAsrInterior` | The shipped attack–sustain–release grain window gives zero at the first and last samples under the stated cast and comparison laws. Interior samples follow the linear attack or release ramp, with unity on the plateau. The production tests exercise unequal fractions, both transition samples and a one-sample peak. [Grain window journeys](../../../src/synth/tests/grain_journeys.ospml) |
| `grainHannEndpoints`, `grainHannInterior` and `grainHannBoundarySamples` | The shipped grain window returns zero at its boundaries and evaluates the symmetric Hann expression on interior samples. The boundary-sample theorem connects natural sample indices to the endpoint checks under its conversion hypotheses. CI changes the denominator and requires rejection. |
| `overlapNormalization`, `overlapReconstructs` and `overlapNecessary` | The streaming accumulator reconstructs an unchanged sample when the effective window products sum to one and the scalar operations satisfy the stated arithmetic laws. Conversely, if the accumulator reconstructs every constant sample, applying it to the unit sample proves the effective gains sum to one. The gain and the accumulator come from the production source. The theorem assumes full normalized coverage and leaves frame scheduling and FFT inversion as separate obligations. [Smith, Weighted Overlap Add, equation (9.44)](https://www.dsprelated.com/freebooks/SASP/Weighted_Overlap_Add.html) |
| `dynamicsEndpoints` | In `dynamics_math.ospml` the expander passes a level at or above its threshold, the smoothed detector keeps a steady level, and the blends hit their endpoints. The soft-knee curve, its make-up, the limiter's gain and clamp and the gate's hysteresis are generated, and proven for every input in [DynamicsExact.lean](../../../src/proofs/synth/exact/DynamicsExact.lean) [SYNTH-MODULES-DYNAMICSEXACT]. |
| `monoDownmixIdentities`, `mixerLinearity`, `playbackRateUnity` and `panGainStereoLeft` | Stereo-to-mono downmix (`wave_math.ospml`) preserves identical channels and cancels antiphase; linear mixing obeys solo isolation and superposition; playback rate is unity at matched rate and pitch; stereo equal-power panning at hard left yields `(1, 0)`. |
| `timelineLaneStep`, `timelineMeterEndpoints` and `timelineRollBounds` | Studio timeline and mix rows (`timeline_geometry.ospml`) advance by exact row height per index; level meters map silence to `0` and full scale to `width`; piano-roll horizontal layout `rollXIn` maps `first` to `76` and `first + 2·size` to `76 + width`, with zero-length notes having exact zero width. |
| `rangesWithinBounds`, `rangesWithinOrZero`, `rangesAudioRate` and `rangesFinite` | Core range predicates (`ranges.ospml`): `within` accepts `[low, high]` and rejects values outside either bound; `withinOrZero` always accepts `0` and reduces to `within` otherwise; `audioRate` enforces `[8 kHz, 384 kHz]`; `finite` rejects NaN (`equal v v = false`) and magnitudes above ±1,000,000. |
| `fitClipBounds`, `fitNormaliseRoundtrip` and `fitLogarithmicEndpoints` | Parameter scaling (`fit_math.ospml`): `clip` clamps below `low`, above `high`, and leaves interior values unchanged; `normalised` and `denormalised` are exact algebraic inverses mapping `[low, high] ↔ [0, 1]`; `logarithmic` and `logarithmicControl` hit exact endpoints `0 ↔ low` and `1 ↔ high`. |
| `dynamicsMeanSquareEquilibrium` | RMS `DynamicsMath.meanSquare` is instant at `alpha = 0` and holds exact steady state at `previous = sample²`. |
| `dynamicsExpansionGate`, `dynamicsSmoothedDetector`, `dynamicsParallelBlend`, `dynamicsMovingAverageSteady`, `dynamicsInstantCoefficient`, `dynamicsProgrammedAndHeld` and `dynamicsTapStepAndMac` | Limiter, gate and detector laws (`dynamics_math.ospml`, [ProductionDynamics.lean.in](../../../src/proofs/synth/ProductionDynamics.lean.in)): downward expansion passes above threshold and is unity at ratio 1; decoupled attack/release smoothing holds equilibrium and tracks instantly at 0; parallel blend and peak/RMS detector hit exact endpoints; moving-average holds steady state; non-positive time constants are instant; program-dependent release and lookahead hold pick the deeper reduction; polyphase tap layout steps by `phases` and MAC preserves zero taps/samples. |
| `spectralBandGain`, `spectralFormantAndEnvelope`, `spectralPeakOffsetSymmetry` and `spectralPolarOrthogonal` | Spectral processing and morphing (`spectral_math.ospml`): band-pass zeroes outside the skirt and holds unity in `[low, high]`; formant and cross-synthesis guard returns unity on silence, caps boost at +24 dB (`16`), and passes dry at `amount = 0`; Smith–Serra `peakOffset` returns `0` on flat/degenerate denominators and symmetric peaks; polar resynthesis hits exact orthogonal axes and conserves power `re² + im² = r²`. |
| `waveshaperZeroAndLowerRails`, `nonlinearDcCoeffUnity`, `physicalPitchInBandGuard`, `physicalOmega`, `waveSecondsExact`, `spectralDonorWeightBounds` and `spectralBinAndHopAdvance` | Waveshaper rails, physical bounds and spectral phase ownership ([ProductionAudio.lean.in](../../../src/proofs/synth/ProductionAudio.lean.in)): all four waveshapers map `0 → 0` and `hard`/`cubic` clamp the `-1` lower rail; DC blocker pole is `1` at 0 Hz; `pitchInBand` gates rate and `[min, rate * share)`; `omega` is `0` at 0 Hz and `τ` at the rate; `WaveMath.seconds` is exact at `0` and `rate`; `donorWeight` enforces main/side phase ownership and dual-silence safety; `binFrequency`/`hopAdvance`/`binAdvance` preserve DC and scale linearity. |
| `grainEqualPowerPan`, `grainDensityGuard`, `grainUniformEndpoints` and `grainWeightedAndPlaced` | Granular invariants (`grain_math.ospml`): granular stereo pan obeys `leftGain² + rightGain² = 1` with hard-left `(1, 0)`; `density` returns `0` on non-positive frames; `uniform` hits exact `[low, high]` endpoints; and grain weighting/placement obeys silence annihilation and unity pass-through. |

These proofs quantify over scalar operations, including scalar arithmetic and trigonometric primitives. They check the same sequence of calls even when those operations round. The recursive schedule is checked for supported sizes. The compiled [FFT journey](../../../src/synth/tests/fft_journeys.ospml) also compares each forward bin against the direct Fourier sum of three impulses and checks every inverse sample, with absolute tolerance 1e-12 on that frame at each of the seven sizes. A complete end-to-end numerical error bound, equivalence of every output to the direct DFT, and correctness of native code generation remain separate obligations. CI checks every production certificate under native GC, native ARC and WebAssembly. It regenerates the body after one hundred and twenty-five production-source mutations and requires the corresponding theorem to fail. It also replays the original butterfly certificate against a well-typed addition substituted for subtraction in the exported environment. All three Osprey kernels must reject that stale certificate with a type mismatch. Compiled LLVM IR proofs (`make _ir-lean-proofs` [IR-LEAN]) additionally verify the emitted machine-level LLVM IR of eighteen production functions across `src/synth` and `src/osc` (`Renderer::sooner`, `Graphs::channelCount`, `Ranges::validSeed`, `Ranges::smallerInt`, `Ranges::within`, `GrainCapture::config`, `GrainCapture::retainedFrames`, `OscInputs::isPatternByte`, `Osc::stamp`, `LinearPhaseEqs::designSize`, `LinearPhaseEqs::convolveSize`, `HostResponses::count`, `HostResponses::sameNotes`, `Hosted::later`, `BeatSlicers::clampUpper`, `SpectralPeaks::atMost`, `Formulas::digit`, and `Formulas::letter`) across GC, ARC and WebAssembly with zero axioms and eighteen LLVM IR mutation rejections. [Smith, radix-two butterfly](https://www.dsprelated.com/freebooks/mdft/Radix_2_FFT.html)

#### Proofs are attacked with Mutant Kit [SYNTH-DSP-PROOFS-MUTANTS]

A proof can check and still say nothing. [Mutant Kit](https://github.com/Nimblesite/mutantkit) changes the proven code in small ways and asks whether the proof notices. This is mandatory for every proven module; the hand-picked mutations in the gate cover only the edits someone thought of.

| Mutant | Meaning |
| --- | --- |
| The named theorem fails and an input shows the statement is now false | Killed: the proof guards that code |
| The proof still passes | Survivor: strengthen the theorem, or write down that the line is not proven |
| The proof stops checking and nobody can show an input | Undecided, never counted as a kill |

Mutant Kit's own README says some planted fake proofs still get past it, so a clean run is evidence, not certainty. For the [generated formulas](#formulas-written-in-lean-that-generate-the-osprey-synth-dsp-proofs-generated), `make _proof-mutants` does all of it, and the score is 100%: a survivor or an undecided mutant fails the run. For the older proofs, list a module's mutants with:

```sh
mutantkit list "$PWD" osprey-ml .ospml --source src/synth/src/interpolation.ospml \
  --generator mutantkit-ospreyast --compiler "$(bash scripts/osprey-compiler.sh)"
```

##### Fake proofs are refused [SYNTH-DSP-PROOFS-FAKES]

`mutantkit fake-check` asks whether a theorem still holds once the code is useless. Each formula that the theorem names is replaced with one that always answers 0, always answers 1, or hands back an argument. Each time, an input has to make the statement false. A theorem that only repeats the code is refused too. This refused 8 of our first 26 theorems, and two since: one whose condition no sampled input met, and one that stayed true for a feedback matrix that does nothing. All were rewritten or deleted. "The coefficient is between -1 and 1" held for a coefficient that is always 0; `coefficientStable` now also states the bilinear map.

- **The judge is ours**, `#judge` in [Attack.lean](../../../src/proofs/synth/exact/Attack.lean), run through `mutantkit fake-check --judge`. Mutant Kit 0.7.0's own Lean judge refuses the type classes these theorems need, and could make no inputs for rational numbers.
- **It is tested on every run** with [planted fakes](../../../src/proofs/synth/exact/planted/Planted.lean) that it must refuse.
- **A mutant that changes nothing** is skipped only on proof. Where the two branches of a comparison agree at a tie, `>` and `>=` are the same code; the run skips that mutant when Lean has just checked a `private theorem <formula>Tie` that says so. There is one, `followedTie`.
- **The older production proofs have not been judged.** Some are weak: `dcBlockRejectsDc`, now replaced by `offsetDies`, held for a filter that always answers 0. Each is replaced as its formula moves to a formula file.
- **Limits:** it samples inputs in floating point, with a tolerance for rounding. Finding nothing wrong is evidence, not proof.

#### Compile-time integer range guarantees [SYNTH-GUARANTEES]

`make _guarantees` (`scripts/proof/guarantees.sh`, wired into CI) checks every `// @bound param in lo..hi` promise across `src/synth/src` and `src/osc/src` against every call, both inside and between modules, using ospreylang's proved `bounded` interval-arithmetic checker. Unread `@bound` comments, undecodable AST JSON lines, and out-of-range calls fail the build, a planted out-of-range call must be refused, and the counts of promises, of promises with a real upper limit (`finite`) and of proved cross-module calls may never drop below `src/proofs/guarantees/floor`.

Each module with such a line starts with `// osprey: types=hm`: it tells Osprey 0.52.1 that its own checker does not read these lines, because this one does. It becomes `types=bounded` when Osprey can judge a module that uses its neighbours ([#1017](https://github.com/Nimblesite/osprey/issues/1017)).

A call between modules whose argument range the checker cannot work out is printed as `open`, with its file, line, parameter and promised range. **An open call is not proved**: it relies on the callee's runtime check, which stays until the call is proved. `src/proofs/guarantees/ceiling` caps the open calls and only goes down; the goal is zero.

To inspect a production theorem locally, run `make _synth-proofs`, then choose **Notation → Open proof library** in the Workbench. Open the theorem’s `.ndjson` file in `target/proof/production-fft/` and select its `ProductionFft` declaration to see the statement and checked axioms.

Each checked proof must identify its source result, hypotheses, corresponding library operation and CI entry point. A real-arithmetic derivation establishes the ideal operation; claims about rendered samples also require a bound or equivalence for the implemented arithmetic.

## Spectral processing [SYNTH-SPECTRAL]

The spectral node analyses audio with a Hann-windowed STFT (size 64–4,096, hop size/4 or size/8), transforms each frame, and resynthesises by overlap-add. Its latency is size − 1 samples. A second, side input feeds the transforms that need two sounds. Every transform's formulas are in `spectral_math.ospml`.

- **Morphing ([SYNTH-SPECTRAL-MORPH]).** Morph carries one sound into another by an amount from 0 (the main input) to 1 (the side input), and the amount can be automated. There are three modes, and the [literature and design notes](#spectral-morphing-methods-design-and-limits-synth-spectral-morph-method) justify them. *Blend* interpolates log magnitudes, so a morph midway sounds midway, not like a crossfade. *Envelope* is cross-synthesis: one sound's spectral envelope on the other's fine structure. *Partial* matches spectral peaks between the sounds and interpolates their frequencies and amplitudes, so a morph between two pitches passes through the pitches between them. Phase stays continuous (phase-locked to each peak) through every mode. Today only a linear magnitude blend exists, with phase taken from the dominant input.
- **Pitch and formant ([SYNTH-ADVANCED-SPECTRAL-FORMANT]).** Pitch moves by a ratio from 0.25 to 4, and the spectral envelope moves by an independent formant ratio. Formant 1 keeps the formants in place.
- **FFT pitch-shift effect ([SYNTH-SPECTRAL-PITCH-EFFECT]).** The pitch shifter is an effect: it takes any audio input and outputs that audio transposed. It is played and saved like any other effect module, not as an instrument. It is controlled in musical units: **semitones** from −12 to +12 (default 0) and **cents** from −100 to +100 (default 0) for fine tuning. The ratio is 2^((semitones + cents / 100) / 12), and that formula lives in `SpectralMath.semitoneRatio`. Formant preservation is a separate on/off control with its own amount, off by default. Off, the effect is a plain shift. On, the formants stay where they were. The engine is the peak-locked phase vocoder: each spectral peak moves with its window lobe, its phase advances at the shifted frequency, and the bins around it keep their phase offset from it. Its latency is size − 1 samples and is declared, so the daw can compensate for it. Quality is guaranteed within one octave either way, and that is the range the controls offer. A shift of more than an octave is not a supported use: the transform smears transients and thins the sound there. Acceptance: on sines, plucks and a voice-like source, at ±1, ±5, ±7 and ±12 semitones and ±1, ±10 and ±50 cents, the output lands within 1 cent of the target, keeps its level within 1 dB, shows no amplitude ripple above 1 dB and keeps its transients.
- **Autotune ([SYNTH-SPECTRAL-AUTOTUNE]).** Real-time pitch correction is an effect on an audio input, such as a vocal or an instrument track. In every analysis hop it detects the fundamental the input is singing (a YIN-style difference function with a confidence threshold), picks the nearest target note and shifts the input there with the FFT pitch shifter. Formants are preserved, so a voice does not turn into a chipmunk. The target is the nearest note of a chosen key and scale (chromatic, major or minor) or, in the daw, the note the timeline plays at that moment. Controls: key, scale, **retune speed** (0 ms is instant and robotic; 50–400 ms is natural), correction **amount** (0–100%), and **humanise**, which leaves held notes slightly loose. A frame that is unvoiced or below the confidence threshold is not corrected; it passes through dry. It runs in real time: bounded work per hop and no allocation in the render path ([SYNTH-RENDER]). Its latency is one analysis window and is declared. The formulas (difference function, parabolic peak, note snapping, ratio, glide) belong in native Osprey. Acceptance: a sung or synthetic vibrato line 30 cents flat lands within 5 cents of the target at speed 0. Retune speed sets the glide time within 10%. Unvoiced noise passes unchanged. Correction holds across arbitrary block splits.
- **Freeze, band, shift and smear.** Freeze holds a frame and keeps rotating its phases. Band passes a frequency range, shift moves bins with hop-coherent phase, and smear smooths magnitudes over time. Stateless steps can share one analysis in a series of up to eight.

## Formula melodies [SYNTH-FORMULA-NOTES]

A formula melody is a note source like the MIDI note component: no inputs, one `Events/Notes` output. Its notes come from a formula the user types. The formula is evaluated once per step, with `t` set to the step number (0, 1, 2 and so on). Each value becomes one MIDI note. `Components.formulaNotes(identity, formula, velocity, stepFrames, gateFrames, steps)` builds one, and `Components.formulaMelody(identity, formula)` uses Perception's defaults: 16 steps of 6,000 frames (125 ms at 48 kHz), each held for 4,800 frames, at velocity 0.8. The formula is part of the processor (`FormulaNotes { formula }` in [graph.td](../../../src/synth/graph.td)), and the formula's syntax tree is declared in [formula.td](../../../src/synth/formula.td).

| Formula | Notes for t = 0, 1, 2, 3 |
| --- | --- |
| `60 + t` | 60, 61, 62, 63 (C4 rising by semitones) |
| `60 + t * 7 % 12` | 60, 67, 62, 69 (fifths folded into one octave) |
| `48 + t % 4 * 12` | 48, 60, 72, 84 (an arpeggio in octaves) |
| `60 + 12 * sin(t * 3.14159 / 2)` | 60, 72, 60, 48 |
| `60 / (t - 1)` | 0, rest, 60, 30 |

The formula language has these parts:

- **Values:** decimal numbers and the step `t`.
- **Operators**, from loosest to tightest binding:
  - `+` and `-`.
  - `*`, `/` and `%`.
  - Unary `-`.
  - `^`, which is right-associative, so `-2^2` is −4 and `2^3^2` is 2⁹.
- **Parentheses** for grouping.
- **Functions:** `sin`, `cos`, `abs`, `floor`, `round` and `sqrt`.
- **Remainder:** `%` is floored, so its result takes the sign of the divisor: `(t - 5) % 12` gives 7, 8, 9, 10, 11.

Names are case-sensitive and a formula is 1 to 256 characters. `Formulas.parse` returns the syntax tree or an `InvalidConfiguration` fault. The fault names the first column it cannot read, for example `Formula: unexpected ')' at column 6.`

Evaluation is total and performs no `Arith` request. Division uses IEEE `floatDiv`, and `pow`, `sqrt` and the trigonometric functions follow IEEE rules.

Each step's value becomes a note as follows:

- A value that is not finite, such as a division by zero, a remainder by zero or the root of a negative number, is a **rest**.
- A value farther than 1,000,000 from zero is also a rest.
- Any other value is rounded to the nearest whole pitch.
- A pitch above 127 or below 0 is moved by whole octaves into 0–127, so it keeps its pitch class.

Step `n` sends its note-on at frame `n × stepFrames`. Its note-off follows `gateFrames` later; a gate longer than the step is cut to the step. When one step's note-off and the next step's note-on fall on the same frame, the note-off comes first, so a repeated pitch re-attacks. `MidiClips.timeline` windows formula notes exactly as it windows a single MIDI note.

The parameter limits are:

| Parameter | Range | Whole numbers only |
| --- | --- | --- |
| `steps` | 1–256 | yes |
| `stepFrames` | 16–65,535 | yes |
| `gateFrames` | 1–65,535 | yes |
| `velocity` | 0–1 | no |

A missing parameter or a value outside its limits is an error, and so is a formula that does not parse.

## Spectral morphing: methods, design and limits [SYNTH-SPECTRAL-MORPH-METHOD]

The literature behind the three modes of `SpectralMorph { amount mode }` ([SYNTH-SPECTRAL-MORPH]): *Blend* (log-magnitude interpolation), *Envelope* (cross-synthesis) and *Partial* (matched-peak interpolation). Summaries describe the cited work; the design is ours, not a claim by those authors. Bibliographic details marked *unverified* could not be re-checked against a publisher's record and must be confirmed before formal citation.

### The literature

**Magnitude domain.** Linear magnitude interpolation is dominated by the louder input, so a midway setting sounds like a crossfade rather than a timbre between. Interpolating magnitudes in a logarithmic (dB) domain — the geometric mean at the midpoint — equalises the two contributions; this is standard practice in timbre morphing (Tellman, Haken and Holloway 1995; Slaney, Covell and Buckhet 1996) and follows from loudness being roughly logarithmic in amplitude. The cost is a floor: blending any partial with silence leaves a ghost at half the floor depth (−60 dB for a −120 dB floor).

**Source–filter morphing.** Decompose each magnitude spectrum into a smooth spectral envelope (filter, vocal tract) and a fine-structure excitation, then interpolate the parts separately. Cepstral smoothing originates with Oppenheim (1969; with Schafer 1968), linear-predictive envelopes with Markel and Gray (1976), iterative *true envelope* estimation with Röbel (2005, DAFx; *unverified*). Cross-synthesis — one sound's envelope on another's excitation — is as old as the channel vocoder (Dudley 1939) and entered computer-music practice with Moorer's phase-vocoder survey (1978). Osprey's peak-envelope estimator is the cheapest member of this family: a bounded max-filter, no transform, but it follows resolved partial peaks rather than a smooth formant curve.

**Sinusoidal partial morphing.** McAulay and Quatieri (1986) analyse and resynthesize speech as tracked sinusoids; Serra's SMS (Serra 1989 thesis; Serra and Smith 1990) adds a stochastic residual for everything the partials miss. Tellman, Haken and Holloway (1995, the Lemur work) morph timbres by matching spectral peaks between two analyses, interpolating each matched pair's frequency linearly in Hz and its amplitude in dB, and crossfading unmatched peaks — their contribution is handling unequal peak counts. Slaney, Covell and Buckhet (1996) automate morphing by aligning features and interpolating in a perceptual domain. Bonada, Loscos, Cano, Serra and de Boer (ICMC 2001; *unverified*) apply SMS-style morphing to singing voice. The Loris package of Fitz and Haken continues this line (software; no single paper verified).

**Phase.** The phase vocoder (Flanagan and Golden 1966; Dolson's 1986 tutorial) accumulates synthesis phase from measured instantaneous frequency; naive magnitude morphs carrying either input's phase sound phasy and beat. Phase locking — every bin under a peak shares that peak's rotation (Puckette 1995; Laroche and Dolson 1999 identity locking) — keeps a partial's bins coherent; Osprey's `locked` already implements this. Transients are the known casualty of phase-vocoder manipulation; Verma and Meng (ICMC 2000; *unverified*) model them explicitly, and SMS keeps them in the residual.

**Automation and perception.** An automated morph amount changes the modified STFT frame by frame, and overlap-add then reconstructs a signal whose frames are mutually inconsistent (Griffin and Lim 1984), so fast sweeps ripple. Perceptually, listeners weigh spectral envelope and pitch heavily — the motivation for Slaney et al.'s alignment — and a morph is convincing when prominent features *move* continuously rather than crossfade.

### Methods compared

| Method | Interpolates | Phase | Strengths | Weaknesses |
| --- | --- | --- | --- | --- |
| Linear magnitude blend (current) | amplitude, linearly | dominant input | trivial, stateless | midway ≈ the louder input; crossfade character |
| dB magnitude blend | amplitude, geometrically | dominant input, locked | midway is perceptually midway; stateless | floor ghosting; partials stay put |
| Source–filter morph (cepstrum/LPC/true envelope) | envelope and excitation separately | dominant input, locked | independent formant and excitation trajectories | estimator cost/bias; envelope–pitch confusion |
| Peak-envelope cross-synthesis | envelope of A onto excitation of B, by amount | side input, locked | classic vocoder timbre; reuses `envelope` | degenerates when f0 exceeds the envelope radius |
| MQ/SMS-style partial morph | matched-peak frequency (Hz) and amplitude (dB) | dominant pair member, locked | partials genuinely travel between pitches | needs peak matching; noise and transients unmodelled |
| Automatic morphing (Slaney et al.) | aligned features, perceptual scale | analysis-driven | hands-free | complex; offline in practice |

### Built design

Three modes on `SpectralMorph { amount mode }` (81552760a), all inside the existing STFT node, with formulas in `spectral_math.ospml`. Every mode keeps one contract: amount 0 is the main input and 1 is the side.

**Blend** (`partialMorph`). Per bin, magnitude is `exp ((1 − t) ln (a + ε) + t ln (b + ε)) − ε` with ε = 10⁻⁹, the geometric path. Phase comes from the main input up to amount 0.4 and the side input from 0.6, and between them it turns along the shorter arc, weighted by the two levels so a silent bin never donates its phase (`donorWeight`, `arcPhase`). Partials stay at their own frequencies, so this is a morph in timbre, not pitch. A sine at 0.5 blended with one at 0.05 measures 0.158 halfway (a crossfade would give 0.275), and 0.281 and 0.089 at the quarters, all within 5%.

**Envelope** (`envelopeMorph`). Cross-synthesis keeps the main input's harmonics and phase, and rescales each bin by `(E_side / E_main) ^ t`. Both envelopes use the formant shifter's peak envelope (about 150 Hz), the gain is capped at 16, and a silent own-envelope gives a gain of 1. Unlike the cross-synthesis row above, which makes the side input the carrier, the main input stays the carrier, so 0 is the main input as in every other mode. A vowel with a 1 kHz resonance takes on the side input's 1.875 kHz resonance at amount 1, with no energy between its harmonics.

**Partial** (`SpectralPartials`). Peaks within 26 dB (5%) of the frame's loudest bin are kept. The threshold sits above the Hann window's −31 dB sidelobes, so a sidelobe is never matched as a partial. Each peak is centred by parabolic interpolation of its log levels (`peakOffset`, `logLevel`). Main and side peaks pair in frequency order, so harmonic k pairs with harmonic k. A pair glides in *log* frequency and log level (`partialMorph`). The geometric midpoint between two pitches is the musical one (220 → 330 Hz at 0.5 is 269.4 Hz, the equal-tempered midpoint; linear Hz would give 275). An unpaired peak fades where it stands. Each glided peak's five-bin lobe is redrawn with the centre's accumulated synthesis phase, and each neighbour sits π further on (`lobePhase`), as a Hann-windowed sinusoid's bins do. Without that phase lock the output level fell to 0.32. With it, a unit fundamental comes out at 0.9997, and the 1/2 and 1/3 harmonics at 0.4996 and 0.333. Partial morphing is stateful because it carries synthesis phase, so a spectral series refuses it.

Tests (`wave_journeys.ospml`): Blend at five amounts. Envelope at three amounts, with both resonances checked. Partial over ten glides: rising, falling, fifths, an octave and amounts from 0 to 1. Each harmonic k = 1–3 must land at k × the glide with level 1/k within 20%, and each source pitch must sit 30 dB below it.

### Validation

The acceptance test renders at 48 kHz, size 4,096 and hop 1,024, and measures from hop 8, past the 4,095-frame latency and one full window.

| Test | Acceptance |
| --- | --- |
| Steadiness: amount held at 0.5 on 220 Hz and 330 Hz six-harmonic tones in every mode, and on a 500 Hz sine against one 20 dB quieter in Blend | every hop's rms within 0.5 dB of the mean |
| Automation: amount ramps 0 → 1 over 0.5 s, in Blend and Partial with a 20 dB level step, in Envelope on the harmonic tones, and in Blend on a 500 Hz sine against itself 90° and 160° out of phase | no hop-to-hop step more than 2 dB from the ramp's mean step; the total change within 1 dB of the level step |
| Partial orphans: 220 Hz against 277 Hz at amount 0.25, with six main and three side harmonics, then three main and six side | the three pairs at k × the geometric glide within 20%; each unmatched harmonic at 0.75 (main) or 0.25 (side) of its level within 1 dB |

### Failure modes

- **Floor ghosting** (Blend, Partial amplitudes): a partial blended with silence leaves a −floor/2 dB image (−60 dB at 0.5). Keep the floor at −120 dB and never raise true silence above it; the bound is measured, not hidden.
- **Envelope radius bias** (Envelope): fundamentals above ≈150 Hz, or partials spaced wider than the radius, collapse the peak envelope onto the partial peaks, and Envelope mode degenerates toward Blend. Cepstral or true-envelope smoothing (Oppenheim 1969; Röbel 2005) is the upgrade at FFT cost.
- **Match churn** (Partial): inharmonic or noisy spectra give different order-based pairings each frame → warble. No cross-frame tracking in v1; MQ-style tracking is the literature fix. Peak-count and magnitude thresholds bound the damage.
- **Transients and noise** (Partial): matched peaks cannot represent attacks or breathiness (the SMS residual; Verma and Meng), so percussive material smears over the window; Blend is the fallback mode.
- **Mid-amount phase incoherence** (Blend): bins inherited from one input carry a phase turned toward the other's, so partial cancellation can occur; identity locking mitigates it within one peak, not across inputs.
- **Exact antiphase** (Blend): a bin whose two inputs are exactly π apart has no shorter arc, so its turn can flip direction between frames and a sweep dips there (4 dB on a sine against its own inverse). Any other offset turns smoothly: the hard switch at 0.5 it replaced dipped 2.4 dB at 90° and 8 dB at 180°, and the crossfade keeps 90° and 160° within 0.6 dB.
- **Overlap-add inconsistency under fast automation** (all modes): frame-to-frame changes make the modified STFT inconsistent (Griffin and Lim 1984); bound amount sweeps to ≲ one per window.

### References

Bibliographic records; links only where a stable public source is known. Entries without links were cited from the bibliographic record and not re-verified online.

- Flanagan, J. L. and Golden, R. M., *Phase Vocoder*, Bell System Technical Journal 45(9), 1966.
- Dolson, M., *The Phase Vocoder: A Tutorial*, Computer Music Journal 10(4), 1986.
- Puckette, M., *Phase-Locked Vocoder*, ICMC 1995; and the author's [book](https://msp.ucsd.edu/techniques.htm) (2007).
- Laroche, J. and Dolson, M., *New Phase-Vocoder Techniques for Pitch-Shifting, Harmonizing and Other Exotic Effects*, IEEE WASPAA 1999.
- Allen, J. B. and Rabiner, L. R., *A Unified Approach to Short-Time Fourier Analysis and Synthesis*, Proceedings of the IEEE 65(11), 1977.
- Griffin, D. W. and Lim, J. S., *Signal Estimation from Modified Short-Time Fourier Transform*, IEEE TASSP 32(2), 1984.
- Dudley, H., *The Vocoder*, Bell Laboratories Record 17, 1939 (*pages unverified*).
- Oppenheim, A. V. and Schafer, R. W., *Homomorphic Analysis of Speech*, IEEE Transactions on Audio and Electroacoustics AU-16(2), 1968; Oppenheim, *Speech Analysis–Synthesis System Based on Homomorphic Filtering*, JASA 45(2), 1969.
- Markel, J. D. and Gray, A. H., *Linear Prediction of Speech*, Springer, 1976.
- Moorer, J. A., *The Use of the Phase Vocoder in Computer Music Applications*, JAES 26(1/2), 1978.
- McAulay, R. J. and Quatieri, T. F., *Speech Analysis/Synthesis Based on a Sinusoidal Representation*, IEEE TASSP 34(4), 1986.
- Serra, X., *A System for Sound Analysis/Transformation/Synthesis based on a Deterministic plus Stochastic Decomposition*, PhD thesis, Stanford, 1989; Serra, X. and Smith, J. O., *Spectral Modeling Synthesis*, Computer Music Journal 14(4), 1990 ([MTG record](https://mtg.upf.edu/node/251), [SMS tools](https://www.upf.edu/web/mtg/sms-tools)).
- Tellman, E., Haken, L. and Holloway, B., *Timbre Morphing of Sounds with Unequal Numbers of Features*, JAES 43(9), 678–689, 1995 ([AES E-Library](https://www.aes.org/e-lib/browse.cfm?elib=7935)).
- Slaney, M., Covell, M. and Buckhet, B., *Automatic Audio Morphing*, IEEE ICASSP 1996 (*record only*).
- Bonada, J., Loscos, A., Cano, P., Serra, X. and de Boer, M., *Singing Voice Morphing Based on Spectral Synthesis Techniques*, ICMC 2001 (*unverified*).
- Röbel, A., *Efficient Spectral Envelope Estimation and its Application to Pitch Shifting and Envelope Preservation*, DAFx 2005 (*unverified*).
- Verma, T. S. and Meng, T. H. Y., *Transient Modeling Synthesis: A Flexible Analysis/Synthesis Tool for Transient Signals*, ICMC 2000 (*unverified*).

## Pluggable audio processing and analog summing [SYNTH-ARRANGEMENT-EFFECTS]

Arrangement stems and mix buses may pass through pluggable processing stages such as `AnalogSumming`: per-channel and bus odd soft saturation (`tanh(drive * x) / drive`), band-limiting filters, channel-count-scaled seeded thermal noise, gain tolerance, inter-channel crosstalk, supply-rail limiting and slew limiting. With every drive, noise, crosstalk and tolerance parameter at zero, summing collapses to the bit-exact plain sum.
