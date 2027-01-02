# Reverb

Diffusion, feedback networks, springs and recorded rooms.

↑ [All synth modules](README.md)

### ChirpStages [SYNTH-MODULES-CHIRPSTAGES]

One-multiplier first-order all-pass stage used both as a spring chirp dispersion cell and as a Schroeder all-pass section around a delay line.

- **Papers:** [Regalia 1988](https://doi.org/10.1109/5.3286): one-multiplier lossless all-pass section; [Schroeder 1961](https://doi.org/10.1109/tau.1961.1166351): all-pass reverberator unit $v = x + g d$, $y = d - g v$
- **Definition:** [chirp_stages.lean](../../../../src/synth/src/chirp_stages.lean), which generates the Osprey: `passed` and `kept`
- **Proof:** `chirpLossless`, `schroederLossless` in [ChirpStages.lean](../../../../src/proofs/synth/exact/ChirpStages.lean): lossless weighted energy conservation for every coefficient and input, plus exact steady-state pass-through; leaves out floating-point rounding
- **Test:** [reverb_module_journeys.ospml](../../../../src/synth/tests/reverb_module_journeys.ospml)

### Reflections [SYNTH-MODULES-REFLECTIONS]

Generated per-line Householder reflection formula $I - \frac{2}{N}\mathbf{1}\mathbf{1}^\top$ for orthogonal delay-network feedback mixing across any number of lines.

- **Papers:** [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): Householder feedback matrix $I - \frac{2}{N}\mathbf{1}\mathbf{1}^\top$
- **Definition:** [reflections.lean](../../../../src/synth/src/reflections.lean), which generates the Osprey: `reflected`
- **Proof:** `energyKept` in [Reflections.lean](../../../../src/proofs/synth/exact/Reflections.lean): proves exact sum-of-squares energy preservation and common-mode sign inversion over any non-empty line count; leaves out floating-point rounding
- **Test:** [reverb_module_journeys.ospml](../../../../src/synth/tests/reverb_module_journeys.ospml)

### Diffusers [SYNTH-MODULES-DIFFUSERS]

Series Schroeder all-pass diffusion chain that smears transients in time with a flat unity magnitude response. The $|g| \le 0.9$ stability cap and fractional delay-line tapping are our own design.

- **Papers:** [Schroeder 1961](https://doi.org/10.1109/tau.1961.1166351): all-pass reverberator section with unity magnitude response
- **Definition:** [diffusers.ospml](../../../../src/synth/src/diffusers.ospml): `stage` applies `ChirpStages::kept` and `ChirpStages::passed` around each fractional `DelayLines::tap`, guarded by `valid`
- **Proof:** `schroederLossless` in [ChirpStages.lean](../../../../src/proofs/synth/exact/ChirpStages.lean): proves each all-pass stage conserves energy for every gain and delayed sample; delay-line interpolation and multi-stage scheduling are covered by tests
- **Test:** [reverb_module_journeys.ospml](../../../../src/synth/tests/reverb_module_journeys.ospml)

### FeedbackMatrices [SYNTH-MODULES-FEEDBACKMATRICES]

Lossless orthogonal Householder mixing matrix over any list of feedback lines so only per-line gains and damping control decay.

- **Papers:** [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): Householder reflection $I - \frac{2}{N}\mathbf{1}\mathbf{1}^\top$; [Jot 1991](https://aes2.org/publications/elibrary-page/?id=5663): unitary feedback matrix in feedback delay networks
- **Definition:** [feedback_matrices.ospml](../../../../src/synth/src/feedback_matrices.ospml): `householder` sums the lines and maps `Reflections::reflected` over every entry
- **Proof:** `energyKept` in [Reflections.lean](../../../../src/proofs/synth/exact/Reflections.lean): proves exact energy conservation and common-mode inversion for any non-empty line list; leaves out floating-point rounding
- **Test:** [reverb_module_journeys.ospml](../../../../src/synth/tests/reverb_module_journeys.ospml)

### Reverbs [SYNTH-MODULES-REVERBS]

Four-line Householder feedback-delay-network reverb preceded by two series Schroeder input diffusers, with per-line $T_{60}$ decay gains, one-pole damping and a lossless freeze mode. The mutually prime base lengths, alternating-sign output tap and freeze policy are our own design.

- **Card:** Reverb
- **Papers:** [Jot 1991](https://aes2.org/publications/elibrary-page/?id=5663): feedback delay network with per-line $T_{60}$ decay gains; [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): lossless 4×4 Householder feedback matrix; [Schroeder 1961](https://doi.org/10.1109/tau.1961.1166351): series input all-pass diffusers
- **Definition:** [reverbs.ospml](../../../../src/synth/src/reverbs.ospml): `gain` calls `PhysicalExact::decayGain`, `diffuse` runs `Diffusers::next`, and `networked` mixes through `FeedbackMatrices::householder` and `Glides::toward`
- **Proof:** `sixtyDecibels`, `energyKept` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean) and [Reflections.lean](../../../../src/proofs/synth/exact/Reflections.lean): the network's mixing keeps the energy of its lines exactly, and each line's gain is below 1 and makes sound fall 60 dB in the decay time whatever the line's length. Reads between samples and freezing are covered by tests
- **Test:** [reverb_module_journeys.ospml](../../../../src/synth/tests/reverb_module_journeys.ospml)

### ShimmerReverbs [SYNTH-MODULES-SHIMMERREVERBS]

Stereo four-line Householder FDN shimmer reverb with a click-free dual-tap Hann-windowed pitch shifter inside the feedback loop. The prime tank lengths, 512-sample dual-tap pitch shifter, stereo tap matrix and `cathedral` preset are our own design.

- **Papers:** [Jot 1991](https://aes2.org/publications/elibrary-page/?id=5663): a feedback delay network with a decay gain on each line; [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): lossless mixing; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837): the Hann window that fades between the shifter's two taps
- **Definition:** [shimmer_reverbs.ospml](../../../../src/synth/src/shimmer_reverbs.ospml): `stepShifter` fades its two taps through `KernelWindows::hann` and `Interpolation::linear`, and `stepFrame` feeds the shifted sound back at `PhysicalExact::decayGain`
- **Proof:** `sixtyDecibels`, `linearExact` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean) and [Interpolation.lean](../../../../src/proofs/synth/exact/Interpolation.lean): the fade between the two taps, and the blend of shifted and plain sound, never leave the range of what goes in, and every line's gain is below 1. The octave bloom and block splits are covered by tests
- **Test:** [shimmer_journeys.ospml](../../../../src/synth/tests/shimmer_journeys.ospml)

### SpringReverbs [SYNTH-MODULES-SPRINGREVERBS]

Stereo dual-spring surf and dub reverb tank combining two detuned feedback delay loops with six-stage dispersive chirp all-pass cascades, one-pole tonal damping and `tanh` drip excitation. The 11.3 ms and 14.9 ms loop delays, 6-stage cascade count, 0.94 second-tank detuning, 0.95 feedback cap, 0.76 dispersion scaling, `tanh` drip excitation and `surfTank` preset are our own design.

- **Papers:** [Abel 2006](https://www.aes.org/e-lib/browse.cfm?elib=13788): dispersive all-pass cascade inside a spring waveguide loop; [Bilbao 2010](https://doi.org/10.1109/TASL.2009.2031506): helical spring chirp dispersion; [Schroeder 1961](https://doi.org/10.1109/tau.1961.1166351): first-order all-pass feedback section; [Regalia 1988](https://doi.org/10.1109/5.3286): lossless one-multiplier all-pass stages
- **Definition:** [spring_reverbs.ospml](../../../../src/synth/src/spring_reverbs.ospml): `cascadeAllpass` runs six `ChirpStages` cells, and `feedbackFor` takes `PhysicalExact::decayGain` up to 0.95
- **Proof:** `sixtyDecibels`, `chirpLossless` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean) and [ChirpStages.lean](../../../../src/proofs/synth/exact/ChirpStages.lean): the loop's gain is above 0 and below 1 and falls 60 dB in the decay time, and every chirp stage is lossless. The 0.95 cap shortens only decays longer than it allows. Stereo, tone and block splits are covered by tests
- **Test:** [spring_reverb_journeys.ospml](../../../../src/synth/tests/spring_reverb_journeys.ospml)

### Convolvers [SYNTH-MODULES-CONVOLVERS]

Uniformly partitioned FFT overlap-add stereo impulse-response convolver with optional RMS energy normalization, pre-delay padding and a synthetic stereo hall IR generator. Uniform power-of-two partitioning (64 to 2048), energy normalization, pre-delay padding and `syntheticHall` are our own design.

- **Papers:** [Stockham 1966](https://doi.org/10.1145/1464182.1464209): FFT overlap-add block convolution; [Gardner 1995](https://www.aes.org/e-lib/browse.cfm?elib=7957): partitioned convolution splitting an impulse response into summed frequency-domain blocks
- **Definition:** [convolvers.ospml](../../../../src/synth/src/convolvers.ospml): `convolveBlock` adds the products of partition spectra, `convolveOne` overlap-adds the blocks, and `syntheticHall` decays through `PhysicalExact::decayGain`
- **Proof:** `sixtyDecibels` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): the synthetic hall falls 60 dB in exactly its decay time. That partitioned convolution equals direct convolution is not proven; tests compare the two sample by sample
- **Test:** [convolver_journeys.ospml](../../../../src/synth/tests/convolver_journeys.ospml)
