import Order
import Formula_distortion_math
/- Exact properties of src/synth/src/distortion_math.lean [SYNTH-MODULES-DISTORTIONMATH].
   Sources: Parker, Zavalishin and Le Bivic, DAFx-16, §2, eq. (8); Harris, Proc. IEEE 66(1), 1978, eq. (32);
   Puckette, Theory and Technique of Electronic Music, §5.2. -/
open Field Elementary Exact
namespace Exact.synth.DistortionMath
variable {R : Type} [Elementary R]

private theorem le_max_l (a b : R) : a ≤ max a b := by
  change a ≤ if a ≤ b then b else a
  split
  · assumption
  · exact le_refl a

private theorem min_le_l (a b : R) : min a b ≤ a := by
  change (if a ≤ b then a else b) ≤ a
  split
  · exact le_refl a
  · exact le_of_lt (lt_of_not_le a b ‹¬ a ≤ b›)

private theorem le_min_of {a b c : R} (ha : c ≤ a) (hb : c ≤ b) : c ≤ min a b := by
  change c ≤ if a ≤ b then a else b
  split
  · exact ha
  · exact hb

private theorem max_eq_r {a b : R} (h : a ≤ b) : max a b = b := by
  change (if a ≤ b then b else a) = b; rw [if_pos h]

private theorem max_eq_l {a b : R} (h : b ≤ a) : max a b = a := by
  change (if a ≤ b then b else a) = a
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm b a h k
  · rw [if_neg k]

private theorem min_eq_l {a b : R} (h : a ≤ b) : min a b = a := by
  change (if a ≤ b then a else b) = a; rw [if_pos h]

private theorem min_eq_r {a b : R} (h : b ≤ a) : min a b = b := by
  change (if a ≤ b then a else b) = b
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm a b k h
  · rw [if_neg k]

private theorem abs_bound_sq {a b : R} (lo : -b ≤ a) (hi : a ≤ b) : a * a ≤ b * b := by
  have h1 : 0 ≤ b - a := sub_nonneg hi
  have h2 : 0 ≤ b + a := le_by (sub_nonneg lo) (by ring)
  exact le_by (mul_nonneg _ _ h1 h2) (by ring)

/-- [SYNTH-MODULES-WAVESHAPERS] [SYNTH-MODULES-DISTORTIONMATH] Parker 2016, eq. (8): the antiderivative quotient is
    exact on linear and quadratic antiderivatives, invariant under adding a constant to the antiderivative, and
    symmetric in the two endpoints. -/
theorem adaaExact (c d cur prev fCur fPrev : R) (h : cur - prev ≠ 0) :
    adaaQuotient (c * cur + d) (c * prev + d) cur prev = c ∧
    adaaQuotient (cur * cur) (prev * prev) cur prev = cur + prev ∧
    adaaQuotient fPrev fCur prev cur = adaaQuotient fCur fPrev cur prev := by
  have rev : prev - cur ≠ 0 := fun e => h (by rw [show cur - prev = -(prev - cur) by ring, e]; ring)
  unfold adaaQuotient
  refine ⟨div_of h (by ring), div_of h (by ring), div_of rev ?_⟩
  rw [show (fCur - fPrev) / (cur - prev) * (prev - cur) = -((fCur - fPrev) / (cur - prev) * (cur - prev)) by ring, div_mul h]; ring

/-- [SYNTH-MODULES-WAVEFOLDERS] [SYNTH-MODULES-DISTORTIONMATH] The lowpass-gate opening always stays within `[0, 1]`,
    tracks `offset + (1 - offset) * vactrol` inside `[0, 1]`, equals `vactrol` at `offset = 0`, reaches `1` at
    `offset = 1`, and clamps out-of-range inputs at both rails. -/
theorem lpgGateBounds (v o lowV highV : R) (v0 : 0 ≤ v) (v1 : v ≤ 1) (o0 : 0 ≤ o) (o1 : o ≤ 1)
    (hLo : lowV ≤ 0) (hHi : 1 ≤ highV) :
    0 ≤ lpgGate v o ∧ lpgGate v o ≤ 1 ∧
    lpgGate v o = o + (1 - o) * v ∧ lpgGate v 0 = v ∧ lpgGate v 1 = 1 ∧
    lpgGate lowV 0 = 0 ∧ lpgGate highV 0 = 1 := by
  have raw0 : 0 ≤ o + (1 - o) * v := add_nonneg o0 (mul_nonneg _ _ (sub_nonneg o1) v0)
  have raw1 : o + (1 - o) * v ≤ 1 := le_by (mul_nonneg _ _ (sub_nonneg o1) (sub_nonneg v1)) (by ring)
  have g0 : (0 : R) ≤ 1 := zero_le_one
  unfold lpgGate
  have eqIn : min 1 (max 0 (o + (1 - o) * v)) = o + (1 - o) * v := by
    rw [max_eq_r raw0, min_eq_r raw1]
  refine ⟨le_min_of g0 (le_max_l _ _), min_le_l _ _, eqIn, ?_, ?_, ?_, ?_⟩
  · rw [show (0 : R) + (1 - 0) * v = v by ring, max_eq_r v0, min_eq_r v1]
  · rw [show (1 : R) + (1 - 1) * v = 1 by ring, max_eq_r g0, min_eq_l (le_refl 1)]
  · rw [show (0 : R) + (1 - 0) * lowV = lowV by ring, max_eq_l hLo, min_eq_r g0]
  · rw [show (0 : R) + (1 - 0) * highV = highV by ring, max_eq_r (le_trans _ _ _ g0 hHi), min_eq_l hHi]

/-- [SYNTH-MODULES-BITCRUSHERS] [SYNTH-MODULES-DISTORTIONMATH] Zero-order sample hold keeps the previous sample while
    `accum < downsample`, latches the fresh sample at and above `downsample` (including at equality), and keeps the
    counter inside `[1, downsample + 1)`. -/
theorem sampleHoldLatch (held fresh accum downsample : R) (d1 : 1 ≤ downsample) (a0 : 0 ≤ accum)
    (aHi : accum < downsample + 1) :
    (accum < downsample → holdValue held fresh accum downsample = held ∧ holdCounter accum downsample = accum + 1) ∧
    (downsample ≤ accum → holdValue held fresh accum downsample = fresh ∧ holdCounter accum downsample = accum - downsample + 1) ∧
    holdValue held fresh downsample downsample = fresh ∧
    holdCounter downsample downsample = 1 ∧
    1 ≤ holdCounter accum downsample ∧ holdCounter accum downsample < downsample + 1 := by
  have notSelf : ¬ downsample < downsample := fun k => not_le_of_lt _ _ k (le_refl _)
  unfold holdValue holdCounter
  refine ⟨fun h => ⟨if_pos h, if_pos h⟩,
    fun h => ⟨if_neg (fun k => not_le_of_lt _ _ k h), if_neg (fun k => not_le_of_lt _ _ k h)⟩,
    if_neg notSelf, by rw [if_neg notSelf]; ring, ?_, ?_⟩
  · by_cases h : accum < downsample
    · rw [if_pos h]; exact le_by a0 (by ring)
    · rw [if_neg h]; exact le_by (sub_nonneg (le_of_not_lt h)) (by ring)
  · by_cases h : accum < downsample
    · rw [if_pos h]; exact lt_by (sub_pos h) (by ring)
    · rw [if_neg h]
      exact lt_by (add_pos (sub_pos aHi) (sub_nonneg d1)) (by ring)

/-- [SYNTH-MODULES-NONLINEARMATH] [SYNTH-MODULES-OVERSAMPLERS] [SYNTH-MODULES-DISTORTIONMATH] Harris 1978, eq. (32):
    the three-term Blackman window vanishes at zero, is symmetric around zero, factors as
    `(1 - cos phase) * (0.34 - 0.16 * cos phase)`, and stays inside `[0, 1]` for every phase. -/
theorem blackmanSymmetricAndEndpoints (phase : R) :
    blackmanWindow (0 : R) = 0 ∧
    blackmanWindow (-phase) = blackmanWindow phase ∧
    blackmanWindow phase = (1 - cos phase) * (0.34 - 0.16 * cos phase) ∧
    0 ≤ blackmanWindow phase ∧ blackmanWindow phase ≤ 1 := by
  have cSq : cos phase * cos phase ≤ 1 :=
    le_by (square_nonneg (sin phase)) (by rw [← sin_sq_add_cos_sq phase]; ring)
  have cLe1 : cos phase ≤ 1 := by
    by_cases h : cos phase ≤ 1
    · exact h
    · have gt1 : 1 < cos phase := lt_of_not_le _ _ h
      have p1 : 0 < cos phase + 1 := add_pos (lt_le one_pos (le_of_lt gt1)) zero_le_one
      have bad : 0 < cos phase * cos phase - 1 := lt_by (mul_pos (sub_pos gt1) p1) (by ring)
      exact absurd (sub_nonneg cSq) (not_le_of_lt _ _ (lt_by bad (by ring)))
  have cGeNeg1 : -1 ≤ cos phase := by
    by_cases h : -1 ≤ cos phase
    · exact h
    · have ltN1 : cos phase < -1 := lt_of_not_le _ _ h
      have p1 : 0 < -1 - cos phase := sub_pos ltN1
      have p2 : 0 < 1 - cos phase := lt_by (add_pos p1 (le_of_lt two_pos)) (by ring)
      have bad : 0 < cos phase * cos phase - 1 := lt_by (mul_pos p1 p2) (by ring)
      exact absurd (sub_nonneg cSq) (not_le_of_lt _ _ (lt_by bad (by ring)))
  have cos2 : cos ((2 : R) * phase) = 2 * (cos phase * cos phase) - 1 := by
    rw [show (2 : R) * phase = phase + phase by ring, cos_add,
      show cos phase * cos phase - sin phase * sin phase = 2 * (cos phase * cos phase) - (sin phase * sin phase + cos phase * cos phase) by ring,
      sin_sq_add_cos_sq]
  have factored : blackmanWindow phase = (1 - cos phase) * (0.34 - 0.16 * cos phase) := by
    unfold blackmanWindow; rw [cos2]; ring
  have p18 : (0 : R) ≤ 0.18 := by
    rw [show (0.18 : R) = 0.3 * 0.3 + 0.3 * 0.3 by ring]; exact add_nonneg (square_nonneg _) (square_nonneg _)
  have p16 : (0 : R) ≤ 0.16 := by rw [show (0.16 : R) = 0.4 * 0.4 by ring]; exact square_nonneg _
  have p50 : (0 : R) ≤ 0.5 := half_nonneg
  have f1 : 0 ≤ 0.34 - 0.16 * cos phase :=
    le_by (add_nonneg p18 (mul_nonneg _ _ p16 (sub_nonneg cLe1))) (by ring)
  have f2 : 0 ≤ 0.66 - 0.16 * cos phase :=
    le_by (add_nonneg p50 (mul_nonneg _ _ p16 (sub_nonneg cLe1))) (by ring)
  have cPlus1 : 0 ≤ 1 + cos phase := le_by (sub_nonneg cGeNeg1) (by ring)
  refine ⟨?_, ?_, factored, ?_, ?_⟩
  · unfold blackmanWindow
    have z2 : (2 : R) * 0 = 0 := by ring
    rw [z2, cos_zero]; ring
  · unfold blackmanWindow
    have n2 : (2 : R) * -phase = -(2 * phase) := by ring
    rw [n2, cos_neg, cos_neg]
  · rw [factored]; exact mul_nonneg _ _ (sub_nonneg cLe1) f1
  · rw [factored]
    exact le_by (mul_nonneg _ _ cPlus1 f2) (by ring)

/-- [SYNTH-MODULES-NONLINEARMATH] [SYNTH-MODULES-OVERSAMPLERS] [SYNTH-MODULES-DISTORTIONMATH] The half-band impulse
    response equals `0.5 * window` at the centre tap, is symmetric for linear phase, satisfies
    `halfbandKernel w t * (π t) = w * sin(π t / 2)` for every non-zero offset (so every non-zero even offset
    vanishes), and obeys the sinc envelope bound `(halfbandKernel w t * π t)² ≤ w²`. -/
theorem halfbandCentreAndEven (w t : R) (ht : t ≠ 0) :
    halfbandKernel w 0 = 0.5 * w ∧
    halfbandKernel w (-t) = halfbandKernel w t ∧
    halfbandKernel w t * (3.141592653589793 * t) = w * sin (1.5707963267948966 * t) ∧
    (halfbandKernel w t * (3.141592653589793 * t)) * (halfbandKernel w t * (3.141592653589793 * t)) ≤ w * w := by
  have zTrue : ((0 : R) == 0) = true := (beq_iff 0 0).mpr rfl
  have notZero {x : R} (hx : x ≠ 0) : (x == 0) = false := by
    cases h : (x == 0)
    · rfl
    · exact absurd ((beq_iff x 0).mp h) hx
  have hPi : (3.141592653589793 : R) ≠ 0 := by
    have pos : (0 : R) < 3.141592653589793 := by
      rw [show (3.141592653589793 : R) = 1 + (1.46341814 * 1.46341814 + 0.00003325 * 0.00003325 +
        0.00000178 * 0.00000178 + 0.00000005 * 0.00000005) by ring]
      exact add_pos one_pos (add_nonneg (add_nonneg (add_nonneg (square_nonneg _) (square_nonneg _)) (square_nonneg _)) (square_nonneg _))
    exact ne_of_lt pos
  have hNeg : -t ≠ 0 := fun e => ht (by rw [show t = -(-t) by ring, e]; ring)
  have dT : (3.141592653589793 : R) * t ≠ 0 := mul_ne hPi ht
  have dNeg : (3.141592653589793 : R) * -t ≠ 0 := mul_ne hPi hNeg
  have mainEq : halfbandKernel w t * (3.141592653589793 * t) = w * sin (1.5707963267948966 * t) := by
    unfold halfbandKernel; rw [notZero ht, if_neg Bool.false_ne_true, div_mul dT]
  have sinSq : sin (1.5707963267948966 * t) * sin (1.5707963267948966 * t) ≤ 1 :=
    le_by (square_nonneg (cos (1.5707963267948966 * t))) (by rw [← sin_sq_add_cos_sq]; ring)
  refine ⟨by unfold halfbandKernel; rw [zTrue, if_pos rfl], ?_, mainEq, ?_⟩
  · unfold halfbandKernel
    rw [notZero hNeg, notZero ht, if_neg Bool.false_ne_true, if_neg Bool.false_ne_true]
    rw [show (1.5707963267948966 : R) * -t = -(1.5707963267948966 * t) by ring, sin_neg]
    refine div_of dNeg ?_
    rw [show w * sin (1.5707963267948966 * t) / (3.141592653589793 * t) * (3.141592653589793 * -t) =
      -(w * sin (1.5707963267948966 * t) / (3.141592653589793 * t) * (3.141592653589793 * t)) by ring, div_mul dT]; ring
  · rw [mainEq]
    exact le_by (mul_nonneg _ _ (square_nonneg w) (sub_nonneg sinSq)) (by ring)

/-- [SYNTH-MODULES-RINGMODULATORS] [SYNTH-MODULES-SHIFTERS] [SYNTH-MODULES-DISTORTIONMATH] Puckette, §5.2:
    multiplying two sinusoids produces only sum and difference sidebands (`0.5 (cos(a-b) + cos(a+b))` and
    `0.5 (sin(a+b) - sin(a-b))`), with zero carrier bleed when either input is silent. -/
theorem ringModSidebands (a b : R) :
    ringMod (cos a) (cos b) = 0.5 * (cos (a - b) + cos (a + b)) ∧
    ringMod (cos a) (sin b) = 0.5 * (sin (a + b) - sin (a - b)) ∧
    ringMod 0 b = 0 ∧ ringMod a 0 = 0 := by
  have cSub : cos (a - b) = cos a * cos b + sin a * sin b := by
    rw [sub_eq, cos_add, cos_neg, sin_neg]; ring
  have sSub : sin (a - b) = sin a * cos b - cos a * sin b := by
    rw [sub_eq, sin_add, cos_neg, sin_neg]; ring
  unfold ringMod
  refine ⟨?_, ?_, by ring, by ring⟩
  · rw [cSub, cos_add]; ring
  · rw [sin_add, sSub]; ring

/-- [SYNTH-MODULES-MODDELAYS] [SYNTH-MODULES-DISTORTIONMATH] Every accepted chorus feedback (`|feedback| ≤ 0.95`)
    strictly contracts delay-line energy (`≤ 0.9025 * wet² < wet²`), scales linearly (`0.5 * wet` at `feedback = 0.5`),
    and passes zero at `feedback = 0`. -/
theorem chorusFeedbackContracts (wet feedback : R) (lo : -0.95 ≤ feedback) (hi : feedback ≤ 0.95) :
    chorusFeedback wet feedback * chorusFeedback wet feedback ≤ 0.9025 * (wet * wet) ∧
    (0 < wet * wet → chorusFeedback wet feedback * chorusFeedback wet feedback < wet * wet) ∧
    chorusFeedback wet 0.5 = 0.5 * wet ∧
    chorusFeedback wet (-0.5) = -(0.5 * wet) ∧
    chorusFeedback wet 0 = 0 := by
  have fbSq : feedback * feedback ≤ 0.9025 := by
    have k := abs_bound_sq lo hi
    rw [show (0.95 : R) * 0.95 = 0.9025 by ring] at k; exact k
  have h05 : (0.05 : R) ≠ 0 := fun e => zero_ne_one (by rw [show (1 : R) = 20 * 0.05 by ring, e]; ring)
  have h975 : (0 : R) < 1 - 0.9025 := by
    have s : (0 : R) < 0.05 * 0.05 := lt_of_le_ne (square_nonneg _) (fun e => mul_ne h05 h05 e.symm)
    rw [show (1 : R) - 0.9025 = 0.05 * 0.05 + (0.05 * 0.05 + (0.05 * 0.05 + 0.3 * 0.3)) by ring]
    exact add_pos s (add_nonneg (square_nonneg _) (add_nonneg (square_nonneg _) (square_nonneg _)))
  unfold chorusFeedback
  refine ⟨le_by (mul_nonneg _ _ (sub_nonneg fbSq) (square_nonneg wet)) (by ring), ?_, by ring, by ring, by ring⟩
  intro hw
  have h1 : 0 < (1 - 0.9025) * (wet * wet) := mul_pos h975 hw
  have h2 : 0 ≤ (0.9025 - feedback * feedback) * (wet * wet) := mul_nonneg _ _ (sub_nonneg fbSq) (square_nonneg wet)
  exact lt_by (add_pos h1 h2) (by ring)

/-- [SYNTH-MODULES-PHASERS] [SYNTH-MODULES-DISTORTIONMATH] With `|saturated| ≤ 1` and `|feedback| ≤ 0.9`, the
    allpass phaser's feedback injection stays inside `[-0.9, 0.9]` (energy `≤ 0.81 < 1`), passes `dry` at zero
    feedback, and adds `0.5 * saturated` at `feedback = 0.5`. -/
theorem phaserFeedbackStable (dry saturated feedback : R) (sLo : -1 ≤ saturated) (sHi : saturated ≤ 1)
    (fLo : -0.9 ≤ feedback) (fHi : feedback ≤ 0.9) :
    dry - 0.9 ≤ phaserInput dry saturated feedback ∧
    phaserInput dry saturated feedback ≤ dry + 0.9 ∧
    phaserInput dry saturated 0 = dry ∧
    phaserInput dry saturated 0.5 = dry + 0.5 * saturated ∧
    phaserInput 0 saturated feedback * phaserInput 0 saturated feedback ≤ 0.81 := by
  have p : -0.9 ≤ feedback * saturated ∧ feedback * saturated ≤ 0.9 := by
    have s1 : 0 ≤ saturated + 1 := le_by (sub_nonneg sLo) (by ring)
    have s2 : 0 ≤ 1 - saturated := sub_nonneg sHi
    rcases le_total 0 feedback with hf | hf
    · exact ⟨le_by (add_nonneg (mul_nonneg _ _ hf s1) (sub_nonneg fHi)) (by ring),
             le_by (add_nonneg (mul_nonneg _ _ hf s2) (sub_nonneg fHi)) (by ring)⟩
    · have nf : 0 ≤ -feedback := le_by (sub_nonneg hf) (by ring)
      have nHi : -feedback ≤ 0.9 := le_by (sub_nonneg fLo) (by ring)
      exact ⟨le_by (add_nonneg (mul_nonneg _ _ nf s2) (sub_nonneg nHi)) (by ring),
             le_by (add_nonneg (mul_nonneg _ _ nf s1) (sub_nonneg nHi)) (by ring)⟩
  unfold phaserInput
  refine ⟨le_by (sub_nonneg p.1) (by ring), le_by (sub_nonneg p.2) (by ring), by ring, by ring, ?_⟩
  rw [zero_add]
  have k := abs_bound_sq p.1 p.2
  rw [show (0.9 : R) * 0.9 = 0.81 by ring] at k; exact k

/-- [SYNTH-MODULES-ROTARYSPEAKERS] [SYNTH-MODULES-DISTORTIONMATH] Rotary cabinet overdrive bypasses verbatim at
    `drive = 0`, compensates gain by `1 + drive * 0.5` for positive drive, and stays within
    `[-1 / (1 + drive * 0.5), 1 / (1 + drive * 0.5)]` whenever `|sat| ≤ 1`. -/
theorem rotorDriveBounded (mono sat drive : R) (hd : 0 < drive) (sLo : -1 ≤ sat) (sHi : sat ≤ 1) :
    rotorDrive mono sat 0 = mono ∧
    rotorDrive mono sat drive * (1 + drive * 0.5) = sat ∧
    -(1 / (1 + drive * 0.5)) ≤ rotorDrive mono sat drive ∧
    rotorDrive mono sat drive ≤ 1 / (1 + drive * 0.5) := by
  have nD : ¬ drive ≤ 0 := fun k => not_le_of_lt _ _ hd k
  have denPos : 0 < 1 + drive * 0.5 := add_pos one_pos (mul_nonneg _ _ (le_of_lt hd) half_nonneg)
  have iPos : 0 ≤ inv (1 + drive * 0.5) := inv_nonneg denPos
  have s1 : 0 ≤ sat + 1 := le_by (sub_nonneg sLo) (by ring)
  unfold rotorDrive
  rw [if_pos (le_refl 0), if_neg nD]
  refine ⟨rfl, div_mul (ne_of_lt denPos), ?_, ?_⟩
  · rw [div_eq, div_eq]; exact le_by (mul_nonneg _ _ s1 iPos) (by ring)
  · rw [div_eq, div_eq]; exact le_by (mul_nonneg _ _ (sub_nonneg sHi) iPos) (by ring)

/-- [SYNTH-MODULES-TAPEMACHINES] [SYNTH-MODULES-BITCRUSHERS] [SYNTH-MODULES-DISTORTIONMATH] DC-compensated asymmetric
    saturation maps silence (`satBiased = satBias`) to exact `0` for every positive gain, scales linearly by `gain`, and
    stays within `[-2 / gain, 2 / gain]` whenever both saturated values lie in `[-1, 1]`. -/
theorem biasedSaturateZeroAndBounded (satBiased satBias gain : R) (hg : 0 < gain)
    (bLo : -1 ≤ satBiased) (bHi : satBiased ≤ 1) (zLo : -1 ≤ satBias) (zHi : satBias ≤ 1) :
    biasedSaturate satBias satBias gain = 0 ∧
    biasedSaturate satBiased satBias 1 = satBiased - satBias ∧
    biasedSaturate satBiased satBias gain * gain = satBiased - satBias ∧
    -(2 / gain) ≤ biasedSaturate satBiased satBias gain ∧
    biasedSaturate satBiased satBias gain ≤ 2 / gain := by
  have gNe : gain ≠ 0 := ne_of_lt hg
  have iPos : 0 ≤ inv gain := inv_nonneg hg
  have b1 : 0 ≤ satBiased + 1 := le_by (sub_nonneg bLo) (by ring)
  have z1 : 0 ≤ satBias + 1 := le_by (sub_nonneg zLo) (by ring)
  have diffLo : 0 ≤ satBiased - satBias + 2 := le_by (add_nonneg b1 (sub_nonneg zHi)) (by ring)
  have diffHi : 0 ≤ 2 - (satBiased - satBias) := le_by (add_nonneg (sub_nonneg bHi) z1) (by ring)
  unfold biasedSaturate
  refine ⟨div_of gNe (by ring), div_of (fun e => zero_ne_one e.symm) (by ring), div_mul gNe, ?_, ?_⟩
  · rw [div_eq, div_eq]; exact le_by (mul_nonneg _ _ diffLo iPos) (by ring)
  · rw [div_eq, div_eq]; exact le_by (mul_nonneg _ _ diffHi iPos) (by ring)

/-- [SYNTH-MODULES-ANALOGSUMMING] [SYNTH-MODULES-DISTORTIONMATH] When `limit = 0` and `maxStep = 0`, both console
    clamping stages are exact identity (transparent plain sum); when positive, rail clipping bounds output to
    `[-limit, limit]` and hits both rails, and slew limiting bounds step size to `[-maxStep, maxStep]` in both
    directions. -/
theorem transparentConsoleIdentity (prev x limit maxStep : R) (hl : 0 < limit) (hm : 0 < maxStep) :
    railBound x 0 = x ∧ slewStep prev x 0 = x ∧
    railBound limit limit = limit ∧ railBound (-limit) limit = -limit ∧
    -limit ≤ railBound x limit ∧ railBound x limit ≤ limit ∧
    slewStep prev (prev + maxStep) maxStep = prev + maxStep ∧
    slewStep prev (prev - maxStep) maxStep = prev - maxStep ∧
    -maxStep ≤ slewStep prev x maxStep - prev ∧ slewStep prev x maxStep - prev ≤ maxStep := by
  have nL : ¬ limit ≤ 0 := fun k => not_le_of_lt _ _ hl k
  have nM : ¬ maxStep ≤ 0 := fun k => not_le_of_lt _ _ hm k
  have negL : -limit ≤ limit := le_by (add_nonneg (le_of_lt hl) (le_of_lt hl)) (by ring)
  have negM : -maxStep ≤ maxStep := le_by (add_nonneg (le_of_lt hm) (le_of_lt hm)) (by ring)
  have rLo : -limit ≤ min limit (max (-limit) x) := le_min_of negL (le_max_l _ _)
  have rHi : min limit (max (-limit) x) ≤ limit := min_le_l _ _
  have sLo : -maxStep ≤ min maxStep (max (-maxStep) (x - prev)) := le_min_of negM (le_max_l _ _)
  have sHi : min maxStep (max (-maxStep) (x - prev)) ≤ maxStep := min_le_l _ _
  unfold railBound slewStep
  refine ⟨by rw [if_pos (le_refl (0 : R))],
    by rw [if_pos (le_refl (0 : R))],
    by rw [if_neg nL, max_eq_r negL, min_eq_l (le_refl limit)],
    by rw [if_neg nL, max_eq_l (le_refl (-limit)), min_eq_r negL],
    by rw [if_neg nL]; exact rLo,
    by rw [if_neg nL]; exact rHi,
    by rw [if_neg nM, show prev + maxStep - prev = maxStep by ring, max_eq_r negM, min_eq_l (le_refl maxStep)],
    by rw [if_neg nM, show prev - maxStep - prev = -maxStep by ring, max_eq_l (le_refl (-maxStep)), min_eq_r negM]; ring,
    by rw [if_neg nM]; exact le_by (sub_nonneg sLo) (by ring),
    by rw [if_neg nM]; exact le_by (sub_nonneg sHi) (by ring)⟩

end Exact.synth.DistortionMath
