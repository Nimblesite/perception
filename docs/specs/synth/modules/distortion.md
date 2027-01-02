# Distortion and modulation effects [SYNTH-ADVANCED-NONLINEAR] [SYNTH-ARRANGEMENT-EFFECTS]

NONLINEAR is waveshaping and its antialiasing. ARRANGEMENT-EFFECTS is the analog console and tape models that channels and buses go through.

↑ [All synth modules](README.md)

### DistortionMath [SYNTH-MODULES-DISTORTIONMATH]

Generated mathematical core shared by the distortion, resampling and modulation-effect modules: first-order ADAA quotient, Blackman window and half-band low-pass impulse response, audio-rate ring modulation, wavefolder low-pass gate opening, zero-order sample hold, chorus/phaser feedback injection, rotary cabinet drive, DC-compensated biased saturation, supply-rail clamp and op-amp slew limiter. The low-pass gate, sample hold, feedback injection, rotary drive, biased saturation and console clamps are our own design.

- **Papers:** [Parker 2016](https://dafx16.vutbr.cz/dafxpapers/20-DAFx-16_paper_41-PN.pdf), §2, eq. (8): first-order antiderivative antialiasing quotient; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (32): three-term Blackman window; [Puckette, Multiplying audio signals](https://msp.ucsd.edu/techniques/latest/book-html/node77.html), §5.2: audio-rate ring modulation product
- **Definition:** [distortion_math.lean](../../../../src/synth/src/distortion_math.lean), which generates the Osprey: `adaaQuotient` (Parker eq. 8), `blackmanWindow` (Harris eq. 32), `halfbandKernel`, `ringMod` (Puckette §5.2), `lpgGate`, `holdValue`, `holdCounter`, `chorusFeedback`, `phaserInput`, `rotorDrive`, `biasedSaturate`, `railBound` and `slewStep`
- **Proof:** `adaaExact`, `lpgGateBounds`, `sampleHoldLatch`, `blackmanSymmetricAndEndpoints`, `halfbandCentreAndEven`, `ringModSidebands`, `chorusFeedbackContracts`, `phaserFeedbackStable`, `rotorDriveBounded`, `biasedSaturateZeroAndBounded`, `transparentConsoleIdentity` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): exact real-field properties for every input, judged REAL by Mutant Kit with 100% mutation score; leaves out binary64 rounding
- **Test:** [distortion_module_journeys.ospml](../../../../src/synth/tests/distortion_module_journeys.ospml)

### NonlinearMath [SYNTH-MODULES-NONLINEARMATH]

Bounded waveshaping curves (`tanh`, hard clip, cubic soft clip, sine fold), their continuous antiderivatives, one-pole DC-blocker/damping coefficients and Blackman-windowed half-band resampling taps. The sine wavefolder `sin(π x / 2)` is our own design.

- **Card:** Shaper
- **Papers:** [Parker 2016](https://dafx16.vutbr.cz/dafxpapers/20-DAFx-16_paper_41-PN.pdf), §2, eqs. (8)–(9): antiderivative antialiasing curves and continuous antiderivatives; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (32): three-term Blackman window for `halfband`; [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): one-pole DC-blocking pole coefficient
- **Definition:** [nonlinear_math.ospml](../../../../src/synth/src/nonlinear_math.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `tanh`, `hard`, `cubic`, `fold`, their `*Integral` primitives, `dcCoefficient`, and `halfband` calling `DistortionMath::blackmanWindow` and `DistortionMath::halfbandKernel`
- **Proof:** `blackmanSymmetricAndEndpoints`, `halfbandCentreAndEven` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): the Blackman window vanishes at zero, is symmetric and stays in [0, 1], and the half-band kernel is symmetric with centre tap `0.5 * window` and vanishing even offsets; leaves out binary64 rounding (the four transfer curves and antiderivatives also have reflected proofs in `ProductionWaveshaper.lean.in` and `ProductionAudio.lean.in`)
- **Test:** [distortion_module_journeys.ospml](../../../../src/synth/tests/distortion_module_journeys.ospml)

### Waveshapers [SYNTH-MODULES-WAVESHAPERS]

Bounded mono waveshaper with drive, DC bias, four transfer curves (`tanh`, hard, cubic, sine fold), optional first-order antiderivative antialiasing (ADAA) and a 5 Hz post-shaper DC blocker. Allowed parameter ranges are our own design.

- **Card:** Shaper
- **Papers:** [Parker 2016](https://dafx16.vutbr.cz/dafxpapers/20-DAFx-16_paper_41-PN.pdf), §2, eqs. (8)–(9): first-order antiderivative antialiasing quotient and near-equal midpoint fallback; [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): 5 Hz post-shaper DC blocker
- **Definition:** [waveshapers.ospml](../../../../src/synth/src/waveshapers.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `shaped` evaluates `DistortionMath::adaaQuotient` for separated samples and the midpoint fallback below 1e-5; `next` and `block` apply drive, bias and `DcBlockers::blocked`
- **Proof:** `adaaExact` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): the ADAA quotient is exact on linear and quadratic antiderivatives, invariant under adding an integration constant, and symmetric in both endpoints; leaves out binary64 rounding and the streaming block loop (midpoint fallback and curve rails also have reflected proofs in `ProductionFft.lean.in` and `ProductionWaveshaper.lean.in`)
- **Test:** [main.ospml](../../../../src/synth/tests/main.ospml)

### Wavefolders [SYNTH-MODULES-WAVEFOLDERS]

Multi-stage trigonometric `sin(π x / 2)` wavefolder with symmetry control and 20 Hz DC blocker, paired with a vactrol-style low-pass gate (`LpgBoth`, `LpgVca`, `LpgFilter`). Both the trigonometric sine fold (not the Serge/Lockhart Lambert-W diode circuit) and the exponential-cutoff low-pass gate opening are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eqs. (16)–(17): decoupled one-pole attack/release vactrol envelope; [Zavalishin 2020](https://web.archive.org/web/20260201221722/https://www.native-instruments.com/fileadmin/ni_media/downloads/pdf/VAFilterDesign_2.1.2.pdf), §4.3: TPT state-variable low-pass filter stage; [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): 20 Hz DC blocker after asymmetric folding
- **Definition:** [wavefolders.ospml](../../../../src/synth/src/wavefolders.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `foldBlock` cascades `NonlinearMath::fold` and `DcBlockers::blocked`; `lpgBlock` drives `DistortionMath::lpgGate` and `VoiceMath`'s TPT SVF from `Glides::followed`
- **Proof:** `lpgGateBounds` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): the low-pass gate opening stays within [0, 1], tracks `offset + (1 - offset) * vactrol` inside [0, 1], equals `vactrol` at offset 0 and 1 at offset 1, and clamps out-of-range inputs; leaves out the multi-stage sine cascade and SVF frequency mapping
- **Test:** [wavefolder_journeys.ospml](../../../../src/synth/tests/wavefolder_journeys.ospml)

### BitCrushers [SYNTH-MODULES-BITCRUSHERS]

Bit-depth quantizer (2–24 bit) with mastering triangular-PDF dither, fractional zero-order-hold sample-rate reducer and DC-compensated asymmetric `tanh` tube saturator. The fractional ZOH rate reducer and asymmetric `tanh` tube curve are our own design.

- **Papers:** [Widrow 1996](https://doi.org/10.1109/19.492748), §II: uniform mid-tread quantization grid; [Wannamaker 2000](https://doi.org/10.1109/78.823976), §III: triangular-PDF nonsubtractive dither; [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): 20 Hz DC blocker after biased tube saturation
- **Definition:** [bit_crushers.ospml](../../../../src/synth/src/bit_crushers.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `quantize` calls `Quantizers::nearest`, `stepCrush` drives `DistortionMath::holdValue` and `DistortionMath::holdCounter`, and `tubeSide` calls `DistortionMath::biasedSaturate` and `DcBlockers::blocked`
- **Proof:** `sampleHoldLatch`, `biasedSaturateZeroAndBounded` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): the zero-order hold keeps the held sample below `downsample`, latches at and above `downsample` with counter inside `[1, downsample + 1)`, and biased saturation maps silence to 0 and stays within `[-2/gain, 2/gain]`; leaves out the TPDF dither spectrum and binary64 rounding (quantizer grid rounding is also proved in `Quantizers.lean`)
- **Test:** [bit_crusher_journeys.ospml](../../../../src/synth/tests/bit_crusher_journeys.ospml)

### Oversamplers [SYNTH-MODULES-OVERSAMPLERS]

2× oversampled waveshaping wrapper using symmetric 31-tap Blackman-windowed half-band FIR upsampling and decimation filters with 15 base-rate samples of latency. Tap count (31) is our own design choice.

- **Papers:** [Kahles 2019](https://doi.org/10.17743/jaes.2019.0012): 2x oversampling around nonlinear waveshaping to suppress aliasing; [Harris 1978](https://doi.org/10.1109/PROC.1978.10837), eq. (32): three-term Blackman window for the half-band resampling taps
- **Definition:** [oversamplers.ospml](../../../../src/synth/src/oversamplers.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `coefficients` tabulates 31 taps via `NonlinearMath::halfband` (`DistortionMath::blackmanWindow` and `DistortionMath::halfbandKernel`), and `shapedPair` zero-stuffs, filters, shapes at 2× rate and decimates
- **Proof:** `blackmanSymmetricAndEndpoints`, `halfbandCentreAndEven` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): every tap comes from a symmetric `[0, 1]` Blackman window and symmetric half-band kernel with centre tap `0.5 * window` and vanishing even offsets; leaves out the finite 31-tap truncation ripple and streaming history buffers
- **Test:** [distortion_module_journeys.ospml](../../../../src/synth/tests/distortion_module_journeys.ospml)

### ModDelays [SYNTH-MODULES-MODDELAYS]

Quadrature stereo BBD chorus/flanger and damped stereo ping-pong tape delay with fractional delay interpolation. The quadrature 90° stereo LFO offset and allowed parameter ranges are our own design.

- **Papers:** [Dattorro 1997](https://ccrma.stanford.edu/~dattorro/EffectDesignPart2.pdf): modulated delay-line chorus and flanger topology; [Laakso 1996](https://doi.org/10.1109/79.482137): fractional delay-line interpolation; [Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html): feedback-loop high-frequency damping
- **Definition:** [mod_delays.ospml](../../../../src/synth/src/mod_delays.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `stepChorus` feeds `DistortionMath::chorusFeedback` into stereo `DelayLines`, and `stepPingPong` feeds `Crossfeeds::fed` through `NonlinearMath::optionalDamp`
- **Proof:** `chorusFeedbackContracts` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): every accepted chorus feedback (`|feedback| ≤ 0.95`) strictly contracts wet energy (`≤ 0.9025 * wet² < wet²`), preventing runaway feedback growth; leaves out the delay-line buffer loop and LFO time modulation (ping-pong crossfeed energy conservation is also proved in `Crossfeeds.lean`)
- **Test:** [mod_delay_journeys.ospml](../../../../src/synth/tests/mod_delay_journeys.ospml)

### Phasers [SYNTH-MODULES-PHASERS]

Stereo 2-to-12-stage first-order bilinear allpass phaser with quadrature exponential LFO sweep and `tanh`-saturated resonance feedback. The exponential LFO sweep and soft-saturated feedback injection are our own design.

- **Papers:** [Regalia 1988](https://doi.org/10.1109/5.3286), §II: first-order lossless digital allpass section; [Smith, Phasing with First-Order Allpass Filters](https://www.dsprelated.com/freebooks/pasp/Phasing_First_Order_Allpass_Filters.html): cascaded allpass phaser notch network
- **Definition:** [phasers.ospml](../../../../src/synth/src/phasers.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `stepFrame` injects `DistortionMath::phaserInput` into `cascadeOne`, which chains `AllpassStages::first` with bilinear coefficients from `AllpassStages::coefficient`
- **Proof:** `phaserFeedbackStable` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): with `|saturated| ≤ 1` and `|feedback| ≤ 0.9`, feedback injection stays inside `[-0.9, 0.9]` with energy `≤ 0.81 < 1`, guaranteeing bounded feedback alongside the lossless allpass stages proved in `AllpassStages.lean`; leaves out the multi-stage LFO sweep loop
- **Test:** [phaser_journeys.ospml](../../../../src/synth/tests/phaser_journeys.ospml)

### RingModulators [SYNTH-MODULES-RINGMODULATORS]

Audio-rate sine ring modulator, eight-pole polyphase IIR Hilbert single-sideband Bode frequency shifter and stereo quadrature tremolo / auto-panner. Allowed parameter ranges are our own design.

- **Papers:** [Puckette, Multiplying audio signals](https://msp.ucsd.edu/techniques/latest/book-html/node77.html), §5.2: ring modulation sum-and-difference sidebands and sinusoidal amplitude modulation; [Weaver 1956](https://doi.org/10.1109/JRPROC.1956.275061): quadrature single-sideband frequency shifting; [Niemitalo, Hilbert transform pair](https://yehar.com/blog/?p=368): eight-pole polyphase IIR allpass Hilbert network
- **Definition:** [ring_modulators.ospml](../../../../src/synth/src/ring_modulators.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `ringBlock` multiplies via `DistortionMath::ringMod`, `freqShiftBlock` runs Niemitalo's four-stage chains via `AllpassStages::second` into `Sidebands::shifted`, and `autoPanBlock` modulates gain via `Sidebands::tremolo`
- **Proof:** `ringModSidebands` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): multiplying two sinusoids produces only sum and difference sidebands with zero carrier bleed on silence; leaves out the finite-band Hilbert phase approximation error (single-sideband shifting, tremolo gain bounds and allpass energy conservation are also proved in `Sidebands.lean` and `AllpassStages.lean`)
- **Test:** [ring_mod_journeys.ospml](../../../../src/synth/tests/ring_mod_journeys.ospml)

### Shifters [SYNTH-MODULES-SHIFTERS]

Polyphase IIR Hilbert single-sideband frequency shifter and ring-modulation mode for patch-graph nodes, storing Niemitalo's eight pole radii (squared per section inside `HilbertSections::passed`). Allowed shift range (−5 to +5 kHz) is our own design.

- **Card:** Shifter
- **Papers:** [Puckette, Multiplying audio signals](https://msp.ucsd.edu/techniques/latest/book-html/node77.html), §5.2: ring-modulation product mode; [Weaver 1956](https://doi.org/10.1109/JRPROC.1956.275061): quadrature single-sideband frequency shifting; [Niemitalo, Hilbert transform pair](https://yehar.com/blog/?p=368): four-stage polyphase allpass Hilbert pair pole radii
- **Definition:** [shifters.ospml](../../../../src/synth/src/shifters.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `firstCoefficients` and `secondCoefficients` hold Niemitalo's pole radii, `stepSection` and `hilbertScan` run `HilbertSections::passed`, and `next` / `block` select `DistortionMath::ringMod` or `Sidebands::shifted`
- **Proof:** `ringModSidebands` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): ring mode produces exact sum and difference sidebands with zero carrier bleed on silence; leaves out the finite-band Hilbert 90° phase ripple (allpass section energy conservation and single-sideband combination are also proved in `HilbertSections.lean` and `Sidebands.lean`)
- **Test:** [distortion_module_journeys.ospml](../../../../src/synth/tests/distortion_module_journeys.ospml)

### RotarySpeakers [SYNTH-MODULES-ROTARYSPEAKERS]

Dual-rotor Leslie 122 rotary speaker cabinet simulator with an 800 Hz horn/drum crossover, independent mechanical horn and drum spin-up/down inertia, stereo Doppler delay modulation, directional microphone AM and cabinet overdrive. The preset rotor speeds (0.8/6.8 Hz horn, 0.65/5.8 Hz drum), microphone AM depths and `tanh` overdrive gain curve are our own design.

- **Papers:** [Smith 2002](https://ccrma.stanford.edu/~jos/doppler/dafx02.pdf): Doppler delay modulation and directional amplitude modulation model of the Leslie speaker; [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): 800 Hz second-order horn/drum biquad crossover; [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (7): one-pole rotor inertia time constant
- **Definition:** [rotary_speakers.ospml](../../../../src/synth/src/rotary_speakers.ospml), [distortion_math.lean](../../../../src/synth/src/distortion_math.lean) and [glides.lean](../../../../src/synth/src/glides.lean): `stepFrame` updates rotor speeds with `Glides::toward` and cabinet overdrive with `DistortionMath::rotorDrive`
- **Proof:** `rotorDriveBounded`, `towardSettles` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean) and [Glides.lean](../../../../src/proofs/synth/exact/Glides.lean): every inertia step with `0 ≤ keep < 1` leaves the target speed fixed and strictly contracts squared distance to the target, so both horn and drum settle on their target RPM, and cabinet overdrive bypasses verbatim at zero drive while staying bounded by `1 / (1 + drive * 0.5)` for positive drive; leaves out the stereo Doppler delay loop
- **Test:** [rotary_journeys.ospml](../../../../src/synth/tests/rotary_journeys.ospml)

### TapeMachines [SYNTH-MODULES-TAPEMACHINES]

Reel-to-reel mastering tape emulation with a bell-EQ head bump, DC-compensated asymmetric `tanh` flux saturation, one-pole high-frequency rolloff, dual-LFO capstan wow/flutter and deterministic hiss. The memoryless asymmetric `tanh` flux curve, 0.7 Hz wow / 6.3 Hz flutter rates, head-bump `Q = 1.2`, deterministic hiss and one-pole HF rolloff (a simplified stand-in rather than Wallace's exponential spacing loss or Chowdhury's Jiles-Atherton hysteresis) are our own design.

- **Papers:** [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/): bell biquad for the low-frequency head bump; [Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html): one-pole low-pass high-frequency rolloff; [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): 10 Hz DC blocker after biased saturation
- **Definition:** [tape_machines.ospml](../../../../src/synth/src/tape_machines.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `applyFlux` evaluates `DistortionMath::biasedSaturate`, `bumpSection` builds a Cookbook bell, `applyDc` calls `DcBlockers::blocked`, and `stepChannel` applies `NonlinearMath::optionalDamp`
- **Proof:** `biasedSaturateZeroAndBounded` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): DC-compensated flux saturation maps silence to exact 0 for every positive gain, recovers `satBiased - satBias` at unity gain and stays within `[-2/gain, 2/gain]`; leaves out the transport wow/flutter delay modulation and hiss generator
- **Test:** [tape_machine_journeys.ospml](../../../../src/synth/tests/tape_machine_journeys.ospml)

### AnalogSumming [SYNTH-MODULES-ANALOGSUMMING]

Analog console channel and bus summing with per-channel and bus soft saturation, subsonic and high-frequency band limits, deterministic seeded noise, per-channel gain tolerance, crosstalk, supply-rail clipping and op-amp slew limiting. Every non-ideality defaults to zero for a bit-exact plain sum. The uniform noise floor, gain tolerance, adjacent-channel crosstalk, soft saturation, supply-rail clamp and slew limiter are our own design.

- **Papers:** [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): subsonic low-cut high-pass stage; [Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html): one-pole high-frequency rolloff
- **Definition:** [analog_summing.ospml](../../../../src/synth/src/analog_summing.ospml) and [distortion_math.lean](../../../../src/synth/src/distortion_math.lean): `saturate` calls `DistortionMath::biasedSaturate` when `drive > 0`, `railClip` calls `DistortionMath::railBound`, `applySlew` calls `DistortionMath::slewStep`, and `stepBus` calls `NonlinearMath::lowCut` and `NonlinearMath::optionalDamp`
- **Proof:** `transparentConsoleIdentity` in [DistortionMath.lean](../../../../src/proofs/synth/exact/DistortionMath.lean): when `limit = 0` and `maxStep = 0`, both clamping stages are exact identity (matching the transparent plain sum), while positive settings bound output to `[-limit, limit]` and per-sample step to `[-maxStep, maxStep]` in both directions; leaves out the multi-channel crosstalk and noise sum loops
- **Test:** [analog_summing_journeys.ospml](../../../../src/synth/tests/analog_summing_journeys.ospml)

### AllpassStages [SYNTH-MODULES-ALLPASSSTAGES]

Generated first-order and two-sample-step all-pass difference equations plus the bilinear 90-degree phase-shift coefficient, used by phasers and Hilbert chains.

- **Papers:** [Regalia 1988](https://doi.org/10.1109/5.3286), Proc. IEEE 76(1), pp. 19–37: lossless first- and second-order digital all-pass filter sections
- **Definition:** [allpass_stages.lean](../../../../src/synth/src/allpass_stages.lean): `AllpassStages::coefficient`, `AllpassStages::first` and `AllpassStages::second`
- **Proof:** `firstAllpass`, `secondLossless`, `coefficientStable` in [AllpassStages.lean](../../../../src/proofs/synth/exact/AllpassStages.lean): first- and two-step sections conserve stored plus output energy at every sample, pass DC unchanged and invert Nyquist, and the bilinear coefficient stays strictly inside `(-1, 1)` for every positive warped frequency; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)

### Crossfeeds [SYNTH-MODULES-CROSSFEEDS]

Generated stereo ping-pong delay-line crossfeed blend feeding each channel a convex mix of its own and its partner's output scaled by `feedback`.

- **Papers:** [Householder](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html): passive energy-conserving delay-line feedback mixing
- **Definition:** [crossfeeds.lean](../../../../src/synth/src/crossfeeds.lean): `Crossfeeds::fed`
- **Proof:** `energyFed` in [Crossfeeds.lean](../../../../src/proofs/synth/exact/Crossfeeds.lean): for every crossfeed blend in `[0, 1]`, the combined feedback energy is `f² (l² + r²) - 2 f² c (1 - c) (l - r)² ≤ f² (l² + r²)`, so mixing never adds energy; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)

### DcBlockers [SYNTH-MODULES-DCBLOCKERS]

Generated first-order DC blocking filter `x[n] - x[n-1] + c · y[n-1]` removing steady DC offsets after asymmetric saturation and console summing.

- **Papers:** [Smith DC](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html): first-order high-pass DC blocker with zero at DC and pole at `c`
- **Definition:** [dc_blockers.lean](../../../../src/synth/src/dc_blockers.lean): `DcBlockers::blocked`
- **Proof:** `offsetDies` in [DcBlockers.lean](../../../../src/proofs/synth/exact/DcBlockers.lean): constant inputs decay by `c` per sample, and alternating Nyquist inputs reach the exact steady gain `2 / (1 + c)`; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)

### HilbertSections [SYNTH-MODULES-HILBERTSECTIONS]

Generated two-sample-step all-pass section `a² (x[n] + y[n-2]) - x[n-2]` forming the polyphase IIR Hilbert transform pair in single-sideband frequency shifters.

- **Papers:** [Regalia 1988](https://doi.org/10.1109/5.3286), Proc. IEEE 76(1), pp. 19–37: lossless digital all-pass sections; [Niemitalo](https://yehar.com/blog/?p=368): eight-pole polyphase IIR Hilbert pair structure
- **Definition:** [hilbert_sections.lean](../../../../src/synth/src/hilbert_sections.lean): `HilbertSections::passed`
- **Proof:** `sectionLossless` in [HilbertSections.lean](../../../../src/proofs/synth/exact/HilbertSections.lean): exact two-step energy conservation `(1 - a⁴) y² + next² = (1 - a⁴) x² + held²` at every sample, changing phase without altering magnitude; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)

### Quantizers [SYNTH-MODULES-QUANTIZERS]

Generated uniform mid-tread quantizer `floor (x * levels + dither + 0.5) / levels` used by bit-crushers with optional triangular dither.

- **Papers:** [Widrow 1996](https://doi.org/10.1109/19.492748), IEEE TIM 45(2), pp. 353–361: uniform quantization error bounds; [Wannamaker 2000](https://doi.org/10.1109/78.823976), IEEE TSP 48(2), pp. 499–516: nonsubtractive dither quantization
- **Definition:** [quantizers.lean](../../../../src/synth/src/quantizers.lean): `Quantizers::nearest`
- **Proof:** `onGrid`, `halfStep` in [Quantizers.lean](../../../../src/proofs/synth/exact/Quantizers.lean): every quantized output lands on an exact integer grid step within `(-0.5, 0.5]` steps of the dithered input for every positive `levels`; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)

### Sidebands [SYNTH-MODULES-SIDEBANDS]

Generated Weaver single-sideband frequency-shift mixer `i · cos a - q · sin a` and bounded tremolo amplitude-modulation gain `1 - 0.5 * depth * (1 - wave)`.

- **Papers:** [Weaver 1956](https://doi.org/10.1109/JRPROC.1956.275061), Proc. IRE 44(12), pp. 1703–1705: quadrature single-sideband frequency shifting
- **Definition:** [sidebands.lean](../../../../src/synth/src/sidebands.lean): `Sidebands::shifted` and `Sidebands::tremolo`
- **Proof:** `oneSideband`, `tremoloSpan` in [Sidebands.lean](../../../../src/proofs/synth/exact/Sidebands.lean): quadrature mixing shifts `cos θ` to exact `cos (θ + a)` with zero image sideband, and tremolo gain stays inside `[1 - depth, 1]` hitting both endpoints; leaves out binary64 rounding
- **Test:** [formula_primitives_journeys.ospml](../../../../src/synth/tests/formula_primitives_journeys.ospml)
