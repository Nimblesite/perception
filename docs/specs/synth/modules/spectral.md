# Spectral and analysis [SYNTH-ADVANCED-SPECTRAL-CORE] [SYNTH-ADVANCED-SPECTRAL-PITCH]

Transforms, the sound effects that work on them, and what measures a sound. The streaming transform and its frame helpers are SPECTRAL-CORE; the peak-locked pitch shifter is SPECTRAL-PITCH.

↑ [All synth modules](README.md)

### Vocoders [SYNTH-MODULES-VOCODERS]

Four-to-24-band channel vocoder imprinting a modulator's spectral envelope onto a carrier signal, with octave formant shifting and a 6 kHz high-pass sibilance path. Equal-ratio geometric band spacing, octave formant shift, pi/2 full-wave sine calibration, 6 kHz sibilance pass-through and the `classic` 16-band preset are our own design.

- **Papers:** [Dudley 1940](https://archive.org/details/bstj19-4-495), appendix, eq. (4): channel vocoder analysis/synthesis filterbanks and band summation; [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), BPF (constant 0 dB peak gain) and 2nd-order HPF: analysis/synthesis band and sibilance biquads; [Giannoulis, Massberg and Reiss 2012](https://aes.org/publications/elibrary-page/?id=16354), eqs. (16)–(17): decoupled one-pole attack/release peak envelope follower
- **Definition:** [vocoders.ospml](../../../../src/synth/src/vocoders.ospml) and [vocoder_math.lean](../../../../src/synth/src/vocoder_math.lean): `VocoderMath` generates the geometric band spacing, octave formant shift, calibrated rectification, band product and wet sibilance sum called by `Vocoders`
- **Proof:** `bandSpacing`, `formantOctaveShift`, `bandSum`, `rectifiedCalibration` in [VocoderMath.lean](../../../../src/proofs/synth/exact/VocoderMath.lean) and `followedStays` in [Glides.lean](../../../../src/proofs/synth/exact/Glides.lean): geometric bands hit both endpoints and advance by a constant ratio within bounds, formant shift scales by octaves and composes additively, band and sibilance sums are linear and silent at zero modulator/sibilance, and rectification is even, non-negative and pi/2-calibrated; leaves out floating-point rounding and the biquad state loop
- **Test:** [vocoder_journeys.ospml](../../../../src/synth/tests/vocoder_journeys.ospml)

### VocoderMath [SYNTH-MODULES-VOCODERMATH]

Generated mathematical core of the channel vocoder: geometric band centre frequency, octave formant shift, pi/2-calibrated full-wave rectification, band contribution and wet sibilance summation. Equal-ratio band spacing, octave formant shift and pi/2 sine calibration are our own design.

- **Papers:** [Dudley 1940](https://archive.org/details/bstj19-4-495), appendix, eq. (4): channel vocoder band multiplication and summation
- **Definition:** [vocoder_math.lean](../../../../src/synth/src/vocoder_math.lean): `bandFrequency`, `formantFrequency`, `rectified`, `bandContribution` and `wetSample`
- **Proof:** `bandSpacing`, `formantOctaveShift`, `bandSum`, `rectifiedCalibration` in [VocoderMath.lean](../../../../src/proofs/synth/exact/VocoderMath.lean): exact real-field properties for every input, judged REAL by Mutant Kit with 100% mutation score; leaves out binary64 rounding
- **Test:** [vocoder_journeys.ospml](../../../../src/synth/tests/vocoder_journeys.ospml)

### Ffts [SYNTH-MODULES-FFTS]

Radix-2 Cooley–Tukey forward and inverse real-frame FFTs of sizes 64 to 4,096 using half-size complex transforms with conjugate-symmetric real-FFT split and join butterflies.

- **Papers:** [Cooley and Tukey 1965](https://doi.org/10.1090/S0025-5718-1965-0178586-1), Math. Comp. 19(90), pp. 297–301: radix-2 complex FFT factorization and half-size real-input split/join; [Smith, Decimation in Time](https://www.dsprelated.com/freebooks/mdft/Decimation_Time.html), eq. (A.1): radix-2 decimation-in-time butterfly
- **Definition:** [ffts.ospml](../../../../src/synth/src/ffts.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `Ffts::forward` and `Ffts::inverse` call generated `SpectralExact::realFftSplitRe/Im` and `SpectralExact::realFftJoinRe/Im`
- **Proof:** `realFftRoundtrip` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean) and `stridedQuartet`, `transformSchedule`, `supportedTransformDepths` in [ProductionSpectral.lean.in](../../../../src/proofs/synth/ProductionSpectral.lean.in) and [ProductionTransform.lean.in](../../../../src/proofs/synth/ProductionTransform.lean.in): repacking split bins with the inverse twiddle recovers every half-size complex bin identically, and the recursive transform covers every supported power-of-two depth; leaves out binary64 rounding
- **Test:** [fft_journeys.ospml](../../../../src/synth/tests/fft_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### SpectralMath [SYNTH-MODULES-SPECTRALMATH]

Short-time Fourier analysis and resynthesis formulas: periodic Hann window, twiddle angles, complex products, polar reconstruction, phase-vocoder instantaneous frequency, parabolic peak interpolation, log-magnitude morphing, equal-tempered pitch ratio and octave-band membership.

- **Papers:** [Allen and Rabiner 1977](https://doi.org/10.1109/PROC.1977.10770), Proc. IEEE 65(11), pp. 1558–1564: weighted overlap-add STFT analysis and resynthesis; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), Proc. IEEE 66(1), eq. (27a): periodic Hann window; [Smith, Weighted Overlap Add](https://www.dsprelated.com/freebooks/SASP/Weighted_Overlap_Add.html), eq. (9.44): squared-Hann overlap-add normalization
- **Definition:** [spectral_math.ospml](../../../../src/synth/src/spectral_math.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `SpectralMath::semitoneRatio` calls `SpectralExact::pitchShiftRatio` and `SpectralMath::inOctave` calls `SpectralExact::octaveLower` and `SpectralExact::octaveUpper`
- **Proof:** `semitoneRatioExact` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean) and `hannEnergyQuarter`, `spectralBandGain`, `spectralPeakOffsetSymmetry`, `spectralPolarOrthogonal` in [ProductionSpectral.lean.in](../../../../src/proofs/synth/ProductionSpectral.lean.in) and [ProductionDynamics.lean.in](../../../../src/proofs/synth/ProductionDynamics.lean.in): equal-tempered semitone and cent ratios hit exact octave boundaries and compose multiplicatively; leaves out binary64 rounding
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)

### SpectralStreams [SYNTH-MODULES-SPECTRALSTREAMS]

Streaming short-time Fourier processor with Hann analysis and synthesis windows, quarter- or eighth-hop overlap-add, dry-path delay alignment of `size - 1` samples, and click-free transport relocation.

- **Papers:** [Allen and Rabiner 1977](https://doi.org/10.1109/PROC.1977.10770), Proc. IEEE 65(11), pp. 1558–1564: STFT weighted overlap-add framing and synthesis; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), Proc. IEEE 66(1), eq. (27a): periodic Hann window; [Smith, Weighted Overlap Add](https://www.dsprelated.com/freebooks/SASP/Weighted_Overlap_Add.html), eq. (9.44): `8 * hop / (3 * size)` normalization
- **Definition:** [spectral_streams.ospml](../../../../src/synth/src/spectral_streams.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `SpectralStreams::overlapScale` calls generated `SpectralExact::wolaScale` to normalize Hann-squared overlap-add frames for hop `size / 4` and `size / 8`
- **Proof:** `wolaHannSquaredReconstructs` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean) and `overlapReconstructs`, `overlapNecessary` in [ProductionSpectral.lean.in](../../../../src/proofs/synth/ProductionSpectral.lean.in): four quarter-hop squared Hann windows sum identically to `1.5` at every phase (edges included) and normalize to exact `1` under `8 * hop / (3 * size)`, with `3 * wolaScale size (size / 8) = 1`; leaves out binary64 rounding
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)

### SpectralFrames [SYNTH-MODULES-SPECTRALFRAMES]

Composable per-frame spectral transformations (pass, freeze, band-pass, integer bin shift, temporal smear, morph, pitch shift and stateless series) with declared phase policies. Temporal magnitude smearing and freeze capture with locked hop-rotation memory are our own design.

- **Papers:** [Allen and Rabiner 1977](https://doi.org/10.1109/PROC.1977.10770), Proc. IEEE 65(11), pp. 1558–1564: per-frame STFT modification; [Laroche and Dolson 1999](https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf), WASPAA 1999, pp. 91–94: identity phase locking to nearest spectral peaks
- **Definition:** [spectral_frames.ospml](../../../../src/synth/src/spectral_frames.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `SpectralFrames::smear` calls generated `SpectralExact::smearLevel`, and Blend calls `SpectralExact::partialMorph`
- **Proof:** `smearLevelBounded`, `partialMorphEndpoints` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): a blend meets both spectra at its ends; temporal magnitude smoothing stays non-negative within `[0, bound]` for every `amount` in `[0, 1]`, holds `current` at `0` and `held` at `1`, and preserves steady magnitudes; leaves out binary64 rounding and the per-bin frame traversal
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)

### SpectralPeaks [SYNTH-MODULES-SPECTRALPEAKS]

Peak-locked phase-vocoder pitch shifter with spectral-envelope formant control: each spectral peak shifts to its scaled frequency bin carrying its surrounding lobe unchanged while preserving relative neighbour phases.

- **Papers:** [Laroche and Dolson 1999](https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf), WASPAA 1999, pp. 91–94: peak-based region-of-influence pitch shifting and identity phase locking
- **Definition:** [spectral_peaks.ospml](../../../../src/synth/src/spectral_peaks.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `SpectralPeaks::phaseOf` calls generated `SpectralExact::lockedNeighborPhase`
- **Proof:** `peakRegionMovesUnchanged` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean) and `EmittedSpectralAtMost` in [EmittedSpectralAtMost.lean](../../../../src/proofs/ir/EmittedSpectralAtMost.lean): under identity phase locking every neighbour preserves its exact analysed phase offset `neighborAnal - peakAnal` relative to its shifted peak's synthesis phase, while `atMost` never exceeds the bin count; leaves out binary64 rounding and peak-region bin indexing, which has tests only
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)

### SpectralPartials [SYNTH-MODULES-SPECTRALPARTIALS]

Peak-matched spectral partial morphing: paired spectral peaks glide in log frequency and log magnitude while unpaired main and side partials linearly fade out and in with phase-locked five-bin Hann lobes.

- **Papers:** [Serra and Smith 1990](https://doi.org/10.2307/3680788), CMJ 14(4), pp. 12–24: sinusoidal partial peak extraction and tracking; [Tellman, Haken and Holloway 1995](https://www.aes.org/e-lib/browse.cfm?elib=7935), JAES 43(9), pp. 678–689: matched-partial timbre morphing and unpaired partial fade-in/out
- **Definition:** [spectral_partials.ospml](../../../../src/synth/src/spectral_partials.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `SpectralPartials::glided` calls `SpectralExact::partialMorph`, and `fadedOut`/`fadedIn` call `SpectralExact::fadeOutWeight`/`fadeInWeight`
- **Proof:** `partialMorphEndpoints` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): at `amount = 0` paired partials reproduce the main spectrum and unpaired side partials vanish, at `amount = 1` paired partials reproduce the side spectrum and unpaired main partials vanish, and identical inputs remain fixed; leaves out binary64 rounding and peak-pairing order
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)

### AutoTune [SYNTH-MODULES-AUTOTUNE]

Phase-vocoder pitch shifter in semitones and cents with optional formant preservation, plus scale- and timeline-guided autotune composing YIN pitch tracking, note quantization and peak-locked pitch shifting with declared latency.

- **Papers:** [de Cheveigné and Kawahara 2002](https://doi.org/10.1121/1.1458024), JASA 111(4), eq. (8), pp. 1917–1930: YIN fundamental frequency estimation; [Laroche and Dolson 1999](https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf), WASPAA 1999, pp. 91–94: identity phase-locked phase-vocoder pitch shifting
- **Definition:** [auto_tune.ospml](../../../../src/synth/src/auto_tune.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `AutoTune` delegates shift planning to `PitchTrackers::correction` (`SpectralExact::autotuneShift`) and ratio computation to `SpectralMath::semitoneRatio` (`SpectralExact::pitchShiftRatio`)
- **Proof:** `autotuneLandsOnScale` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): full-strength correction lands any detected pitch identically on its target scale note, zero strength leaves pitch untouched, and intermediate strengths move monotonically between detected and target notes; leaves out binary64 rounding and the ±12-semitone clamp
- **Test:** [auto_tune_journeys.ospml](../../../../src/synth/tests/auto_tune_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### PitchTrackers [SYNTH-MODULES-PITCHTRACKERS]

YIN fundamental pitch estimator (cumulative mean normalized difference function plus parabolic lag refinement), scale and timeline MIDI note quantizer, autotune correction planner and pitch-fit checker. The vibrato deadzone and ±12-semitone correction clamp are our own design.

- **Papers:** [de Cheveigné and Kawahara 2002](https://doi.org/10.1121/1.1458024), JASA 111(4), eq. (8), pp. 1917–1930: YIN cumulative mean normalized difference function and parabolic lag interpolation
- **Definition:** [pitch_trackers.ospml](../../../../src/synth/src/pitch_trackers.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `PitchTrackers::cmndf` calls `SpectralExact::yinCmndf` and `PitchTrackers::correction` calls `SpectralExact::autotuneShift` and `SpectralExact::pitchShiftRatio`
- **Proof:** `yinNormalizedDifference`, `autotuneLandsOnScale` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): for positive cumulative energy, YIN eq. (8) stays non-negative, vanishes at a zero-difference period, equals `1` when `diff` matches the running mean, and satisfies `cmndf * runSum = diff * tau` (`cmndf` returns `1` on zero cumulative energy in `pitch_trackers.ospml`); leaves out binary64 rounding and the valley search loop
- **Test:** [pitch_journeys.ospml](../../../../src/synth/tests/pitch_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### TempoKey [SYNTH-MODULES-TEMPOKEY]

Automatic tempo (60–200 BPM) and 24-key major/minor detector using half-wave rectified energy-flux autocorrelation with harmonic octave disambiguation and STFT chroma correlation against the Krumhansl–Kessler probe-tone profiles. All 24 major and minor profile weights match Table 2 of Krumhansl and Kessler (1982); the 120 BPM log-Gaussian prior parameters (`0.5` log-octave width, `0.08` weight) and `c1 + 0.25 * c2` harmonic score are our own design.

- **Papers:** [Krumhansl and Kessler 1982](https://doi.org/10.1037/0033-295X.89.4.334), Psychological Review 89(4), Table 2, pp. 334–368: major and minor key probe-tone profiles; [Ellis 2007](https://doi.org/10.1080/09298210701653344), JNMR 36(1), pp. 51–60: onset-strength autocorrelation with log-Gaussian tempo prior
- **Definition:** [tempo_key.ospml](../../../../src/synth/src/tempo_key.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `TempoKey::tempoPrior` calls `SpectralExact::tempoPriorGain` and `lagScore`/`runTempo` call `SpectralExact::tempoFromLag`
- **Proof:** `tempoLagAndPrior` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): `tempoFromLag fps lag * lag = 60 * fps` halves identically when lag doubles, and the log-Gaussian tempo prior stays in `[1, 1.08]` with its exact maximum `1.08` at `120 BPM`; leaves out binary64 rounding and the autocorrelation search loop
- **Test:** [tempo_key_journeys.ospml](../../../../src/synth/tests/tempo_key_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### BeatSlicers [SYNTH-MODULES-BEATSLICERS]

Percussive transient and onset detector, click-free zero-crossing audio slicer with micro-fades, and chromatic drum-rack slice-to-MIDI pad mapper. The combined amplitude-plus-first-difference energy term `0.5 * x^2 + 0.5 * (x - prev)^2` and adaptive local-mean/peak threshold are our own design.

- **Papers:** [Bello et al. 2005](https://doi.org/10.1109/TSA.2005.851998), IEEE TSAP 13(5), §III.A, pp. 1035–1047: half-wave rectified local energy-difference onset detection function and adaptive peak-picking
- **Definition:** [beat_slicers.ospml](../../../../src/synth/src/beat_slicers.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `BeatSlicers::hopEnergy` calls generated `SpectralExact::onsetEnergyTerm`
- **Proof:** `onsetEnergyNonneg` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean) and `EmittedBeatClampUpper` in [EmittedBeatClampUpper.lean](../../../../src/proofs/ir/EmittedBeatClampUpper.lean): the per-sample onset energy term is always non-negative, vanishes at silence, equals `0.5 * x^2` on steady signals and amplifies sign-reversing transients to `2.5 * x^2`, while `clampUpper` keeps every hop window inside the sample buffer; leaves out binary64 rounding
- **Test:** [beat_slicer_journeys.ospml](../../../../src/synth/tests/beat_slicer_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### Spectra [SYNTH-MODULES-SPECTRA]

Ten-band octave spectrum analyser (31.25 Hz to 16 kHz) computing mean and peak Hann-windowed power per octave band in dB (0 dB for a full-scale sine), with automatic GPU `gpuMatMul` dispatch at or above 64 frames and CPU FFT fallback.

- **Papers:** [Welch 1967](https://doi.org/10.1109/TAU.1967.1161901), IEEE TAE 15(2), pp. 70–73: averaged overlapped windowed periodogram power spectrum estimation; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), Proc. IEEE 66(1), eq. (27a): periodic Hann window
- **Definition:** [spectra.ospml](../../../../src/synth/src/spectra.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `Spectra::included` adds up the power of a band's bins, and octave membership uses `SpectralExact::octaveLower` and `SpectralExact::octaveUpper`
- **Proof:** `octaveBandsPartitionSpectrum` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): adjacent octave bands `[c / sqrt 2, c * sqrt 2)` meet edge-to-edge with zero gap and zero overlap (`octaveUpper c = octaveLower (2 * c)`), span an exact `2:1` ratio, and accumulate linearly so band sums equal total power; leaves out binary64 rounding and the GPU float32 projection
- **Test:** [gpu_spectra_journeys.ospml](../../../../src/synth/tests/gpu_spectra_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### Loudness [SYNTH-MODULES-LOUDNESS]

ITU-R BS.1770-4 / EBU R128 K-weighted gated integrated and 400 ms momentary loudness (LUFS), 16× oversampled true peak (dBTP) and low-end stereo phase correlation. The Pearson phase correlation meter behind a 24 dB/oct Butterworth low-pass filter is our own design.

- **Papers:** [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en), Annex 1, §§1–2: two-stage K-weighting filters, 400 ms 75%-overlapping blocks, −70 LUFS absolute gate and −10 LU relative gate; [EBU Tech 3341](https://tech.ebu.ch/docs/tech/tech3341.pdf), §2: EBU R128 momentary and integrated loudness metering
- **Definition:** [loudness.ospml](../../../../src/synth/src/loudness.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `Loudness::gatedLufs` calls generated `SpectralExact::absGatePass` and `SpectralExact::relGatePass`
- **Proof:** `loudnessGatingRules` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): the absolute gate admits a block iff its loudness strictly exceeds `−70 LUFS`, and the relative gate admits a block iff its loudness strictly exceeds `meanLufs − 10 LU`; leaves out binary64 rounding and the K-weighting biquad loop
- **Test:** [loudness_journeys.ospml](../../../../src/synth/tests/loudness_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### MixAnalysis [SYNTH-MODULES-MIXANALYSIS]

Mix-gate audit engine combining ITU-R BS.1770-4 integrated LUFS, 16× true peak, sample clipping, low-end stereo correlation, inter-track octave-band masking, actionable EQ advice and instrument-role spectral verdicts. The six genre mastering target curves (LUFS windows, −1 dBTP ceiling, low-end correlation floors and 10 octave-band offsets), the eight instrument role spans and the ±6 dB half-step EQ correction are hand-tuned editorial heuristics of our own design.

- **Papers:** [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en), Annex 1: loudness and true-peak mix-gate criteria; [Zwicker 1961](https://doi.org/10.1121/1.1908630), JASA 33(2), p. 248: critical-band frequency-masking basis
- **Definition:** [mix_analysis.ospml](../../../../src/synth/src/mix_analysis.ospml) and [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): `MixAnalysis::bandAdvice` calls generated `SpectralExact::mixEqDelta`
- **Proof:** `mixAdviceBoundedAndCorrective` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): every EQ recommendation stays within `[−6, +6] dB`, vanishes when a band matches its target offset, cuts excess energy and boosts deficient energy at half-step `-0.5 * error` inside the clamp; leaves out binary64 rounding and editorial target tables
- **Test:** [mix_analysis_journeys.ospml](../../../../src/synth/tests/mix_analysis_journeys.ospml) and [main.ospml](../../../../src/synth/tests/main.ospml)

### SpectralExact [SYNTH-MODULES-SPECTRALEXACT]

Generated mathematical core of the spectral and analysis family: real-FFT split/join butterflies, equal-tempered pitch ratio, WOLA squared-Hann normalization, temporal smear, peak-locked neighbour phase, log-magnitude partial morphing and fades, YIN eq. (8) CMNDF, autotune scale shift, tempo lag and 120 BPM prior, percussive onset energy, octave-band boundaries, BS.1770 loudness gates and ±6 dB mix-advice clamp. Temporal smear, autotune pull, 120 BPM prior weight, combined onset energy and ±6 dB clamp are our own design.

- **Papers:** [Cooley and Tukey 1965](https://doi.org/10.1090/S0025-5718-1965-0178586-1), Math. Comp. 19(90), pp. 297–301; [Allen and Rabiner 1977](https://doi.org/10.1109/PROC.1977.10770), Proc. IEEE 65(11), pp. 1558–1564; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (27a); [Laroche and Dolson 1999](https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf), WASPAA 1999; [Serra and Smith 1990](https://doi.org/10.2307/3680788), CMJ 14(4); [Tellman, Haken and Holloway 1995](https://www.aes.org/e-lib/browse.cfm?elib=7935), JAES 43(9); [de Cheveigné and Kawahara 2002](https://doi.org/10.1121/1.1458024), eq. (8); [Ellis 2007](https://doi.org/10.1080/09298210701653344), JNMR 36(1); [Bello et al. 2005](https://doi.org/10.1109/TSA.2005.851998), §III.A; [Welch 1967](https://doi.org/10.1109/TAU.1967.1161901), IEEE TAE 15(2); [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en); [EBU Tech 3341](https://tech.ebu.ch/docs/tech/tech3341.pdf)
- **Definition:** [spectral_exact.lean](../../../../src/synth/src/spectral_exact.lean): 22 exact real-field functions generating the `SpectralExact` Osprey module
- **Proof:** `realFftRoundtrip`, `semitoneRatioExact`, `wolaHannSquaredReconstructs`, `smearLevelBounded`, `peakRegionMovesUnchanged`, `partialMorphEndpoints`, `yinNormalizedDifference`, `autotuneLandsOnScale`, `tempoLagAndPrior`, `onsetEnergyNonneg`, `octaveBandsPartitionSpectrum`, `loudnessGatingRules`, `mixAdviceBoundedAndCorrective` in [SpectralExact.lean](../../../../src/proofs/synth/exact/SpectralExact.lean): all 13 theorems replayed across `gc`, `arc` and `wasm32` with zero axioms and judged REAL by Mutant Kit with 100% mutation score; leaves out binary64 rounding
- **Test:** [spectral_module_journeys.ospml](../../../../src/synth/tests/spectral_module_journeys.ospml)
