# Physical models [SYNTH-ADVANCED-PHYSICAL-PRIMITIVES] [SYNTH-ADVANCED-PHYSICAL-INSTRUMENTS]

PRIMITIVES are the parts: delay lines, losses, all-passes, resonators and exciters. INSTRUMENTS are strings, bars, membranes and combs made of them.

↑ [All synth modules](README.md)

### PhysicalExact [SYNTH-MODULES-PHYSICALEXACT]

The physical models' generated formulas: the gain of a 60 dB decay, the line length that tunes a string loop, the waves that leave a bow, the comb of a struck string, the age of a repeating exciter and one step of the 2-D wave equation. The repeating age is our own design.

- **Papers:** [Jot 1991](https://aes2.org/publications/elibrary-page/?id=5663): the gain of a 60 dB decay over a delay; [Jaffe 1983](https://doi.org/10.2307/3680063): tuning a string loop around its filters' delays; [McIntyre 1983](https://doi.org/10.1121/1.390157): friction between bow and string; [Smith bowed string](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html): the two waves at the bow; [Smith pick](https://www.dsprelated.com/freebooks/pasp/Pick_Position_Comb_Filter.html): the comb of a string struck at a point; [CFL 1928](https://doi.org/10.1007/BF01448839): the largest stable step; [Bilbao NSS](https://www2.ph.ed.ac.uk/~sbilbao/nss.html): the damped 2-D scheme and its energy
- **Definition:** [physical_exact.lean](../../../../src/synth/src/physical_exact.lean), which generates the Osprey: `decayGain`, `loopDelay`, `bowDelta`, `bowInject`, `strikeDelay`, `repeatAge` and `meshUpdate`
- **Proof:** `sixtyDecibels`, `loopIsOnePeriod`, `bowDoesWorkOnlyByMoving`, `nodesStaySilent`, `exciterRepeatInterval`, `meshEnergyNeverGrows` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): a decay falls to a thousandth in exactly its time however it is split; a loop's delays add up to one period; a bow at rest only takes energy out; a harmonic with a node at the strike stays silent; a repeating age stays under its interval; no mode of the membrane can grow. Leaves out floating-point rounding
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### CoupledModes [SYNTH-MODULES-COUPLEDMODES]

Generated Rader–Gold coupled-form two-pole damped resonator step rotating by frequency angle and shrinking by pole radius every sample.

- **Papers:** [Rader 1967](https://doi.org/10.1109/PROC.1967.5634): coupled-form digital resonator rotation and radius decay
- **Definition:** [coupled_modes.lean](../../../../src/synth/src/coupled_modes.lean), which generates the Osprey: `cosine`, `sine`, `real` and `imaginary`
- **Proof:** `energyDecays`, `turnsByAngle` in [CoupledModes.lean](../../../../src/proofs/synth/exact/CoupledModes.lean): proves unforced mode energy multiplies by exactly $r^2$ regardless of angle and a unit vector rotates by exact angle $a$; leaves out floating-point rounding
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### LoopLosses [SYNTH-MODULES-LOOPLOSSES]

Generated Smith one-zero waveguide loop loss filter `gain * ((1 - s) x[n] + s x[n-1])` with brightness-controlled smoothing `s = 0.5 * (1 - brightness)`.

- **Papers:** [Smith loss](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html): one-zero frequency-dependent waveguide loop loss filter
- **Definition:** [loop_losses.lean](../../../../src/synth/src/loop_losses.lean), which generates the Osprey: `smoothing` and `lost`
- **Proof:** `neverGrows` in [LoopLosses.lean](../../../../src/proofs/synth/exact/LoopLosses.lean): proves DC gain is `gain`, Nyquist gain is `gain * brightness`, and output amplitude never exceeds `gain * peak`; leaves out floating-point rounding
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### Allpasses [SYNTH-MODULES-ALLPASSES]

First-order all-pass dispersion filter stretching upper partials with unity magnitude response and a $|a| \le 0.95$ stability margin. The $|a| \le 0.95$ configuration cap is our own design.

- **Card:** Allpass
- **Papers:** [Jaffe 1983](https://doi.org/10.2307/3680063): first-order all-pass string dispersion; [Regalia 1988](https://doi.org/10.1109/5.3286): lossless all-pass sections
- **Definition:** [allpasses.ospml](../../../../src/synth/src/allpasses.ospml): `next` runs `AllpassStages::first`, and `configure` bounds the coefficient
- **Proof:** `firstAllpass` in [AllpassStages.lean](../../../../src/proofs/synth/exact/AllpassStages.lean): what the section gives out and stores equals what it took in and stored, at every sample, so no frequency gains or loses level. The unity magnitude of a steady tone is also proven on the reflected Osprey in `ProductionFft.lean.in`
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### BowedStrings [SYNTH-MODULES-BOWEDSTRINGS]

Two-segment bowed-string digital waveguide with inverting nut and bridge terminations, a bridge one-zero loss filter and a bounded nonlinear bow friction junction. Control bounds and capacity guards are our own design.

- **Papers:** [McIntyre 1983](https://doi.org/10.1121/1.390157): bowed-string stick–slip friction oscillation; [Smith bowed string](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html): two-segment digital waveguide bowed-string junction
- **Definition:** [bowed_strings.ospml](../../../../src/synth/src/bowed_strings.ospml): `bowed` computes relative bow velocity via `PhysicalExact::bowDelta` and injects reflected waves via `PhysicalExact::bowInject`
- **Proof:** `bowDoesWorkOnlyByMoving` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): the energy the bow adds is exactly its push times the string's speed, friction takes away exactly its share of the slip, and a bow that stands still can only take energy out. Tuning and the two coupled lines are covered by tests
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### DelayLines [SYNTH-MODULES-DELAYLINES]

Fixed-capacity FIFO fractional delay line with linear interpolation and sample-rate resampling transfer. Capacity bounds (`2..1920000`) and rate-change resampling are our own design.

- **Card:** FractionalDelay
- **Papers:** [Laakso 1996](https://doi.org/10.1109/79.482137): fractional delay-line indexing and interpolation; [Smith interpolation](https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html), eq. (5.1): linear fractional-sample interpolation
- **Definition:** [delay_lines.ospml](../../../../src/synth/src/delay_lines.ospml): `tap` reads `delay` samples back through `Interpolation::linear`, and `push` keeps the capacity constant
- **Proof:** `linearExact` in [Interpolation.lean](../../../../src/proofs/synth/exact/Interpolation.lean): a read between two samples lies between them, and is the sample itself on a whole one. `delayPropagation` and `delayFullTraversal`, on the reflected Osprey in `ProductionSpectral.lean.in`, show that a pushed sample moves one slot at a time and leaves last. Refusing a read outside the line is covered by tests
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### Exciters [SYNTH-MODULES-EXCITERS]

Deterministic impulse and coloured-noise burst exciters firing once or repeating at an exact integer sample period. One-pole noise colouring, linear burst decay and exact periodic age wrapping are our own design.

- **Card:** Exciter
- **Papers:** [Park 1988](https://doi.org/10.1145/63039.63042): Park–Miller PRNG for deterministic noise excitation
- **Definition:** [exciters.ospml](../../../../src/synth/src/exciters.ospml): `aged` wraps repeating burst ages via `PhysicalExact::repeatAge`
- **Proof:** `exciterRepeatInterval` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): proves repeating exciter age stays strictly in $[0, \text{interval})$, increments by 1 between triggers, and restarts at exact period `interval`
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### LossFilters [SYNTH-MODULES-LOSSFILTERS]

One-zero frequency-dependent loop loss filter damping high frequencies in strings and waveguides without amplifying any frequency.

- **Card:** LossFilter
- **Papers:** [Smith loss](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html): one-zero waveguide loop loss filter
- **Definition:** [loss_filters.ospml](../../../../src/synth/src/loss_filters.ospml): `next` delegates directly to `LoopLosses::smoothing` and `LoopLosses::lost`
- **Proof:** `neverGrows` in [LoopLosses.lean](../../../../src/proofs/synth/exact/LoopLosses.lean): proves output amplitude never exceeds `gain * peak` for every gain and brightness in $[0, 1]$, with exact DC and Nyquist gains
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### Meshes [SYNTH-MODULES-MESHES]

Explicit 5-point finite-difference 2-D wave-equation membrane with fixed zero boundaries and frequency-independent damping. The 2–32 per-side grid limits and discrete excitation/pickup coordinates are our own design.

- **Papers:** [CFL 1928](https://doi.org/10.1007/BF01448839): stability condition $\lambda \le 1/\sqrt{2}$ for explicit 2-D finite-difference wave schemes; [Bilbao NSS](https://www2.ph.ed.ac.uk/~sbilbao/nss.html): discrete energy conservation and damping dissipation of the 5-point 2-D wave equation
- **Definition:** [meshes.ospml](../../../../src/synth/src/meshes.ospml): `advanced` updates every interior point through `PhysicalExact::meshUpdate`, guarded by `courant <= 0.7071` in `configure`
- **Proof:** `meshEnergyNeverGrows` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): proves under $\lambda^2 \le \frac{1}{2}$ and $0 \le \mu \le 8$ that the discrete modal energy is non-negative and drops by exactly $\sigma (u^+ - u^-)^2$ every step, so energy never grows for any $\sigma \ge 0$; 2-D boundary assembly is verified by tests
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### ModalBanks [SYNTH-MODULES-MODALBANKS]

Eight-slot coupled-form modal resonator bank supporting harmonic strings plus idealised bar, circular membrane and bell ratio tables from Fletcher and Rossing (1998): Ch. 2 Table 2.5 (free-free bar), Ch. 3 Table 3.1 (circular membrane Bessel zeros) and Ch. 21 (church bell). The 8-slot layout, 0.45-rate Nyquist mute and string-style strike weighting are our own design.

- **Card:** ModalBank
- **Papers:** [Rader 1967](https://doi.org/10.1109/PROC.1967.5634): coupled-form modal resonators; [Bilbao NSS](https://www2.ph.ed.ac.uk/~sbilbao/nss.html): modal synthesis of bars, plates and membranes; [Fletcher 1998](https://doi.org/10.1007/978-0-387-21603-4), Ch. 2 Table 2.5, Ch. 3 Table 3.1, Ch. 21: idealised bar, circular membrane and bell partial frequency ratios
- **Definition:** [modal_banks.ospml](../../../../src/synth/src/modal_banks.ospml): `mode` prepares up to 8 `Resonators` driven by `CoupledModes`, and `next`/`block` sum their outputs
- **Proof:** `energyDecays`, `turnsByAngle`, `sixtyDecibels` in [CoupledModes.lean](../../../../src/proofs/synth/exact/CoupledModes.lean) and [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): every mode loses exactly its radius squared in energy each sample, turns by its own frequency and falls 60 dB in its decay time. Summing the modes and muting those near half the rate are covered by tests
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### PhysicalMath [SYNTH-MODULES-PHYSICALMATH]

The settings the physical models share: a string's loop loss, angle per sample, bar, membrane and bell mode ratios, the bow's friction table, and the pitch range they accept. Slew, burst envelope, noise colouring and denormal flushing are our own design.

- **Papers:** [Smith loss](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html): one-zero loop loss; [Fletcher 1998](https://doi.org/10.1007/978-0-387-21603-4), Ch. 2, Ch. 3, Ch. 21: idealised bar, membrane and bell modal frequency ratios
- **Definition:** [physical_math.ospml](../../../../src/synth/src/physical_math.ospml): `loopLoss` takes its gain from `PhysicalExact::decayGain`, alongside `omega`, `pitchInBand`, `barRatio`, `membraneRatio`, `bellRatio` and `bowTable`
- **Proof:** `sixtyDecibels` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): the gain behind `loopLoss` falls 60 dB in exactly the decay time. `physicalPitchInBandGuard` and `physicalOmega` are proven on the reflected Osprey in `ProductionAudio.lean.in`. The mode ratios are the textbook's numbers, not derived here
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### Resonators [SYNTH-MODULES-RESONATORS]

Two-pole damped coupled-form resonator whose pole radius enforces an exact 60 dB decay time and whose unforced energy drops by $r^2$ every sample regardless of retuning. `PeakScale` / `ImpulseScale` input normalizations and the 0.45-rate Nyquist guard are our own design.

- **Card:** Resonator
- **Papers:** [Rader 1967](https://doi.org/10.1109/PROC.1967.5634): coupled-form digital resonator structure
- **Definition:** [resonators.ospml](../../../../src/synth/src/resonators.ospml): `coefficients` takes the pole radius from `PhysicalExact::decayGain` over one sample and the turn from `CoupledModes::cosine` and `sine`; `real` and `imaginary` run `CoupledModes`
- **Proof:** `sixtyDecibels`, `energyDecays`, `turnsByAngle` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean) and [CoupledModes.lean](../../../../src/proofs/synth/exact/CoupledModes.lean): the radius is between 0 and 1 and multiplies to exactly 60 dB over the decay time, energy falls by its square each sample, and the state turns by exactly the angle asked for
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### StrikeCombs [SYNTH-MODULES-STRIKECOMBS]

Pick/strike-position feed-forward comb filter `x[n] - x[n - βP]` modelling string excitation at fractional position $\beta \in [0.01, 0.5]$, producing exact spectral nulls at every harmonic multiple of $1 / \beta$. Capacity validation is our own design.

- **Card:** StrikeComb
- **Papers:** [Smith pick](https://www.dsprelated.com/freebooks/pasp/Pick_Position_Comb_Filter.html): feed-forward pick-position comb filter
- **Definition:** [strike_combs.ospml](../../../../src/synth/src/strike_combs.ospml): `delay` calls `PhysicalExact::strikeDelay`, and `next` takes the delayed excitation away from the new one
- **Proof:** `nodesStaySilent` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean): a harmonic with a node where the string is struck fits a whole number of cycles into the delay, so nothing of it is left at any time. `strikePeriodicNull`, on the reflected Osprey in `ProductionFft.lean.in`, shows the same of the running code. Delays between samples are interpolated, which the proof leaves out
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### Waveguides [SYNTH-MODULES-WAVEGUIDES]

Single-delay-loop Karplus–Strong/Smith digital waveguide string combining a fractional delay line, one-zero loop loss filter and first-order all-pass dispersion with pitch-compensated loop delay. Pickup comb, rate-change resampling transfer and capacity bounds are our own design.

- **Card:** Waveguide
- **Papers:** [Karplus 1983](https://doi.org/10.2307/3680062): plucked-string delay-loop synthesis; [Smith strings](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Models.html): digital waveguide loop delay compensation
- **Definition:** [waveguides.ospml](../../../../src/synth/src/waveguides.ospml): `delay` calls `PhysicalExact::loopDelay`, and `looped` chains `LossFilters` (`LoopLosses`) and `Allpasses`
- **Proof:** `loopIsOnePeriod`, `sixtyDecibels`, `neverGrows` in [PhysicalExact.lean](../../../../src/proofs/synth/exact/PhysicalExact.lean) and [LoopLosses.lean](../../../../src/proofs/synth/exact/LoopLosses.lean): the line and both filters' low-frequency delays add up to exactly one period, the loop falls 60 dB in its decay time, and the loss filter never makes a sample larger. The all-pass delays high partials differently on purpose, so they are not claimed to be in tune. The pickup comb and rate changes are covered by tests
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)

### CombFilters [SYNTH-MODULES-COMBFILTERS]

Tuned Karplus–Strong fractional-delay comb filter and 1–6 voice stereo sympathetic chord resonator bank with one-pole loop damping and contractive feedback $|g| \le 0.98$. The multi-voice sympathetic bank and constant-power stereo pan fan are our own design.

- **Papers:** [Karplus 1983](https://doi.org/10.2307/3680062): resonant delay-line comb feedback loop; [Laakso 1996](https://doi.org/10.1109/79.482137): fractional delay-line pitch tuning
- **Definition:** [comb_filters.ospml](../../../../src/synth/src/comb_filters.ospml): `stepOne` reads the line through `DelayLines::tap`, damps it with `Glides::toward` and feeds it back, with `|feedback|` at most 0.98
- **Proof:** `linearExact`, `towardStays` in [Interpolation.lean](../../../../src/proofs/synth/exact/Interpolation.lean) and [Glides.lean](../../../../src/proofs/synth/exact/Glides.lean): neither the read between samples nor the damping gives more than the line holds, so what is fed back is at most 0.98 of it. Tuning and block splits are covered by tests
- **Test:** [comb_filter_journeys.ospml](../../../../src/synth/tests/comb_filter_journeys.ospml)

### Interpolation [SYNTH-MODULES-INTERPOLATION]

Linear fractional-sample interpolation and dry/wet crossfade `a + (b - a) * fraction` (Smith's one-multiply form), returning exact finite endpoints `a` and `b` at `0.0` and `1.0` without floating-point drift, shared across delay lines, wavetables, grains and spectral streams.

- **Papers:** [Smith, Linear Interpolation](https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html), eq. (5.1): two-point linear fractional-sample interpolation
- **Definition:** [interpolation.lean](../../../../src/synth/src/interpolation.lean): `Interpolation::linear`
- **Proof:** `linearExact` in [Interpolation.lean](../../../../src/proofs/synth/exact/Interpolation.lean): proves that `linear a b f` is Smith's equation (5.1) for every `f`, exact endpoints `linear a b 0 = a` and `linear a b 1 = b`, constant preservation `linear a a f = a`, and convexity `a ≤ linear a b f ≤ b` for `0 ≤ f ≤ 1` and `a ≤ b`; leaves out binary64 rounding
- **Test:** [physical_module_journeys.ospml](../../../../src/synth/tests/physical_module_journeys.ospml)
