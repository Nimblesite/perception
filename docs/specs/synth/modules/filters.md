# Filters and EQ

Filters that shape tone, and the equalisers made of them.

↑ [All synth modules](README.md)

### Filters [SYNTH-MODULES-FILTERS]

Low, band and high outputs from one filter step that keeps its state between blocks. The allowed cutoff and resonance are our own design.

- **Card:** Filter
- **Papers:** [Zavalishin 2020](https://www.discodsp.net/VAFilterDesign_2.1.2.pdf), §4.4, eq. (4.14): the state-variable filter solved without a delay; eq. (3.13): the prewarped cutoff
- **Definition:** [filters.ospml](../../../../src/synth/src/filters.ospml): one step with the formulas of `VoiceMath`
- **Proof:** `circuitSolved`, `dampingUndoesQ`, `prewarped` in [VoiceMath.lean](../../../../src/proofs/synth/exact/VoiceMath.lean): the three outputs solve the circuit for every state and input; leaves out floating-point rounding, and the checks that refuse a setting, which have tests only
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml) and [spectrum_journeys.ospml](../../../../src/synth/tests/spectrum_journeys.ospml)

### VoiceMath [SYNTH-MODULES-VOICEMATH]

The formulas of the state-variable filter: its prewarped integrator gain, its damping, its three outputs and the step of its integrators.

- **Papers:** [Zavalishin 2020](https://www.discodsp.net/VAFilterDesign_2.1.2.pdf), §4.4, eq. (4.14): the filter solved without a delay; eq. (3.13): the prewarped cutoff
- **Definition:** [voice_math.lean](../../../../src/synth/src/voice_math.lean), which generates the Osprey: `warped` is eq. (3.13); `bandpass`, `lowpass` and `highpass` are the three outputs, with `k` for the book's `2R`; `integrated` is the trapezoidal step
- **Proof:** `circuitSolved`, `prewarped`, `dampingUndoesQ` in [VoiceMath.lean](../../../../src/proofs/synth/exact/VoiceMath.lean): the outputs solve the circuit for every state and input, the gain is the bilinear transform's, and the damping is one over the resonance; leaves out floating-point rounding
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml) and [spectrum_journeys.ospml](../../../../src/synth/tests/spectrum_journeys.ospml)

### LadderFilters [SYNTH-MODULES-LADDERFILTERS]

A four-stage transistor ladder with no delay in its loop. It can sing by itself, has low-, band- and high-pass modes, and its cutoff can move at audio rate. Saturating the input and the held part of the feedback, and the bass compensation, are our own design.

- **Papers:** [Zavalishin 2020](https://www.discodsp.net/VAFilterDesign_2.1.2.pdf), §5.3, eq. (5.8): the feedback loop; §5.5, eqs. (5.15) and (5.16): the high-pass and band-pass mixes
- **Definition:** [ladder_filters.ospml](../../../../src/synth/src/ladder_filters.ospml): one step with the formulas of `LadderStages`
- **Proof:** `loopSolved`, `trapezoidal`, `mixes`, `loopBounded` in [LadderStages.lean](../../../../src/proofs/synth/exact/LadderStages.lean): the loop is solved in the same sample, the mixes are the book's, and the saturated loop is bounded; leaves out floating-point rounding, and the bass compensation, which has tests only
- **Test:** [ladder_journeys.ospml](../../../../src/synth/tests/ladder_journeys.ospml)

### LadderStages [SYNTH-MODULES-LADDERSTAGES]

The formulas of the ladder: one stage, the feedback solved for the same sample, and the mixes that make the other modes.

- **Papers:** [Zavalishin 2020](https://www.discodsp.net/VAFilterDesign_2.1.2.pdf), §5.3, eq. (5.8): the feedback loop; §5.5, eqs. (5.15) and (5.16): the high-pass and band-pass mixes
- **Definition:** [ladder_stages.lean](../../../../src/synth/src/ladder_stages.lean), which generates the Osprey: `entering` solves eq. (5.8), `highMix` is eq. (5.15) and `bandMix` is four times eq. (5.16)
- **Proof:** `trapezoidal`, `loopSolved`, `mixes`, `loopBounded` in [LadderStages.lean](../../../../src/proofs/synth/exact/LadderStages.lean): for every state, share and resonance, the first stage gets the input less the fourth stage's output of that same sample; leaves out floating-point rounding
- **Test:** [ladder_journeys.ospml](../../../../src/synth/tests/ladder_journeys.ospml)

### FormantFilters [SYNTH-MODULES-FORMANTFILTERS]

Three band-passes side by side that sound like a vowel, gliding through A, E, I, O and U. Gliding by equal ratios, the octave shift and the weights 1, ½ and ¼ are our own design.

- **Papers:** [Peterson and Barney 1952](https://doi.org/10.1121/1.1906875): the men's average formants of five vowels, checked against a published copy of the table, not the paper itself; [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), the band-pass with a peak of 0 dB
- **Definition:** [formant_filters.ospml](../../../../src/synth/src/formant_filters.ospml): the fifteen frequencies, `VocoderMath::bandFrequency` for the glide, `VocoderMath::formantFrequency` for the shift and `EqMath` for the band-pass
- **Proof:** `bandSpacing`, `formantOctaveShift` in [VocoderMath.lean](../../../../src/proofs/synth/exact/VocoderMath.lean), and `prototypes` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): the glide moves by equal ratios, an octave doubles the frequency, and each band-pass is its analogue prototype; leaves out floating-point rounding
- **Test:** [formant_journeys.ospml](../../../../src/synth/tests/formant_journeys.ospml)

### EqMath [SYNTH-MODULES-EQMATH]

Puts the coefficients of each EQ section together and divides by the first, runs a section over samples, and gives its response for the drawn curve. The tilt, and the three points at which the matched bell and shelf meet the analogue level, are our own design.

- **Papers:** [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): every bilinear section; [Vicanek 2016](https://www.vicanek.de/articles/BiquadFits.pdf), eqs. (12) and (24)–(29): the matched sections
- **Definition:** [eq_math.ospml](../../../../src/synth/src/eq_math.ospml): the sections, from the formulas of `BiquadMath` and `MatchedMath`
- **Proof:** `prototypes`, `bellPrototype`, `shelfPrototypes`, `firstOrder`, `differenceEquation`, `curveIsResponse` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean), and `fitted`, `edges`, `prototypePowers` in [MatchedMath.lean](../../../../src/proofs/synth/exact/MatchedMath.lean): each section is its analogue prototype, and a matched one has the analogue level at 0 Hz, at the band and at half the rate whenever any section can; leaves out floating-point rounding, and the choice to invert the opposite fit for cuts and shelf boosts, which has tests only
- **Test:** [eq_journeys.ospml](../../../../src/synth/tests/eq_journeys.ospml) and [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### BiquadMath [SYNTH-MODULES-BIQUADMATH]

The coefficients of the second-order EQ sections, the first-order ones, the Q of each section of a steep slope, and the response of a section. The tilt is our own design.

- **Papers:** [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): the coefficients, `A` and `α`; [Butterworth 1930](https://www.changpuak.ch/electronics/downloads/On_the_Theory_of_Filter_Amplifiers.pdf), p. 537, eq. (8): the factors of a steep slope
- **Definition:** [biquad_math.lean](../../../../src/synth/src/biquad_math.lean), which generates the Osprey: `alpha` and `amplitude` are the Cookbook's `α` and `A`, `cascadeQ` is the Q of one Butterworth section and `meetingQ` that of a crossover
- **Proof:** `prototypes`, `decibelsAdd`, `bellPrototype`, `shelfPrototypes`, `firstOrder`, `butterworthFactor`, `splitAddsToAllPass`, `differenceEquation`, `curveIsResponse` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): for every frequency, gain and Q, each section is its analogue prototype; leaves out floating-point rounding, and Butterworth's product of the factors, which is his and is not proved here
- **Test:** [eq_journeys.ospml](../../../../src/synth/tests/eq_journeys.ospml) and [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### MatchedMath [SYNTH-MODULES-MATCHEDMATH]

EQ sections that follow the analogue curve up to half the sample rate, where the bilinear ones are squeezed. Meeting the analogue level at 0 Hz, at the band and at half the rate is our own design; the paper matches other points.

- **Papers:** [Vicanek 2016](https://www.vicanek.de/articles/BiquadFits.pdf), eqs. (11) and (12): the poles; eqs. (24)–(29): the zeros from three powers; eq. (42): the bell
- **Definition:** [matched_math.lean](../../../../src/synth/src/matched_math.lean), which generates the Osprey: `decay`, `ringing` and `poleSum` are eq. (12), `power` is eq. (27), `middle`, `centre`, `lean`, `gap` and `share` solve it, and `bellPower` is eq. (42)
- **Proof:** `polesRing`, `polesFade`, `polesSolve`, `powerIsSize`, `fitted`, `edges`, `prototypePowers` in [MatchedMath.lean](../../../../src/proofs/synth/exact/MatchedMath.lean): the poles are the analogue ones, and the zeros give the wanted power at the three points whenever any section does; leaves out floating-point rounding, and the curve between those points
- **Test:** [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### Equalisers [SYNTH-MODULES-EQUALISERS]

Bell, low and high shelf, notch, band-pass, tilt, and high- and low-pass at 6 to 48 dB an octave, each with frequency, gain and Q. The tilt and the ranges are our own design.

- **Papers:** [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): the sections; [Butterworth 1930](https://www.changpuak.ch/electronics/downloads/On_the_Theory_of_Filter_Amplifiers.pdf), p. 537, eq. (8): the slopes other than 12 dB an octave
- **Definition:** [equalisers.ospml](../../../../src/synth/src/equalisers.ospml): which sections each shape and slope is made of, from `EqMath`
- **Proof:** `prototypes`, `bellPrototype`, `shelfPrototypes`, `firstOrder`, `butterworthFactor`, `differenceEquation`, `curveIsResponse` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): each section is its prototype, and a steep slope's sections are factors of Butterworth's; leaves out floating-point rounding, and that the factors multiply to his whole curve, which is tested at eight slopes
- **Test:** [eq_journeys.ospml](../../../../src/synth/tests/eq_journeys.ospml)

### StereoEqs [SYNTH-MODULES-STEREOEQS]

An EQ whose bands each sit on both channels, the left, the right, the middle or the side.

- **Papers:** [Blumlein 1933](https://patents.google.com/patent/GB394325A/en): a stereo pair as its sum and its difference; [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): the sections
- **Definition:** [stereo_eqs.ospml](../../../../src/synth/src/stereo_eqs.ospml): runs each band on its placement, with `StereoField` to take the pair apart and rebuild it
- **Proof:** `rebuilt`, `widthMovesSideOnly` in [StereoField.lean](../../../../src/proofs/synth/exact/StereoField.lean): the pair comes back as it was, and changing the side leaves the middle alone; leaves out floating-point rounding
- **Test:** [eq_motion_journeys.ospml](../../../../src/synth/tests/eq_motion_journeys.ospml)

### DynamicEqs [SYNTH-MODULES-DYNAMICEQS]

An EQ band whose gain moves when the signal, or another one, gets loud, by no more than its range. Joining an EQ section to a compressor is our own design.

- **Papers:** [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): the sections; [Giannoulis, Massberg and Reiss 2012](https://aes.org/publications/elibrary-page/?id=16354): the detector, a compressor
- **Definition:** [dynamic_eqs.ospml](../../../../src/synth/src/dynamic_eqs.ospml): the detector from `Compressors`, the gain from `DynamicGains` and the section from `EqMath`
- **Proof:** `cuts`, `boosts` in [DynamicGains.lean](../../../../src/proofs/synth/exact/DynamicGains.lean): below the threshold the band does not move, and it never passes its range; leaves out floating-point rounding, and the section while its gain is moving, which has tests only
- **Test:** [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### DynamicGains [SYNTH-MODULES-DYNAMICGAINS]

How far a dynamic EQ band moves for what its detector asks.

- **Papers:** none, our own design: it limits a gain to a range
- **Definition:** [dynamic_gains.lean](../../../../src/synth/src/dynamic_gains.lean), which generates the Osprey: `shift`
- **Proof:** `cuts`, `boosts` in [DynamicGains.lean](../../../../src/proofs/synth/exact/DynamicGains.lean): the band moves by exactly what is asked until it reaches its range, and never the wrong way; leaves out floating-point rounding
- **Test:** [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### LinearPhaseEqs [SYNTH-MODULES-LINEARPHASEEQS]

An EQ that delays every frequency by the same time, so it changes no phase. It adds a delay of half its length, which it reports. The lengths, 33 to 1025, are our own design.

- **Papers:** [Harris 1978](https://doi.org/10.1109/PROC.1978.10837): the Hann window; [Stockham 1966](https://doi.org/10.1145/1464182.1464209): convolving in blocks
- **Definition:** [linear_phase_eqs.ospml](../../../../src/synth/src/linear_phase_eqs.ospml): the kernel, from the wanted response and `KernelWindows`, and its convolution
- **Proof:** `symmetric` in [KernelWindows.lean](../../../../src/proofs/synth/exact/KernelWindows.lean): the window is the same on both sides, as a linear phase needs; leaves out floating-point rounding, and the convolution, which has tests only
- **Test:** [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### KernelWindows [SYNTH-MODULES-KERNELWINDOWS]

The window that fades out both ends of a linear-phase filter.

- **Papers:** [Harris 1978](https://doi.org/10.1109/PROC.1978.10837): the Hann window
- **Definition:** [kernel_windows.lean](../../../../src/synth/src/kernel_windows.lean), which generates the Osprey: `hann`
- **Proof:** `symmetric` in [KernelWindows.lean](../../../../src/proofs/synth/exact/KernelWindows.lean): the window is the same on both sides, 1 in the middle and never below 0; leaves out floating-point rounding
- **Test:** [dynamic_eq_journeys.ospml](../../../../src/synth/tests/dynamic_eq_journeys.ospml)

### Crossovers [SYNTH-MODULES-CROSSOVERS]

Splits a sound into two to five bands that add back to a flat level. Turning each band by the splits above it, so that all share one phase, lets more than two bands add up.

- **Papers:** [Linkwitz, Crossovers](https://www.linkwitzlab.com/crossovers.htm), allpass crossovers, step 6: two Butterworth sections a side; [Linkwitz 1976](https://aes2.org/publications/elibrary-page/?id=2649): where they were first published, read in its abstract only
- **Definition:** [crossovers.ospml](../../../../src/synth/src/crossovers.ospml): the splits and the all-passes, from `EqMath`
- **Proof:** `splitAddsToAllPass` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): at every frequency, the two sides of a split add to an all-pass; leaves out floating-point rounding, and the sum of three or more bands, which has tests only
- **Test:** [multiband_journeys.ospml](../../../../src/synth/tests/multiband_journeys.ospml)
