# Where each synth module came from [SYNTH-RESEARCH-ORIGINS]

What the modules were first built from, traced through the AI chats and git history on 1 January 2027. The papers to cite today are in [the module plan](../../plans/synth/modules.md); the literature search itself is in [research.md](research.md).

Times are UTC. "First version" = the first commit that has the file. ospreylang commits are marked; the rest are in this repository.
**Before** = the source was open or written down before the code. **With** = named in the first version of the file. **After** = added to a file that already existed.

## The places the sources come from

| Key | Where | When | What it is |
| --- | --- | --- | --- |
| R | Codex chat of 14 November (01a1c704) | 14 Nov 01:18–01:23 | The original literature search. Written up as docs/research/synthesis/README.md, today docs/specs/synth/research.md. Everything in the package is later than this |
| R2 | research.md [SYNTH-RESEARCH-FOCUSED] | "Collected 2026-11-17" | Second search: granular, physical, neural |
| P | docs/plans/advanced-synthesis.md, ospreylang bbfb80d92 | 20 Nov | Design plan the 20–22 Nov modules were built from |
| H | First version of each file, ospreylang c17c55f34 | 22 Nov | The header comments written with the code |
| S | Codex chat of 21 November (01a1fcc7) → docs/specs/runtime/Synthesis.md [SYNTH-DSP-PROOFS] in c17c55f34 | 21 Nov 08:55–09:26 | Opened the papers and checked them against finished code, for the proofs. So: **after**, same day |
| E | Claude chat of 30 November (f8915bb3) | 30 Nov – 4 Dec | Wrote EQ, crossovers, multiband, LFO, ranges |
| D | First version, Perception 2b1081b7 | 8 Dec | Header comments of the 44 December modules |
| A | Antigravity chat of 6–9 December (0979ef3e) | 7 Dec 12:03–18:50 | Wrote the 44 December modules, one commit each, now only in the branch of pull request #17 |

Papers opened in R: Smart DAFx25, Parker/Zavalishin/Le Bivic DAFx16, Holters DAFx22 and the catalogue page of Välimäki/Pekonen/Nam. Smith's books at Stanford were tried and blocked. Chowning, Moorer, Serra/Smith and Bilbao: catalogue record only. Zavalishin's PDF was found by search.

## Built from a named source

| Module | Source | Quote | Found | When |
| --- | --- | --- | --- | --- |
| Oscillators | Välimäki, Pekonen, Nam 2012, through research.md | "Stateful reference oscillators with polynomial discontinuity corrections. See [SYNTH-RESEARCH-ANTIALIASING]." | Codex 01a1c704, 14 Nov 01:34 | Before (R, 11 min earlier) |
| Waves | same | "The polynomial corrections reduce aliasing at each discontinuity; they do not eliminate it ([SYNTH-RESEARCH-ANTIALIASING])." | H | Before (R) |
| Filters | Zavalishin, The Art of VA Filter Design | "Reference: [SYNTH-RESEARCH-ANTIALIASING], Zavalishin's topology-preserving transforms." | Codex 01a1c704, 14 Nov 01:34 | Before (R) |
| VoiceMath | Zavalishin | "Filter reference: Zavalishin, "The Art of VA Filter Design", trapezoidal SVF." | H | Before (R) |
| Grains, GrainScheduler, GrainClouds | Truax's overview; Roads | "Reference: Truax's granular synthesis overview and the Roads material in [SYNTH-RESEARCH-MODELS]." | P, [SYNTH-ADVANCED-GRAINS] | Before (R, R2); the files name no one |
| WaveSamples, SampleResources | RIFF specification; Microsoft WAVEFORMATEX | "Format references: Microsoft WAVEFORMATEX and the RIFF specification" | Codex 01a1c704, 18 Nov 21:10–21:15; files at 21:16 and 21:25; also P | Before |
| PhaseMath, PhaseOperators | Smart, DAFx25, pp. 166–169, eqs (1), (3)–(9) | "taken verbatim from M. Smart, "Wave Pulse Phase Modulation: Hybridising Phase Modulation and Phase Distortion"" | H; paper opened in R | Before (R) |
| NonlinearMath, Waveshapers | Parker, Zavalishin, Le Bivic, DAFx 2016 | "First-order antiderivative antialiasing follows Parker, Zavalishin and Le Bivic (DAFx 2016): y = (F(x[n]) − F(x[n−1])) / (x[n] − x[n−1])" | H; paper opened in R | Before (R) |
| Shifters, HilbertSections | Olli Niemitalo's published polyphase IIR coefficients | "The Hilbert pair uses Olli Niemitalo's published polyphase IIR coefficients" | H, nonlinear_math and shifters; no link recorded | With |
| PhysicalMath, Waveguides | J. O. Smith, Physical Audio Signal Processing | "References: J. O. Smith, Physical Audio Signal Processing (digital waveguides, the Karplus–Strong loss filter, pick-position combs, first-order allpass dispersion) and Bilbao/Rossing for modal frequency ratios. Ratios for bars, membranes and bells are idealised textbook values" | H | With |
| LossFilters, Allpasses, StrikeCombs | Smith, same book | as above; StrikeCombs: "x[n] − x[n − βP], P = fs / f (Smith)" | H | With |
| ModalBanks | Bilbao/Rossing for the ratios | as above | H | With; which book is not recorded |
| BowedStrings | Smith; STK's `Bowed` | "Smith's bowed-string waveguide as in STK Bowed: … The table is clipped to [0.01, 0.98]" | H | With |
| Reverbs, Diffusers | Schroeder allpasses; no paper named | "Series Schroeder allpasses decorrelate the input before it enters the network." | H | With, by name only |
| DynamicsMath, Compressors | Giannoulis, Massberg, Reiss, JAES 2012 | "the feed-forward, log-domain design of Giannoulis, Massberg and Reiss ("Digital Dynamic Range Compressor Design", JAES 2012): a soft-knee static curve, then a smooth decoupled detector" | H, dynamics_math; Compressors uses it | With |
| DynamicsMath, Limiters | ITU-R BS.1770-4 Annex 2 | "measures true peak by four-times oversampling (ITU-R BS.1770-4 Annex 2)" | H | With |
| SpectralMath, SpectralStreams | Allen and Rabiner; Smith, Spectral Audio Signal Processing | "sum to the constant 3 size / (8 hop) … (Allen and Rabiner; Smith, Spectral Audio Signal Processing)" | H | With |
| SpectralMath (peak offset) | Smith and Serra, 1987 | "Parabolic peak offset in bins from three neighbouring log levels (Smith and Serra, 1987)" | H, spectral_math line 95 | With |
| SpectralPeaks | Laroche and Dolson, 1999 | "carries the bins nearest it along unchanged in shape (Laroche and Dolson, 1999) … identity phase locking" | H | With |
| SpectralPartials | Serra 1989; Tellman, Haken, Holloway 1995 | "after Serra's spectral modelling synthesis (1989) and Tellman, Haken and Holloway's timbre morphing (1995)" | H | With |
| TableMath (stretched partials), PartialBanks | Fletcher | "Stiff-string inharmonicity follows Fletcher's n · sqrt(1 + B n²)" | H, table_math | With; no title or year |
| FitMath, Fitting | Rechenberg's one-fifth rule | "a (1+1) evolution strategy with Rechenberg's one-fifth success rule" | H | With; no title or year |
| Exciters | Park and Miller generator | "the seed is a Park–Miller state" | H | With, by name only |
| EqMath, Equalisers | Robert Bristow-Johnson's Cookbook | "Robert Bristow-Johnson's "Cookbook formulae for audio EQ biquad filter coefficients" (bilinear transform, prewarped at the band's frequency), … and Butterworth cascades" | E, 30 Nov 11:03, in the first write | With; the chat never opened the page |
| Crossovers, Multibands | Linkwitz–Riley; no paper named | "Each split is a Linkwitz–Riley pair, two Butterworth (Q = 1/√2) sections a side; … sum to the second-order allpass" | E, 30 Nov 12:53 | With, by name only |
| LadderFilters | Zavalishin | "(Zavalishin VA Filter Design): 4 cascaded TPT 1-pole integrators" | D | With |
| RingModulators | Niemitalo | "Olli Niemitalo 4+4 allpass Hilbert transformer a² coefficients" | D | With |
| CombFilters | Karplus–Strong, by name | "Tuned Karplus-Strong fractional-delay comb resonator" | D | With, by name only |
| PitchTrackers, AutoTune | de Cheveigné and Kawahara 2002 | "YIN fundamental pitch estimator (de Cheveigné & Kawahara 2002)" | D | With |
| Loudness, MixAnalysis, MasteringChains | ITU-R BS.1770-4, EBU R128 | "ITU-R BS.1770-4 / EBU R128 loudness (LUFS)" | D | With |
| TempoKey | Krumhansl–Schmuckler profiles | "correlation against Krumhansl-Schmuckler major/minor key profiles" | D | With; no title or year |
| EuclideanRhythms | Bjorklund, by name | "Bjorklund Euclidean rhythm generator E(k, n)" | D | With; no title or year |
| MicrotonalTunings | Scala .scl format | "Scala (.scl) parser" | D | With |
| DeEssers | Linkwitz–Riley, by name | "built on Linkwitz-Riley 24 dB/oct" | D | With, by name only |
| MidiClocks | MIDI 1.0 | "MIDI 1.0 System Realtime / Song Position Pointer byte codec" | D | With |

## The 44 December modules (A)

On 7 December at 11:05 the owner asked for the best synth of all time. The agent chose the modules itself and wrote them in under seven hours. It made no web searches and opened no papers: **every formula came from the model's memory.** A name below means it was thinking of that source, not that it read it. So each of these formulas still has to be compared with its paper.

These are the sources in its notes that the files themselves leave out:

| Module | Source | Quote from its notes | When (7 Dec) |
| --- | --- | --- | --- |
| FormantFilters | Peterson and Barney | "Vowel position interpolation relies on Peterson-Barney frequency sets with octave shifting applied multiplicatively" | 14:45 |
| SuperOscillators | Roland JP-8000, equal-power panning | "Implementing a JP-8000 style non-linear detune curve ensures inner voices cluster closely"; "energy-preserving normalization (`1 / sqrt(voices)`)"; "golden-ratio phase dispersion" | 14:19 |
| RingModulators | Weaver | "a true 8-pole Weaver Hilbert-transform network" | 15:50 |
| StereoImagers | Linkwitz–Riley | "splitting into mid/side components allows applying the Linkwitz-Riley filter exclusively to the side low-end" | 14:29 |
| ShimmerReverbs | Householder matrix, Hann window | "a four-line Householder feedback delay network with mutually prime lengths"; "Dual crossfading taps offset by half a phase yield a constant unity gain summation using Hann window weights" | 16:59 |
| EuclideanRhythms | Bjorklund | "Manual tracing of the recursive partitioning algorithm confirms correct generation of classic Tresillo, Cinquillo, and Bossa-Nova patterns" | 17:39 |
| Wavefolders | Buchla, Serge | "Deriving the Buchla-style sinusoidal transfer function for the wavefolder: `sin(π/2 * x)`" | 18:15 |

It names no source for Vocoders: "Smoothing coefficients dynamically adapt between attack and release phases" is all it says of the level detector (16:52).

## Modelled on hardware, no paper named (first version D)

AcidSynths: TB-303. FmSynths: DX7/TX81Z. DrumSynths: TR-808/909. RotarySpeakers: Leslie 122. Wavefolders: Buchla/Serge, CdS vactrol. TransientShapers: "SPL-style". TapeMachines: reel-to-reel. SpringReverbs: "surf & dub". ModDelays: BBD.

## Looked up after the code

| Module | Source | Found | When |
| --- | --- | --- | --- |
| TableMath, Wavetables, PartialBanks | Puckette, Superposing Signals; The Wavetable Oscillator; Periodic Signals | S | 21 Nov |
| GrainWindows | Puckette, Enveloping Samplers; Smith, Hann window eq (4.18) | S | 21 Nov, file from 18 Nov |
| Interpolation | Smith, Linear Interpolation eq (5.1) | S: page opened at 09:02, file written 09:37 | The formula is older (grains, delays); the file itself came after the lookup |
| DelayLines, Waveguides | Smith, Digital Waveguide Models eqs (7.2), (7.3) | S | 21 Nov |
| Allpasses | Smith, First-Order Allpass Interpolation eq (5.2) | S | 21 Nov |
| StrikeCombs | Smith, Equivalent Forms | S, 09:26 | 21 Nov; Smith already named in H |
| FeedbackMatrices, Reverbs | Smith, Choice of Lossless Feedback Matrix | S, 08:58 | 21 Nov; no name in H |
| Ffts | Smith, Decimation in Time; Radix 2 FFT | S, 09:08 | 21 Nov |
| SpectralStreams | Smith, Weighted Overlap Add eqs (9.44), (9.45) | S | 21 Nov; names already in H |
| Meshes | Bilbao, Numerical Sound Synthesis | not in H; in today's file. The book is in R | After |
| Vocoders, Convolvers, RotarySpeakers, SpringReverbs, StepSequencers, Wavefolders, PolyVoices, EnvelopeFollowers | Giannoulis, Massberg, Reiss | not in D; in today's files | After. Check what each one cites it for |
| ModDelays, ShimmerReverbs | Smith | not in D; in today's files | After |

## No source found

In the chats or in the first version of the file:

- **Sound:** Vocoders, Phasers, Convolvers, GranularDelays (Hann window only), BitCrushers, AnalogSumming, Gates, DynamicEqs, LinearPhaseEqs, BeatSlicers, EnvelopeFollowers, Resonators ("coupled-form"), Oversamplers ("31-tap Blackman half-band"), StringVoices, Envelopes ("Linear ADSR reference"), EnvelopeModules, LfoShapes, MultiEnvelopes, Smoothers, GrainDistributions, GrainSpreads, MidiOscillators, StereoEqs.
- **Sequencing:** Arpeggiators, ChordEngines, StepSequencers, PolyVoices.
- **Engine:** everything else (graph, renderer, block kernels, host, clips, resources, models, generated files).

## Gaps

- **The chat that wrote the 20–22 November modules is missing.** Only its design plan (P) and the headers it wrote (H) are left.
- **The Antigravity chats start on 26 November**, so they cannot hold it either.
- **Searched:** every Claude, Codex, Pi, opencode and Antigravity chat on this Mac, and the git history of Perception, its pull requests and ospreylang.
