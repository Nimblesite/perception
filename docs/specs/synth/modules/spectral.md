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
