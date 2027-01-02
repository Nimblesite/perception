# Dynamics, mixing and mastering

Level control and stereo, from one channel to the finished mix.

↑ [All synth modules](README.md)

### DynamicsExact [SYNTH-MODULES-DYNAMICSEXACT]

The dynamics family's generated formulas: the compressor's soft-knee curve and its make-up, the gain that brings a peak to the limiter's ceiling, the last clamp, and the gate's open and shut rule. The make-up, the needed gain and the clamp are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (4): the soft-knee static curve; [Zolzer 2011](https://doi.org/10.1002/9781119991298), Ch. 4: the gate's hysteresis
- **Definition:** [dynamics_exact.lean](../../../../src/synth/src/dynamics_exact.lean), which generates the Osprey: `curve`, `makeup`, `required`, `ceilinged` and `opens`
- **Proof:** `kneeTouchesBothLines`, `makeupRestoresShare`, `neededGainHolds`, `neverAboveCeiling`, `wavesDoNotChatter` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): the curve has no jump and no corner and never makes a level louder; make-up gives back exactly the share asked for; any gain up to the needed one keeps its peak inside the ceiling; nothing leaves the clamp above the ceiling; a gate changes back only after the level has moved by more than the hysteresis. Leaves out floating-point rounding
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### OnsetShares [SYNTH-MODULES-ONSETSHARES]

Normalized differential envelope lead formula scaling transient attack and sustain gain adjustments independently of input level. The three-envelope normalized onset share is our own design.

- **Papers:** none, our own design: normalized differential envelope share `(one - other) / (one + 1e-6)` clamped at 0
- **Definition:** [onset_shares.lean](../../../../src/synth/src/onset_shares.lean), which generates the Osprey: `lead`
- **Proof:** `leadIsShare` in [OnsetShares.lean](../../../../src/proofs/synth/exact/OnsetShares.lean): proves for every non-negative pair of envelope levels that `lead` stays in `[0, 1)`, equals `0` whenever `one ≤ other`, and equals the exact share of `one + 1e-6` otherwise; leaves out floating-point rounding
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### StereoField [SYNTH-MODULES-STEREOFIELD]

Generated Blumlein Mid/Side stereo encoding (`mid`, `side`) and width-scaled decoding (`left`, `right`).

- **Papers:** [Blumlein 1933](https://patents.google.com/patent/GB394325A/en): Mid/Side sum-and-difference stereo transformation
- **Definition:** [stereo_field.lean](../../../../src/synth/src/stereo_field.lean), which generates the Osprey: `mid`, `side`, `left` and `right`
- **Proof:** `rebuilt`, `widthMovesSideOnly`, `power` in [StereoField.lean](../../../../src/proofs/synth/exact/StereoField.lean): proves exact round-trip reconstruction at width `1`, invariance of `mid` under arbitrary width changes (with width `0` collapsing to mono), and exact stereo power decomposition; leaves out floating-point rounding
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### DynamicsMath [SYNTH-MODULES-DYNAMICSMATH]

Gain laws shared by the compressor, limiter and gate. From Giannoulis, Massberg and Reiss (2012): the reduction the static curve asks for (`reduction`), the one-pole coefficient (`coefficient`) and the smooth decoupled peak detector (`smoothed`). From ITU-R BS.1770 Annex 2: reading true peaks from an oversampled signal (`oversampleTap`, `truePeak`). The two-speed release (`programmed`) and the peak/RMS blend (`detected`) are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eqs. (4), (7), (16)–(17): soft-knee static gain curve, one-pole smoothing coefficient and decoupled smooth peak detector; [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en), Annex 2: oversampled true-peak measurement
- **Definition:** [dynamics_math.ospml](../../../../src/synth/src/dynamics_math.ospml): `reduction` calls `DynamicsExact::curve`, alongside `coefficient`, `smoothed`, `expansion`, `oversampleTap`, `held` and `averaged`
- **Proof:** `kneeTouchesBothLines` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): the curve behind `reduction`, for every level. The expander, detector, moving average and blends are also proven on the reflected Osprey in `ProductionControl.lean.in` and `ProductionDynamics.lean.in`. Nothing is proven about the oversampling filter's response
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### Compressors [SYNTH-MODULES-COMPRESSORS]

Multichannel linked feed-forward compressor with peak/RMS detector blend, soft-knee static curve, program-dependent dual release, optional Butterworth high-pass sidechain filter and parallel dry/wet mix. The program-dependent dual detector, peak/RMS blend and sidechain HPF routing are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eqs. (4), (7), (16)–(17): feed-forward log-domain compressor curve and decoupled smooth detector
- **Definition:** [compressors.ospml](../../../../src/synth/src/compressors.ospml): `loudest` takes the loudest channel's level, `DynamicsMath::reduction` turns it into one gain, and `applied` scales every channel by that gain
- **Proof:** `kneeTouchesBothLines`, `makeupRestoresShare` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): the static curve never makes a level louder and has no jump or corner, and make-up gives back exactly the share asked for. Linking, block splits and the sidechain high-pass are covered by tests
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### Limiters [SYNTH-MODULES-LIMITERS]

Brick-wall lookahead true-peak limiter with 16× oversampled Hann-sinc true-peak detection (GPU-accelerated at ≥ 4096 frames), van Herk linear-time lookahead minimum hold, program-dependent release, moving-average smoothing and final ceiling clamp. The lookahead running minimum, moving-average shaping and GPU crossover threshold are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354): decoupled release smoothing; [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en), Annex 2: measuring true peaks on an oversampled signal
- **Definition:** [limiters.ospml](../../../../src/synth/src/limiters.ospml): `DynamicsExact::required` gives each peak's gain, and `limitedAt` clamps each scaled sample through `DynamicsExact::ceilinged`
- **Proof:** `neededGainHolds`, `neverAboveCeiling` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): any gain from 0 up to what a peak needs, such as the minimum and average the limiter takes, keeps that peak inside the ceiling, and no sample ever leaves above it. True peaks between samples, the lookahead delay and GPU parity are covered by tests
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### Multibands [SYNTH-MODULES-MULTIBANDS]

Multiband compressor and limiter splitting any channel count through Linkwitz–Riley crossovers, applying independent linked dynamics per band and summing the bands back (followed by an optional full-band true-peak limiter). The streaming band-by-band composition and final full-band ceiling stage are our own design.

- **Papers:** [Linkwitz 1976](https://aes2.org/publications/elibrary-page/?id=2649): Linkwitz–Riley crossovers whose summed bands yield a flat-magnitude all-pass response; [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354): per-band feed-forward dynamics
- **Definition:** [multibands.ospml](../../../../src/synth/src/multibands.ospml): `Crossovers` splits, `Compressors` or `Limiters` run on each band, and `summed` adds the bands back
- **Proof:** `splitAddsToAllPass` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): each crossover's two bands add back to an all-pass, so idle bands leave every frequency's level alone; `kneeTouchesBothLines` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): the curve of each band's compressor. Block splits are covered by tests
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### DeEssers [SYNTH-MODULES-DEESSERS]

Split-band and wideband mastering de-esser combining a 24 dB/oct Linkwitz–Riley crossover, a linked compressor detector on the sibilant band, a maximum decibel attenuation range cap and a sidechain listen solo. The range floor clamp, split-band/wideband routing and listen solo are our own design.

- **Papers:** [Linkwitz 1976](https://aes2.org/publications/elibrary-page/?id=2649): 24 dB/oct Linkwitz–Riley crossover splitting the sibilant band; [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354): linked log-domain envelope reduction
- **Definition:** [de_essers.ospml](../../../../src/synth/src/de_essers.ospml): `block` splits at the crossover, runs `Compressors` on the high band and never lets its gain under `-rangeDb`
- **Proof:** `splitAddsToAllPass` in [BiquadMath.lean](../../../../src/proofs/synth/exact/BiquadMath.lean): with nothing to cut, the two bands add back to an all-pass; `kneeTouchesBothLines` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): the curve of its compressor, which never makes sibilance louder. The range cap and listen mode are covered by tests
- **Test:** [de_esser_journeys.ospml](../../../../src/synth/tests/de_esser_journeys.ospml)

### Gates [SYNTH-MODULES-GATES]

Linked multichannel noise gate and downward expander with separate open/close hysteresis thresholds, hold time, floor attenuation cap and an optional one-pole sidechain high-pass filter. The sidechain HPF and streaming state are our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354): downward expansion curve and decoupled attack/release smoothing; [Zolzer 2011](https://doi.org/10.1002/9781119991298), Ch. 4: noise-gate hysteresis thresholds and hold stage
- **Definition:** [gates.ospml](../../../../src/synth/src/gates.ospml): `nextPhase` opens, holds and shuts the gate through `DynamicsExact::opens`
- **Proof:** `wavesDoNotChatter` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): a gate that has just opened shuts only once the level falls by more than the hysteresis, and one that has just shut opens only once it rises by more than that. Hold time and block splits are covered by tests
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### TransientShapers [SYNTH-MODULES-TRANSIENTSHAPERS]

Threshold-independent three-envelope attack and sustain transient shaper linked across arbitrary channel counts. One-pole envelope followers follow Giannoulis, Massberg and Reiss (2012); the three-envelope normalized differential onset share (`OnsetShares::lead`) is our own design.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (7): one-pole attack and release envelope follower coefficients
- **Definition:** [transient_shapers.ospml](../../../../src/synth/src/transient_shapers.ospml): `stepFrame` drives `OnsetShares::lead` on `(fast, slow)` for attack and `(sustain, fast)` for decay tails
- **Proof:** `leadIsShare` in [OnsetShares.lean](../../../../src/proofs/synth/exact/OnsetShares.lean): proves both attack and sustain onset shares stay in `[0, 1)` and vanish whenever the leading envelope does not exceed the reference; level-independence across 20 dB and block splits are verified by tests
- **Test:** [transient_journeys.ospml](../../../../src/synth/tests/transient_journeys.ospml)

### Channels [SYNTH-MODULES-CHANNELS]

Multichannel audio buffer utilities providing channel alignment and finiteness guards, deterministic noise hashes, frame-streaming loops and Blumlein Mid/Side stereo width. Buffer alignment, finiteness guards, deterministic hash noise and streaming helpers are our own design.

- **Papers:** [Blumlein 1933](https://patents.google.com/patent/GB394325A/en): Mid/Side sum-and-difference stereo encoding and width scaling; [RP-036](https://midi.org/default-pan-formula): stereo pan and balance conventions
- **Definition:** [channels.ospml](../../../../src/synth/src/channels.ospml): `stereoWidth` calls `StereoField::mid`, `side`, `left` and `right`, alongside buffer alignment, finiteness and streaming utilities
- **Proof:** `rebuilt`, `widthMovesSideOnly`, `power` in [StereoField.lean](../../../../src/proofs/synth/exact/StereoField.lean): proves Mid/Side stereo width preserves `mid`, reconstructs unity at width `1` and obeys the exact stereo power identity; buffer alignment and finiteness refusals are verified by tests
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)

### StereoImagers [SYNTH-MODULES-STEREOIMAGERS]

Mastering Mid/Side stereo imager combining Blumlein Mid/Side width (0 mono to 2 wide), a Side-only 24 dB/oct Linkwitz–Riley high-pass bass mono-maker and MIDI RP-036 cosine equal-power stereo balance. The streaming Side-only bass mono-maker and neutral bit-exact bypass are our own design.

- **Papers:** [Blumlein 1933](https://patents.google.com/patent/GB394325A/en): Mid/Side stereo width processing; [RP-036](https://midi.org/default-pan-formula): cosine equal-power stereo balance law; [Linkwitz 1976](https://aes2.org/publications/elibrary-page/?id=2649): 24 dB/oct high-pass filter on the Side channel for bass mono-making
- **Definition:** [stereo_imagers.ospml](../../../../src/synth/src/stereo_imagers.ospml): `runImager` and `decodeStereo` encode and decode via `StereoField`, `filterSide` applies the 24 dB/oct Side HPF via `Equalisers`, and `balGainLeft`/`balGainRight` apply cosine balance
- **Proof:** `rebuilt`, `widthMovesSideOnly`, `power` in [StereoField.lean](../../../../src/proofs/synth/exact/StereoField.lean): proves exact Mid/Side reconstruction, mono collapse at width `0`, `mid` invariance and exact stereo power; bass mono-maker correlation and block splits are verified by tests
- **Test:** [stereo_imager_journeys.ospml](../../../../src/synth/tests/stereo_imager_journeys.ospml)

### MasteringChains [SYNTH-MODULES-MASTERINGCHAINS]

One-call stereo mastering pipeline chaining `StereoImagers` (sub-bass mono-maker), `Equalisers` (analog-matched sub HPF and air shelf), `TapeMachines` (optional reel-to-reel glue), `Loudness` (ITU-R BS.1770 integrated LUFS calibration), `Limiters` (16× true-peak brick-wall limiting) and `MixAnalysis` (before/after audit). The stage order, genre presets, ±24 dB calibration clamp and 0.2 dB ceiling headroom are our own design.

- **Papers:** [ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en): integrated loudness, and true peaks on an oversampled signal
- **Definition:** [mastering_chains.ospml](../../../../src/synth/src/mastering_chains.ospml): `calibrateAndLimit` moves the mix to its loudness target by at most 24 dB and limits it 0.2 dB under the ceiling, after `StereoImagers`, `Equalisers` and `TapeMachines`
- **Proof:** `neverAboveCeiling` in [DynamicsExact.lean](../../../../src/proofs/synth/exact/DynamicsExact.lean): no sample of a master leaves above the limiter's ceiling. Loudness targets, presets and the audit are covered by tests
- **Test:** [mastering_journeys.ospml](../../../../src/synth/tests/mastering_journeys.ospml)

### Glides [SYNTH-MODULES-GLIDES]

Generated one-pole smoothing step and decoupled attack/release peak follower used across dynamics detectors, smoothers, vocoders, envelope followers and rotary inertia.

- **Papers:** [Giannoulis 2012](https://aes.org/publications/elibrary-page/?id=16354), JAES 60(6), eqs. (16)–(17): one-pole attack/release level detector recursion
- **Definition:** [glides.lean](../../../../src/synth/src/glides.lean): `Glides::toward` and `Glides::followed`
- **Proof:** `towardStays`, `followedStays` in [Glides.lean](../../../../src/proofs/synth/exact/Glides.lean): each smoothing step retains the exact share `keep` of distance to target without overshoot, and the attack/release follower tracks rising inputs with `attack` and falling inputs with `release` while staying inside `[low, high]`; leaves out binary64 rounding
- **Test:** [dynamics_module_journeys.ospml](../../../../src/synth/tests/dynamics_module_journeys.ospml)
