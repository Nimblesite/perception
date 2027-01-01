# Every synth module, sourced and proven [SYNTH-MODULES]

Every module must have all six of these. It is done, and its row ticked ✅, only when it has them all.

| Part | What done means |
|---|---|
| **Spec ID** | Its own ID, `SYNTH-MODULES-<NAME>`, with a section in [its family's file](../../specs/synth/modules/README.md). The code, proof and tests cite it. The website does not |
| **Papers** | The URL of the paper its maths comes from, with section and equation, in the spec, the module's doc comment and the website page. Our own inventions say so |
| **Website page** | A page of its own in the [module reference](https://perceptionsynth.studio/learn/modules/), listing its papers |
| **Definition** | The maths is the code (Osprey first) or generates it (Lean second) [SYNTH-DSP-PROOFS-RULES] |
| **Proof** | A theorem about that definition, for every input, that Mutant Kit calls REAL |
| **Tests** | A test that names the module and its spec ID |

## Where it stands on 1 January 2027

161 Osprey modules and 16 Lean formula files. **None is done.** The table below was counted before the check in `make lint` found GrainCapture, PitchMarks, Graphs, FitReports and Timelines.

| Part | Have it | Partly | Missing |
|---|---|---|---|
| Own spec ID | 0 | 156 share a general ID, such as `SYNTH-DSP`, or have none | |
| Paper link in the code | 49 | 10 link only papers for formulas they borrow | 97 |
| Paper link on the website | 0 | | 156 |
| Website page | 0 list their papers | 78 have a card | 78 |
| Definition | 156: the Osprey is the code | | |
| Proof of its own code | 32 | 70 only call proven formulas | 54 |
| Tests | 0 cite their own ID | 133 are named in a test | 23 are named in none |

- ✅ means it is there, 🟡 partly, ☐ missing. A ✅ proof may cover only one function, or hold in exact arithmetic only.
- "Named in no test" means no test calls the module directly. Another module's test may still run it.
- **The papers below are where to look, not proof that the code follows them.** Each publication was found in a catalogue, on its publisher's site or in our specs. The equations have not been compared with our code. What each module was first built from, by chat and commit, is in [origins.md](../../specs/synth/origins.md) [SYNTH-RESEARCH-ORIGINS]. The vocoder has no source there. The 44 December modules were written from a model's memory, with no paper opened, so check those formulas hardest.

## First: make it stick

- [x] [docs/specs/synth/modules](../../specs/synth/modules/README.md): one section per module, in its family's file, with its ID, papers with equations, definition, theorem and test. It is the only list; the website reads the papers from it.
- [x] `scripts/module-specs.mjs`, run by `make lint`, fails when a module lacks any part. Modules still open here are its only exceptions. `scripts/modules-open` holds their number and only goes down.
- [x] The website build fails when a module that is done here has no page, or its page has no papers and does not say it is our own.
- [x] Each module's card shows its papers under the formula.
- [x] A Learn page for the engine modules, apart from the modules musicians use.
- [x] The IDs that no spec defined are defined in [the family files](../../specs/synth/modules/README.md).

## For each module

1. Open the paper. Find the equation and compare it with the code. If they differ, one is wrong: find out which and fix it, test first.
2. If the paper is not the source, find the right one, or write "our own design".
3. Write its spec section, then cite the ID in the code, proof and tests.
4. Prove it: on the Osprey, or move the formula to a `.lean` file that generates it. Run `make _generated-proofs` or `make _synth-proofs`, then `make _proof-mutants`.
5. Add its page and papers to the website. Tick the row and commit.

**Order:** Vocoders first, because its header is wrong. Then the sound-making modules with no paper link, then the rest of those, then the engine.

## The modules

### Oscillators and instruments (16)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | AcidSynths | ✅ | 🟡 AcidSynths | 🟡 | 🟡 | [Välimäki 2012], [Zavalishin 2020], [Giannoulis 2012] | Prove the cutoff sweep and accent stay in range. Accent and overdrive amounts are our own |
| ☐ | DrumSynths | ☐ | 🟡 DrumInstrument | 🟡 | 🟡 | [Werner 2014], [Werner cymbal 2014] | Prove the pitch drop and decay. No source yet for the snare. The page is DrumInstrument, which shows the kick alone |
| ☐ | FmSynths | ✅ | 🟡 FmSynths | ☐ | 🟡 | [Chowning 1973] | Prove the averaged feedback is bounded. Find a source for the eight routings |
| ✅ | Oscillators | ✅ | ✅ Oscillator | ✅ | ✅ | [Puckette periodic], [Välimäki 2012] | Done: its corrections are the two papers’ tables, proven |
| ☐ | SuperOscillators | ✅ | 🟡 SuperOscillators | 🟡 | 🟡 | [Välimäki 2012], [RP-036], [Puckette superposing] | Prove the detune spread is symmetric. Szabó, How to Emulate the Super Saw (KTH, 2010): find a working copy |
| ✅ | PartialBanks | ✅ | ✅ Additive | ✅ | ✅ | [Puckette superposing], [Fletcher 1962] | Done: every gain proven. No partial sounds from 0.45 of the rate up |
| ✅ | PhaseMath | ✅ | ✅ PhaseMath | ✅ | ✅ | [Smart 2025] | Done: every equation named and proven, 100% Mutant Kit |
| ✅ | PhaseOperators | ✅ | ✅ PhaseOperator | ✅ | ✅ | [Smart 2025], [Chowning 1973] | Done: its shapes are equations (6), (7) and (9), proven; sync, feedback and pitch tested |
| ✅ | Waves | ✅ | ✅ Waves | ✅ | ✅ | [Välimäki 2012] | Done: 13 theorems, 100% Mutant Kit. Found and fixed a pulse that jumped to 2 at its falling edge |
| ✅ | Performance | ✅ | ✅ Performance | ✅ | ✅ | [Puckette periodic] | Done: our own design, proven never louder than 1 |
| ✅ | TableMath | ✅ | ✅ TableMath | ✅ | ✅ | [Puckette wavetable], [Fletcher 1962] | Done: 12 theorems, 100% Mutant Kit. Equation (1) checked against the paper and its Table III |
| ✅ | Wavetables | ✅ | ✅ Wavetable | ✅ | ✅ | [Puckette wavetable] | Done: every level it may pick stays below 0.45 of the rate, proven |
| ☐ | StringVoices | ☐ | 🟡 StringVoices | ☐ | 🟡 | [Karplus 1983], [Jaffe 1983] | Voice stealing is our own: prove it never drops the newest note |
| ☐ | PolyVoices | 🟡 | 🟡 PolyVoices | 🟡 | 🟡 | [MIDI 1.0] | Voice stealing is our own: prove the voice count never passes the limit |
| ☐ | MidiOscillators | ☐ | 🟡 MidiOscillator | ☐ | 🟡 | [MIDI 1.0], [Välimäki 2012] | Prove an unrelated note-off changes nothing |
| ☐ | MicrotonalTunings | ☐ | 🟡 MicrotonalTunings | ☐ | 🟡 | [Scala], [Mathews 1988] | Prove equal divisions multiply to the octave |

### Granular (11)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | GrainMath | ✅ | ☐ | ✅ | 🟡 | [Roads 1978], [RP-036] | Cite the papers by equation |
| ☐ | GrainWindows | ✅ | ☐ | ✅ | 🟡 | [Harris 1978] | Cite Harris for Hann, and say the ASR window is our own |
| ☐ | GrainDistributions | ☐ | ☐ | 🟡 | 🟡 | [Park 1988], [Truax 1988] | Prove every draw stays in its bounds |
| ☐ | GrainSpreads | ☐ | ☐ | 🟡 | 🟡 | [Truax 1988] | Prove the clipped width |
| ☐ | GrainScheduler | ☐ | ☐ | ☐ | 🟡 | [Roads 1978], [Truax 1988] | Prove onsets only move forward |
| ☐ | PitchMarks | ☐ | ☐ | ☐ | 🟡 | None yet | Find a source for zero-crossing pitch marks |
| ☐ | GrainTimings | ☐ | ☐ | ☐ | 🟡 | [Truax 1988] | Find a source for the capped exponential interval |
| ☐ | Grains | ☐ | ☐ | 🟡 | 🟡 | [Gabor 1947], [Roads 1978] | Prove the grain count never passes capacity |
| ☐ | GrainClouds | ☐ | 🟡 GrainCloud | ☐ | 🟡 | [Roads 1978], [Truax 1988] | Prove the cloud is its scheduler feeding its grains |
| ☐ | GrainCapture | ☐ | ☐ | 🟡 | 🟡 | None: our own | Its proofs are on the compiled code. Move them where Mutant Kit judges them |
| ☐ | GranularDelays | ☐ | 🟡 GranularDelays | 🟡 | 🟡 | [Truax 1988], [Harris 1978] | Prove the four overlapped windows sum to a constant |

### Spectral and analysis (14)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | Ffts | ✅ | ☐ | ✅ | 🟡 | [Cooley 1965] | Prove the whole transform, not one butterfly |
| ☐ | SpectralMath | ✅ | ☐ | ✅ | 🟡 | [Allen 1977], [Harris 1978] | Cite the equations |
| ☐ | SpectralStreams | ✅ | 🟡 Spectral | ✅ | 🟡 | [Allen 1977] | Prove unchanged frames come back, edges included |
| ☐ | SpectralFrames | ✅ | ☐ | 🟡 | 🟡 | [Allen 1977] | Find a source for smear and freeze, or say they are our own |
| ☐ | SpectralPeaks | ✅ | 🟡 PitchShifter | ✅ | ☐ | [Laroche 1999] | Prove a peak moves with its neighbours unchanged |
| ☐ | SpectralPartials | ✅ | ☐ | 🟡 | ☐ | [Serra 1990] | Tellman, Haken and Holloway (1995) needs a URL. Prove the ends of the morph |
| ✅ | Vocoders | ✅ | ✅ Vocoders | ✅ | ✅ | [Dudley 1940], [Cookbook], [Giannoulis 2012] | Done: `VocoderMath` proven REAL (100% Mutant Kit) for band spacing, formant shift, band sum and rectification; header fixed |
| ☐ | AutoTune | ☐ | 🟡 AutoTune | 🟡 | 🟡 | [YIN 2002], [Laroche 1999] | Prove the correction lands on the scale |
| ☐ | PitchTrackers | ✅ | 🟡 PitchTrackers | 🟡 | 🟡 | [YIN 2002] | Prove the normalised difference, equation (8) |
| ☐ | TempoKey | ✅ | ☐ | 🟡 | 🟡 | [Krumhansl 1982], [Ellis 2007] | Add a tempo source. Check the key profiles against the paper |
| ☐ | BeatSlicers | ☐ | 🟡 BeatSlicers | ✅ | 🟡 | [Bello 2005] | Cite the detection function used |
| ☐ | Spectra | ☐ | 🟡 Spectra | 🟡 | 🟡 | [Welch 1967], [Harris 1978] | Prove the bands add up to the whole spectrum |
| ☐ | Loudness | ✅ | 🟡 Loudness | 🟡 | 🟡 | [BS.1770], [EBU 3341] | Prove the gating steps. The correlation meter has no source |
| ☐ | MixAnalysis | ✅ | 🟡 MixAnalysis | 🟡 | 🟡 | [BS.1770], [Zwicker 1961] | Genre targets have no paper: say where each number came from |

### Physical models (13)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | Allpasses | ✅ | 🟡 Allpass | ✅ | ☐ | [Jaffe 1983], [Regalia 1988] | Add a test that names it |
| ☐ | BowedStrings | ✅ | 🟡 BowedStrings | 🟡 | ☐ | [McIntyre 1983], [Smith bowed string] | Prove the bow junction. Add a test |
| ☐ | DelayLines | ✅ | 🟡 FractionalDelay | ✅ | 🟡 | [Laakso 1996] | The page is FractionalDelay. Add Laakso |
| ☐ | Exciters | ✅ | 🟡 Exciter | ☐ | ☐ | [Park 1988] | Prove the repeat interval. Add a test |
| ☐ | LossFilters | ✅ | 🟡 LossFilter | 🟡 | ☐ | [Smith loss] | Add a test |
| ☐ | Meshes | ✅ | 🟡 Meshes | ☐ | 🟡 | [CFL 1928], [Bilbao NSS] | Prove the energy never grows when λ ≤ 1/√2 |
| ☐ | ModalBanks | ☐ | 🟡 ModalBank | 🟡 | 🟡 | [Rader 1967], [Bilbao NSS] | Find a source for each ratio table (bar, membrane, bell) |
| ☐ | PhysicalMath | ✅ | ☐ | ✅ | 🟡 | [Jaffe 1983], [Smith loss], [Bilbao NSS] | Replace the unlinked books named in the header |
| ☐ | Resonators | ✅ | 🟡 Resonator | 🟡 | ☐ | [Rader 1967] | Prove the 60 dB decay time. Add a test |
| ☐ | StrikeCombs | ✅ | 🟡 StrikeComb | 🟡 | ☐ | [Smith pick] | Prove the nulls on the module itself. Add a test |
| ☐ | Waveguides | ✅ | 🟡 Waveguide | 🟡 | ☐ | [Karplus 1983], [Smith strings] | Prove loop delay equals the pitch. Add a test |
| ☐ | CombFilters | ✅ | 🟡 CombFilters | 🟡 | 🟡 | [Karplus 1983], [Laakso 1996] | Prove the loop cannot grow |
| ☐ | Interpolation | ✅ | ☐ | ✅ | 🟡 | [Smith interpolation] | Nothing but its own ID and page |

### Filters and EQ (9)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ✅ | Filters | ✅ | ✅ Filter | ✅ | ✅ | [Zavalishin 2020] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | LadderFilters | ✅ | ✅ LadderFilters | ✅ | ✅ | [Zavalishin 2020] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | FormantFilters | ✅ | ✅ FormantFilters | ✅ | ✅ | [Peterson 1952], [Cookbook] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | EqMath | ✅ | ✅ | ✅ | ✅ | [Cookbook] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | Equalisers | ✅ | ✅ Equalisers | ✅ | ✅ | [Cookbook] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | StereoEqs | ✅ | ✅ StereoEqs | ✅ | ✅ | [Blumlein 1933], [Cookbook] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | DynamicEqs | ✅ | ✅ DynamicEqs | ✅ | ✅ | [Cookbook], [Giannoulis 2012] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | LinearPhaseEqs | ✅ | ✅ LinearPhaseEqs | ✅ | ✅ | [Harris 1978], [Stockham 1966] | Done: [its section](../../specs/synth/modules/filters.md) |
| ✅ | Crossovers | ✅ | ✅ Crossovers | ✅ | ✅ | [Linkwitz 1976], [Cookbook] | Done: [its section](../../specs/synth/modules/filters.md) |

### Distortion and modulation effects (12)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ✅ | NonlinearMath | ✅ | ✅ Shaper | ✅ | ✅ | [Parker 2016], [Harris 1978], [Smith DC] | Done: `DistortionMath.blackmanSymmetricAndEndpoints` + `halfbandCentreAndEven` proven REAL (100% Mutant Kit); verified DAFx-16 Brno PDF |
| ✅ | Waveshapers | ✅ | ✅ Shaper | ✅ | ✅ | [Parker 2016], [Smith DC] | Done: `DistortionMath.adaaExact` proven REAL (100% Mutant Kit); verified DAFx-16 Brno PDF |
| ✅ | Wavefolders | ✅ | ✅ Wavefolders | ✅ | ✅ | [Giannoulis 2012], [Zavalishin 2020], [Smith DC] | Done: `DistortionMath.lpgGateBounds` proven REAL; sine fold documented as our own design |
| ✅ | BitCrushers | ✅ | ✅ BitCrushers | ✅ | ✅ | [Widrow 1996], [Wannamaker 2000], [Smith DC] | Done: `DistortionMath.sampleHoldLatch` + `biasedSaturateZeroAndBounded` proven REAL; ZOH and asymmetric tanh tube documented as our own |
| ✅ | Oversamplers | ✅ | ✅ Oversamplers | ✅ | ✅ | [Kahles 2019], [Harris 1978] | Done: `DistortionMath.blackmanSymmetricAndEndpoints` + `halfbandCentreAndEven` proven REAL; direct E2E test added |
| ✅ | ModDelays | ✅ | ✅ ModDelays | ✅ | ✅ | [Dattorro 1997], [Laakso 1996], [Smith one-pole] | Done: `DistortionMath.chorusFeedbackContracts` proven REAL (100% Mutant Kit) |
| ✅ | Phasers | ✅ | ✅ Phasers | ✅ | ✅ | [Regalia 1988], [Smith phasing] | Done: `DistortionMath.phaserFeedbackStable` proven REAL (100% Mutant Kit) |
| ✅ | RingModulators | ✅ | ✅ RingModulators | ✅ | ✅ | [Puckette periodic], [Weaver 1956], [Niemitalo] | Done: `DistortionMath.ringModSidebands` proven REAL; Puckette §5.2 cited for ring mod and tremolo |
| ✅ | Shifters | ✅ | ✅ Shifter | ✅ | ✅ | [Puckette periodic], [Weaver 1956], [Niemitalo] | Done: `DistortionMath.ringModSidebands` proven REAL; coefficients verified numerically and comment corrected; direct test added |
| ✅ | RotarySpeakers | ✅ | ✅ RotarySpeakers | ✅ | ✅ | [Smith 2002], [Cookbook], [Giannoulis 2012] | Done: `Glides.towardSettles` + `DistortionMath.rotorDriveBounded` proven REAL (100% Mutant Kit) |
| ✅ | TapeMachines | ✅ | ✅ TapeMachines | ✅ | ✅ | [Cookbook], [Smith one-pole], [Smith DC] | Done: `DistortionMath.biasedSaturateZeroAndBounded` proven REAL; simplified 1-pole HF rolloff, tanh flux and wow/flutter documented as our own |
| ✅ | AnalogSumming | ✅ | ✅ AnalogSumming | ✅ | ✅ | [Smith DC], [Smith one-pole] | Done: `DistortionMath.transparentConsoleIdentity` proven REAL; noise, tolerance, crosstalk and slew documented as our own |

### Reverb (6)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | Diffusers | ✅ | 🟡 Diffusers | 🟡 | ☐ | [Schroeder 1961] | Add a test |
| ☐ | FeedbackMatrices | ✅ | ☐ | 🟡 | ☐ | [Householder], [Jot 1991] | Add a test |
| ☐ | Reverbs | ✅ | 🟡 Reverb | 🟡 | 🟡 | [Jot 1991], [Householder] | Prove the decay time of each line |
| ☐ | ShimmerReverbs | ✅ | 🟡 ShimmerReverbs | 🟡 | 🟡 | [Jot 1991], [Householder], [Harris 1978] | Prove the pitch shift inside the loop cannot make it grow |
| ☐ | SpringReverbs | 🟡 | 🟡 SpringReverbs | 🟡 | 🟡 | [Abel 2006], [Bilbao 2010], [Schroeder 1961] | The drip and the 11.3 and 14.9 ms delays need a source |
| ☐ | Convolvers | 🟡 | 🟡 Convolvers | 🟡 | 🟡 | [Stockham 1966], [Gardner 1995] | Prove the partitions sum to the direct convolution |

### Dynamics, mixing and mastering (10)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | DynamicsMath | ✅ | ☐ | ✅ | 🟡 | [Giannoulis 2012] | Name the equation beside each curve |
| ☐ | Compressors | ✅ | 🟡 Compressors | 🟡 | 🟡 | [Giannoulis 2012] | Prove the linked channels share one gain |
| ☐ | Limiters | ✅ | 🟡 Limiters | 🟡 | 🟡 | [Giannoulis 2012], [BS.1770] | Prove no output sample passes the ceiling |
| ☐ | Multibands | ☐ | 🟡 Multibands | ☐ | 🟡 | [Linkwitz 1976], [Giannoulis 2012] | Prove that idle bands add back to the input |
| ☐ | DeEssers | ☐ | 🟡 DeEssers | 🟡 | 🟡 | [Linkwitz 1976], [Giannoulis 2012] | Prove the cut never passes its range |
| ☐ | Gates | ☐ | 🟡 Gates | 🟡 | 🟡 | [Giannoulis 2012] | Hysteresis and hold need a source. Prove the gate never chatters inside the hysteresis |
| ☐ | TransientShapers | ☐ | 🟡 TransientShapers | 🟡 | 🟡 | [Giannoulis 2012] | No paper found for the two-envelope design: search AES and the SPL patents |
| ☐ | Channels | ☐ | ☐ | 🟡 | 🟡 | [Blumlein 1933], [RP-036] | Add the patent URL |
| ☐ | StereoImagers | ☐ | 🟡 StereoImagers | ✅ | 🟡 | [Blumlein 1933], [RP-036], [Linkwitz 1976] | Add the patent URL |
| ☐ | MasteringChains | ✅ | 🟡 MasteringChains | 🟡 | 🟡 | [BS.1770] | Cite the modules it chains |

### Modulators, MIDI and sequencing (16)

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ✅ | Envelopes | ✅ | ✅ Envelopes | ✅ | ✅ | [Puckette envelopes] | Done: `ModulatorMath.envelopeNeverJumps` proven REAL (100% Mutant Kit) |
| ✅ | EnvelopeModules | ✅ | ✅ EnvelopeModules | ✅ | ✅ | [Puckette envelopes] | Done: `ModulatorMath.velocityWeightUnit` proven REAL (100% Mutant Kit) |
| ✅ | MultiEnvelopes | ✅ | ✅ MultiEnvelopes | ✅ | ✅ | [Puckette envelopes] | Done: `ModulatorMath.multiEnvelopeCurveUnit` proven REAL; `t^(4^c)` curve documented as our own |
| ✅ | EnvelopeFollowers | ✅ | ✅ EnvelopeFollowers | ✅ | ✅ | [Giannoulis 2012] | Done: `ModulatorMath.followerUnitBounded` proven REAL (100% Mutant Kit) |
| ✅ | LfoShapes | ✅ | ✅ Lfo | ✅ | ✅ | [Park 1988], [Puckette periodic] | Done: `ModulatorMath.lfoShapesUnit` proven REAL (100% Mutant Kit) |
| ✅ | Smoothers | ✅ | ✅ Smoother | ✅ | ✅ | [Smith one-pole] | Done: `ModulatorMath.smootherDecayRate` proven REAL (100% Mutant Kit) |
| ✅ | StepSequencers | ✅ | ✅ StepSequencers | ✅ | ✅ | [Giannoulis 2012] | Done: `ModulatorMath.stepSequencerZeroDrift` proven REAL (100% Mutant Kit) |
| ✅ | Arpeggiators | ✅ | ✅ Arpeggiators | ✅ | ✅ | [MIDI 1.0] | Done: `ModulatorMath.arpZeroDrift` proven REAL (100% Mutant Kit) |
| ✅ | ChordEngines | ✅ | ✅ ChordEngines | ✅ | ✅ | [Tymoczko 2006] | Done: `ModulatorMath.minimumMotionAndMonotoneFit` proven REAL (100% Mutant Kit) |
| ✅ | EuclideanRhythms | ✅ | ✅ EuclideanRhythms | ✅ | ✅ | [Toussaint 2005] | Done: `ModulatorMath.bjorklundConservesHitsAndGrooveZeroDrift` proven REAL (100% Mutant Kit) |
| ✅ | MidiClocks | ✅ | ✅ MidiClocks | ✅ | ✅ | [MIDI 1.0] | Done: `ModulatorMath.midiClock24PpqnZeroDrift` proven REAL; PLL gain documented as our own |
| ✅ | Macros | ✅ | ✅ Macros | ✅ | ✅ | None: our own | Done: `ModulatorMath.multiEnvelopeCurveUnit` proven REAL; power curves documented as our own |
| ✅ | Modulations | ✅ | ✅ Modulations | ✅ | ✅ | None: our own | Done: `ModulatorMath.modulationClamped` proven REAL; direct E2E test added |
| ✅ | Formulas | ✅ | ✅ FormulaNotes | ✅ | ✅ | None: our own | Done: `ModulatorMath.flooredModInRange` proven REAL; recursive-descent parser (not Pratt) documented as our own |
| ✅ | FitMath | ✅ | ✅ FitMath | ✅ | ✅ | [Beyer 2002], [Park 1988] | Done: `ModulatorMath.evolutionStepAdapt` proven REAL; per-step `*1.5`/`*0.82` variant documented against Schwefel |
| ✅ | Fitting | ✅ | ✅ Fitting | ✅ | ✅ | [Beyer 2002] | Done: `ModulatorMath.minimumMotionAndMonotoneFit` proven REAL (100% Mutant Kit) |

### The engine (54)

Mostly graph, storage and messages. Where there is no published maths, the spec section says "no maths: our own design".

| Done | Module | Paper in code | Page | Proof | Tests | Papers to cite | Left to do |
|---|---|---|---|---|---|---|---|
| ☐ | Activities | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | BlockInstrumentKernels | 🟡 | ☐ | 🟡 | 🟡 | [Householder], [Schroeder 1961], [Smith bowed string] | Prove each kernel equals its module, one sample at a time |
| ☐ | BlockKernels | ☐ | ☐ | 🟡 | 🟡 | [Zavalishin 2020], [Rader 1967], [Smith loss] | Prove each kernel equals its module, one sample at a time |
| ☐ | BlockRenderer | ☐ | ☐ | 🟡 | 🟡 | [Puckette periodic] | Prove the closed-form phase equals adding step by step |
| ☐ | BlockTableKernels | ☐ | ☐ | 🟡 | ☐ | [Puckette wavetable] | Prove it reads the same table as `Wavetables`. Add a test |
| ☐ | ClipInputs | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | ClipKernels | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | ClipLayouts | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Commands | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Components | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Descriptors | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | EffectKernels | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Faults | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | FitReports | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | GpuLaunch | ☐ | ☐ | ☐ | 🟡 | None: our own | Find a source for the float32 sine and cosine, and prove their error bound |
| ☐ | GrainGraph | ☐ | ☐ | ☐ | 🟡 | None: our own | Another agent is editing it now |
| ☐ | GraphClips | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | GraphLoops | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | GraphRebase | ☐ | ☐ | ☐ | 🟡 | None: our own | Another agent is editing it now |
| ☐ | GraphSweeps | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Graphs | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove the order puts every module after what feeds it |
| ☐ | HostModulation | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | HostPackets | ☐ | ☐ | ☐ | 🟡 | [IEEE 754] | Prove decode undoes encode |
| ☐ | HostResponses | ☐ | ☐ | ✅ | 🟡 | [IEEE 754] | Only the paper link, ID and page |
| ☐ | Hosted | ☐ | ☐ | ✅ | 🟡 | None: our own | Only its ID and page |
| ☐ | Kinds | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Lifecycles | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | MidiClips | ☐ | ☐ | ☐ | 🟡 | [MIDI 1.0] | Prove events stay in order |
| ☐ | ModuleSwitches | ☐ | ☐ | 🟡 | ☐ | None: our own | Prove its main rule for every input. Add a test |
| ☐ | Observations | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | OperatorKernels | ☐ | ☐ | ☐ | ☐ | None: our own | Prove its main rule for every input. Add a test |
| ☐ | OscInputs | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Outcomes | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Parameters | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Patches | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | PcmWords | ☐ | ☐ | ☐ | 🟡 | [IEEE 754] | Prove decode undoes encode |
| ☐ | PhysicalKernels | ☐ | ☐ | ☐ | ☐ | None: our own | Prove its main rule for every input. Add a test |
| ☐ | Ranges | ☐ | ☐ | ✅ | 🟡 | None: our own | Only its ID and page |
| ☐ | RenderInputs | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | RenderKernels | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Renderer | ☐ | ☐ | ✅ | 🟡 | None: our own | Extend the proof past `sooner`: any block split gives the same sound |
| ☐ | Repatch | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Resources | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | SampleResources | ☐ | ☐ | 🟡 | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Seek | ☐ | ☐ | 🟡 | ☐ | None: our own | Prove its main rule for every input. Add a test |
| ☐ | Sequences | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | SnapshotSlots | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | SpectralKernels | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | TableKernels | ☐ | ☐ | ☐ | ☐ | None: our own | Prove its main rule for every input. Add a test |
| ☐ | Timelines | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove its main rule for every input |
| ☐ | Timings | ☐ | ☐ | ☐ | 🟡 | None: our own | Prove declared latency equals the real delay |
| ☐ | WaveFiles | ☐ | ☐ | ☐ | 🟡 | [WAVE], [IEEE 754] | Prove the header sizes |
| ☐ | WaveImport | ☐ | ☐ | ☐ | 🟡 | [WAVE] | Prove a bad file is always refused |
| ☐ | WaveMath | ☐ | ☐ | ✅ | 🟡 | [WAVE], [RP-036] | Only the paper link, ID and page |

### Lean formula files (16)

These generate Osprey and have theorems. Each still needs its own ID, a test that cites it, and its papers on the pages of the modules that use it.

| Done | File | Paper link in the file | Proof | Papers |
|---|---|---|---|---|
| ✅ | AllpassStages | ✅ | ✅ | [Regalia 1988] |
| ☐ | ChirpStages | ☐ | ✅ | [Regalia 1988], [Schroeder 1961] |
| ☐ | CoupledModes | ☐ | ✅ | [Rader 1967] |
| ✅ | Crossfeeds | ✅ | ✅ | [Householder] |
| ✅ | DcBlockers | ✅ | ✅ | [Smith DC] |
| ☐ | Glides | ☐ | ✅ | [Giannoulis 2012] |
| ✅ | HilbertSections | ✅ | ✅ | [Regalia 1988], [Niemitalo] |
| ✅ | LadderStages | ✅ | ✅ | [Zavalishin 2020] |
| ☐ | LoopLosses | ✅ | ✅ | [Smith loss] |
| ☐ | OnsetShares | ☐ | ✅ | None found: our own |
| ✅ | Quantizers | ✅ | ✅ | [Widrow 1996], [Wannamaker 2000] |
| ☐ | Reflections | ✅ | ✅ | [Householder] |
| ✅ | Sidebands | ✅ | ✅ | [Weaver 1956] |
| ☐ | StereoField | ☐ | ✅ | [Blumlein 1933] |
| ☐ | UnisonGains | ☐ | ✅ | [RP-036], [Puckette superposing] |
| ✅ | VoiceMath | ✅ | ✅ | [Zavalishin 2020] |

[Dudley 1940]: https://archive.org/details/bstj19-4-495 "Dudley, The Carrier Nature of Speech, BSTJ 19(4), 495–515"
[Cookbook]: https://www.w3.org/TR/audio-eq-cookbook/ "Bristow-Johnson, Audio EQ Cookbook"
[Giannoulis 2012]: https://aes.org/publications/elibrary-page/?id=16354 "Giannoulis, Massberg and Reiss, Digital Dynamic Range Compressor Design, JAES 60(6)"
[Välimäki 2012]: https://doi.org/10.1121/1.3651227 "Välimäki, Pekonen and Nam, bandlimited classical waveforms, JASA 131(1), 974–986"
[Zavalishin 2020]: https://www.discodsp.net/VAFilterDesign_2.1.2.pdf "Zavalishin, The Art of VA Filter Design, revision 2.1.2"
[Regalia 1988]: https://doi.org/10.1109/5.3286 "Regalia, Mitra and Vaidyanathan, The Digital All-Pass Filter, Proc. IEEE 76(1), 19–37"
[Jaffe 1983]: https://doi.org/10.2307/3680063 "Jaffe and Smith, Extensions of the Karplus-Strong Plucked-String Algorithm, CMJ 7(2)"
[Karplus 1983]: https://doi.org/10.2307/3680062 "Karplus and Strong, Digital Synthesis of Plucked-String and Drum Timbres, CMJ 7(2)"
[Johnson 1928]: https://doi.org/10.1103/PhysRev.32.97 "Johnson, Thermal Agitation of Electricity in Conductors, Phys. Rev. 32, 97–109"
[YIN 2002]: https://doi.org/10.1121/1.1458024 "de Cheveigné and Kawahara, YIN, JASA 111(4), 1917–1930"
[Laroche 1999]: https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf "Laroche and Dolson, New Phase-Vocoder Techniques, WASPAA, 91–94"
[Bello 2005]: https://doi.org/10.1109/TSA.2005.851998 "Bello et al., A Tutorial on Onset Detection in Music Signals, IEEE TSAP 13(5), 1035–1047"
[Widrow 1996]: https://doi.org/10.1109/19.492748 "Widrow, Kollár and Liu, Statistical Theory of Quantization, IEEE TIM 45(2), 353–361"
[Wannamaker 2000]: https://doi.org/10.1109/78.823976 "Wannamaker, Lipshitz, Vanderkooy and Wright, A Theory of Nonsubtractive Dither, IEEE TSP 48(2), 499–516"
[McIntyre 1983]: https://doi.org/10.1121/1.390157 "McIntyre, Schumacher and Woodhouse, On the Oscillations of Musical Instruments, JASA 74(5), 1325–1345"
[Smith bowed string]: https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html "Smith, PASP, Digital Waveguide Bowed-String"
[Tymoczko 2006]: https://doi.org/10.1126/science.1126287 "Tymoczko, The Geometry of Musical Chords, Science 313, 72–74"
[Stockham 1966]: https://doi.org/10.1145/1464182.1464209 "Stockham, High-Speed Convolution and Correlation, AFIPS, 229"
[Gardner 1995]: https://www.aes.org/e-lib/browse.cfm?elib=7957 "Gardner, Efficient Convolution without Input-Output Delay, JAES 43(3), 127–136"
[Linkwitz 1976]: https://aes2.org/publications/elibrary-page/?id=2649 "Linkwitz, Active Crossover Networks for Noncoincident Drivers, JAES 24(1), 2–8"
[Laakso 1996]: https://doi.org/10.1109/79.482137 "Laakso, Välimäki, Karjalainen and Laine, Splitting the Unit Delay, IEEE SPM 13(1), 30–60"
[Schroeder 1961]: https://doi.org/10.1109/tau.1961.1166351 "Schroeder and Logan, 'Colorless' Artificial Reverberation, IRE Trans. Audio 9(6), 209–214"
[Werner 2014]: https://dafx14.fau.de/papers/dafx14_kurt_james_werner_a_physically_informed,_ci.pdf "Werner, Abel and Smith, Digital Model of the Roland TR-808 Bass Drum Circuit, DAFx-14"
[Werner cymbal 2014]: https://speech.di.uoa.gr/ICMC-SMC-2014/images/VOL_2/1453.pdf "Werner, Abel and Smith, The TR-808 Cymbal, ICMC-SMC 2014"
[Puckette envelopes]: https://msp.ucsd.edu/techniques/latest/book-html/node61.html "Puckette, Theory and Technique of Electronic Music, Continuous and discontinuous control changes"
[Puckette wavetable]: https://msp.ucsd.edu/techniques/latest/book-html/node27.html "Puckette, The Wavetable Oscillator"
[Puckette superposing]: https://msp.ucsd.edu/techniques/latest/book-html/node13.html "Puckette, Superposing Signals, §1.6"
[Puckette periodic]: https://msp.ucsd.edu/techniques/latest/book-html/node14.html "Puckette, Periodic Signals"
[Toussaint 2005]: http://cgm.cs.mcgill.ca/~godfried/publications/banff.pdf "Toussaint, The Euclidean Algorithm Generates Traditional Musical Rhythms"
[Park 1988]: https://doi.org/10.1145/63039.63042 "Park and Miller, Random Number Generators: Good Ones Are Hard to Find, CACM 31(10), 1192–1201"
[Cooley 1965]: https://doi.org/10.1090/S0025-5718-1965-0178586-1 "Cooley and Tukey, Machine Calculation of Complex Fourier Series, Math. Comp. 19(90), 297–301"
[Beyer 2002]: https://doi.org/10.1023/A:1015059928466 "Beyer and Schwefel, Evolution Strategies, Natural Computing 1(1), 3–52"
[Chowning 1973]: https://aes.org/publications/elibrary-page/?id=1954 "Chowning, Synthesis of Complex Audio Spectra by Frequency Modulation, JAES 21(7), 526–534"
[Peterson 1952]: https://doi.org/10.1121/1.1906875 "Peterson and Barney, Control Methods Used in a Study of the Vowels, JASA 24(2), 175–184"
[Pratt 1973]: https://doi.org/10.1145/512927.512931 "Pratt, Top Down Operator Precedence, POPL, 41–51"
[Roads 1978]: https://doi.org/10.2307/3680222 "Roads, Automated Granular Synthesis of Sound, CMJ 2(2)"
[Truax 1988]: https://doi.org/10.2307/3679938 "Truax, Real-Time Granular Synthesis with a Digital Signal Processor, CMJ 12(2)"
[Gabor 1947]: https://doi.org/10.1038/159591a0 "Gabor, Acoustical Quanta and the Theory of Hearing, Nature 159, 591–594"
[RP-036]: https://midi.org/default-pan-formula "MIDI Association, RP-036 Default Pan Formula"
[MIDI 1.0]: https://midi.org/midi-1-0-detailed-specification "MIDI 1.0 Detailed Specification"
[BS.1770]: https://www.itu.int/rec/R-REC-BS.1770/en "ITU-R BS.1770, programme loudness and true peak"
[EBU 3341]: https://tech.ebu.ch/docs/tech/tech3341.pdf "EBU Tech 3341, loudness metering"
[Harris 1978]: https://doi.org/10.1109/PROC.1978.10837 "Harris, On the Use of Windows for Harmonic Analysis with the DFT, Proc. IEEE 66(1), 51–83"
[Welch 1967]: https://doi.org/10.1109/TAU.1967.1161901 "Welch, Use of FFT for the Estimation of Power Spectra, IEEE TAE 15(2), 70–73"
[CFL 1928]: https://doi.org/10.1007/BF01448839 "Courant, Friedrichs and Lewy, Math. Annalen 100, 32–74"
[Scala]: https://www.huygens-fokker.org/scala/scl_format.html "Scala scale file (.scl) format"
[Mathews 1988]: https://doi.org/10.1121/1.396622 "Mathews, Pierce, Reeves and Roberts, The Bohlen–Pierce Scale, JASA 84(4), 1214–1222"
[Zwicker 1961]: https://doi.org/10.1121/1.1908630 "Zwicker, Subdivision of the Audible Frequency Range into Critical Bands, JASA 33(2), 248"
[Dattorro 1997]: https://ccrma.stanford.edu/~dattorro/EffectDesignPart2.pdf "Dattorro, Effect Design, Part 2: Delay-Line Modulation and Chorus, JAES 45(10)"
[Rader 1967]: https://doi.org/10.1109/PROC.1967.5634 "Rader and Gold, Effects of Parameter Quantization on the Poles of a Digital Filter, Proc. IEEE 55(5), 688–689"
[Parker 2016]: https://www.dafx.de/paper-archive/2016/dafxpapers/20-DAFx-16_paper_41-PN.pdf "Parker, Zavalishin and Le Bivic, DAFx-16, §2"
[Kahles 2019]: https://doi.org/10.17743/jaes.2019.0012 "Kahles, Esqueda and Välimäki, Oversampling for Nonlinear Waveshaping, JAES 67(6), 440–449"
[Fletcher 1962]: https://doi.org/10.1121/1.1918192 "Fletcher, Blackham and Stratton, Quality of Piano Tones, JASA"
[IEEE 754]: https://doi.org/10.1109/IEEESTD.2019.8766229 "IEEE 754-2019"
[Smith phasing]: https://www.dsprelated.com/freebooks/pasp/Phasing_First_Order_Allpass_Filters.html "Smith, PASP, Phasing with First-Order Allpass Filters"
[Jot 1991]: https://aes2.org/publications/elibrary-page/?id=5663 "Jot and Chaigne, Digital Delay Networks for Designing Artificial Reverberators, AES 90, paper 3030"
[Householder]: https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html "Smith, PASP, Householder Feedback Matrix"
[Weaver 1956]: https://doi.org/10.1109/JRPROC.1956.275061 "Weaver, A Third Method of Single-Sideband Generation, Proc. IRE 44(12), 1703–1705"
[Niemitalo]: https://yehar.com/blog/?p=368 "Niemitalo, Hilbert transform pair (web page)"
[Smith 2002]: https://ccrma.stanford.edu/~jos/doppler/dafx02.pdf "Smith, Serafin, Abel and Berners, Doppler Simulation and the Leslie, DAFx-02"
[Abel 2006]: https://www.aes.org/e-lib/browse.cfm?elib=13788 "Abel, Berners, Costello and Smith, Spring Reverb Emulation Using Dispersive Allpass Filters, AES 121, paper 6954"
[Bilbao 2010]: https://doi.org/10.1109/TASL.2009.2031506 "Bilbao and Parker, A Virtual Model of Spring Reverberation, IEEE TASL 18(4), 799–808"
[Bilbao NSS]: https://www2.ph.ed.ac.uk/~sbilbao/nss.html "Bilbao, Numerical Sound Synthesis"
[Blumlein 1933]: https://patents.google.com/patent/GB394325A/en "Blumlein, British patent 394325"
[Chowdhury 2019]: https://dafx.de/paper-archive/details/Z5Ow_E5YHVxvndTAyeEuzA "Chowdhury, Real-Time Physical Modelling for Analog Tape Machines, DAFx-19"
[Wallace 1951]: https://doi.org/10.1002/j.1538-7305.1951.tb03699.x "Wallace, The Reproduction of Magnetically Recorded Signals, BSTJ 30(4), 1145–1173"
[Krumhansl 1982]: https://doi.org/10.1037/0033-295X.89.4.334 "Krumhansl and Kessler, Psychological Review 89(4), 334–368"
[Ellis 2007]: https://doi.org/10.1080/09298210701653344 "Ellis, Beat Tracking by Dynamic Programming, JNMR 36(1), 51–60"
[Esqueda 2017]: https://doi.org/10.3390/app7121328 "Esqueda, Pöntynen, Parker and Bilbao, Lockhart and Serge Wavefolders, Applied Sciences 7(12), 1328"
[D'Angelo 2014]: https://aaltodoc.aalto.fi/server/api/core/bitstreams/f87d5b89-72b1-4b8a-85bd-e8ef9511937d/content "D'Angelo, doctoral thesis with the Buchla lowpass gate, Aalto University"
[WAVE]: https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html "RIFF/WAVE file specifications, collected by McGill University"
[Esqueda 2015]: https://new.eurasip.org/Proceedings/Eusipco/Eusipco2015/papers/1570104119.pdf "Esqueda, Välimäki and Bilbao, Aliasing Reduction in Soft-Clipping Algorithms, EUSIPCO, 2014–2018"
[Smart 2025]: https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf "Smart, Wave Pulse Phase Modulation, DAFx25, 166–169"
[Allen 1977]: https://doi.org/10.1109/PROC.1977.10770 "Allen and Rabiner, A Unified Approach to Short-Time Fourier Analysis and Synthesis, Proc. IEEE 65(11), 1558–1564"
[Serra 1990]: https://doi.org/10.2307/3680788 "Serra and Smith, Spectral Modeling Synthesis, CMJ 14(4)"
[Smith strings]: https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Models.html "Smith, PASP, Digital Waveguide Models"
[Smith loss]: https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html "Smith, PASP, One-Zero Loss Filter"
[Smith pick]: https://www.dsprelated.com/freebooks/pasp/Pick_Position_Comb_Filter.html "Smith, PASP, Pick-Position Comb Filter"
[Smith DC]: https://www.dsprelated.com/freebooks/filters/DC_Blocker.html "Smith, Introduction to Digital Filters, DC Blocker"
[Smith one-pole]: https://www.dsprelated.com/freebooks/filters/One_Pole.html "Smith, Introduction to Digital Filters, One-Pole"
[Smith interpolation]: https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html "Smith, PASP, Linear Interpolation"
