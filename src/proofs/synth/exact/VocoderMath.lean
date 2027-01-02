import Order
import Formula_vocoder_math
/- Channel vocoder formulas from src/synth/src/vocoder_math.lean.
   Source: Dudley, The Carrier Nature of Speech, BSTJ 19(4), 495-515, 1940 (band multiplication and summation,
   appendix, eq. (4)). Geometric band spacing, octave formant shift and pi/2 sine calibration are our own design. -/
open Field Elementary Exact
namespace Exact.synth.VocoderMath
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-FORMANTFILTERS] [SYNTH-MODULES-VOCODERS] [SYNTH-MODULES-VOCODERMATH] Geometric band spacing hits `lowHz` at band 0 and `highHz`
    at the top band, advances by one constant ratio every step, and stays within `[lowHz, highHz]` for every band
    index `0 ≤ k ≤ denom` when `0 < lowHz ≤ highHz`. -/
theorem bandSpacing (lowHz highHz k denom : R) (hl : 0 < lowHz) (hle : lowHz ≤ highHz) (hd : 0 < denom)
    (hk0 : 0 ≤ k) (hkd : k ≤ denom) :
    bandFrequency lowHz highHz 0 denom = lowHz ∧
    bandFrequency lowHz highHz denom denom = highHz ∧
    bandFrequency lowHz highHz (k + 1) denom * lowHz =
      bandFrequency lowHz highHz k denom * bandFrequency lowHz highHz 1 denom ∧
    lowHz ≤ bandFrequency lowHz highHz k denom ∧
    bandFrequency lowHz highHz k denom ≤ highHz := by
  have dnz : denom ≠ 0 := ne_of_lt hd
  have lnz : lowHz ≠ 0 := ne_of_lt hl
  have hpos : 0 < highHz := lt_le hl hle
  have rpos : 0 < highHz / lowHz := by rw [div_eq]; exact mul_pos hpos (inv_pos hl)
  have hlog : exp (log (highHz / lowHz)) = highHz / lowHz := exp_log _ rpos
  have rge1 : 1 ≤ highHz / lowHz := by
    rw [div_eq]
    refine le_by (mul_nonneg _ _ (sub_nonneg hle) (le_of_lt (inv_pos hl))) ?_
    rw [show (highHz - lowHz) * inv lowHz = highHz * inv lowHz - lowHz * inv lowHz by ring, mul_inv lowHz lnz]
  have log0 : 0 ≤ log (highHz / lowHz) := by
    by_cases h : 0 ≤ log (highHz / lowHz)
    · exact h
    · have lt0 : log (highHz / lowHz) < 0 := lt_of_not_le _ _ h
      have e1 : exp (log (highHz / lowHz)) ≤ exp 0 := exp_mono _ _ (le_of_lt lt0)
      rw [hlog, exp_zero] at e1
      have eq1 : highHz / lowHz = 1 := le_antisymm _ _ e1 rge1
      have : log (highHz / lowHz) = 0 := by rw [eq1, ← exp_zero, log_exp]
      rw [this]; exact le_refl 0
  have kfrac0 : 0 ≤ k / denom := by rw [div_eq]; exact mul_nonneg _ _ hk0 (le_of_lt (inv_pos hd))
  have kfrac1 : k / denom ≤ 1 := by
    rw [div_eq]
    refine le_by (mul_nonneg _ _ (sub_nonneg hkd) (le_of_lt (inv_pos hd))) ?_
    rw [show (denom - k) * inv denom = denom * inv denom - k * inv denom by ring, mul_inv denom dnz]
  have dself : denom / denom = 1 := div_of dnz (by ring)
  have zdiv : (0 : R) / denom = 0 := div_of dnz (by ring)
  have kd : (k + 1) / denom = k / denom + 1 / denom := by rw [div_eq, div_eq, div_eq]; ring
  have ksplit : (k + 1) / denom * log (highHz / lowHz) =
      k / denom * log (highHz / lowHz) + 1 / denom * log (highHz / lowHz) := by
    rw [kd]; ring
  unfold bandFrequency
  simp only [pow_eq _ _ rpos]
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · rw [zdiv, show (0 : R) * log (highHz / lowHz) = 0 by ring, exp_zero]; ring
  · rw [dself, one_mul, hlog, show lowHz * (highHz / lowHz) = highHz / lowHz * lowHz by ring, div_mul lnz]
  · rw [ksplit, exp_add]; ring
  · have ege : 1 ≤ exp (k / denom * log (highHz / lowHz)) := by
      rw [← exp_zero]; exact exp_mono _ _ (mul_nonneg _ _ kfrac0 log0)
    refine le_by (mul_nonneg _ _ (le_of_lt hl) (sub_nonneg ege)) (by ring)
  · have ele : exp (k / denom * log (highHz / lowHz)) ≤ highHz / lowHz := by
      have step : exp (k / denom * log (highHz / lowHz)) ≤ exp (log (highHz / lowHz)) := by
        refine exp_mono _ _ ?_
        generalize k / denom = f at kfrac1 ⊢
        generalize log (highHz / lowHz) = L at log0 ⊢
        exact le_by (mul_nonneg _ _ (sub_nonneg kfrac1) log0) (by ring)
      exact calc exp (k / denom * log (highHz / lowHz)) ≤ exp (log (highHz / lowHz)) := step
        _ = highHz / lowHz := hlog
    have bound : lowHz * exp (k / denom * log (highHz / lowHz)) ≤ lowHz * (highHz / lowHz) :=
      le_by (mul_nonneg _ _ (le_of_lt hl) (sub_nonneg ele)) (by ring)
    rw [show lowHz * (highHz / lowHz) = highHz / lowHz * lowHz by ring, div_mul lnz] at bound
    exact bound

/-- [SYNTH-MODULES-FORMANTFILTERS] [SYNTH-MODULES-VOCODERS] [SYNTH-MODULES-VOCODERMATH] Formant shifting is unity at 0 octaves, doubles pitch at +1
    octave, halves pitch at -1 octave, and composes additively across consecutive shifts. -/
theorem formantOctaveShift (hz a b : R) :
    formantFrequency hz 0 = hz ∧
    formantFrequency hz 1 = 2 * hz ∧
    formantFrequency hz (-1) = hz / 2 ∧
    formantFrequency (formantFrequency hz a) b = formantFrequency hz (a + b) := by
  have tnz : (2 : R) ≠ 0 := ne_of_lt two_pos
  have e2 : exp (log (2 : R)) = 2 := exp_log 2 two_pos
  have em2 : exp (-log (2 : R)) = inv (2 : R) := by
    have p : (2 : R) * exp (-log (2 : R)) = 1 := by
      calc (2 : R) * exp (-log (2 : R)) = exp (log (2 : R)) * exp (-log (2 : R)) := by rw [e2]
        _ = exp (log (2 : R) + -log (2 : R)) := (exp_add _ _).symm
        _ = 1 := by rw [show log (2 : R) + -log (2 : R) = 0 by ring, exp_zero]
    rw [← one_mul (exp (-log (2 : R))), ← mul_inv (2 : R) tnz,
      show (2 : R) * inv (2 : R) * exp (-log (2 : R)) = inv (2 : R) * ((2 : R) * exp (-log (2 : R))) by ring, p]; ring
  unfold formantFrequency
  simp only [pow_eq _ _ two_pos]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [show (0 : R) * log 2 = 0 by ring, exp_zero]; ring
  · rw [one_mul, e2]; ring
  · rw [show (-1 : R) * log 2 = -log 2 by ring, em2, div_eq]
  · rw [show hz * exp (a * log 2) * exp (b * log 2) = hz * (exp (a * log 2) * exp (b * log 2)) by ring,
      ← exp_add, show a * log 2 + b * log 2 = (a + b) * log 2 by ring]

/-- [SYNTH-MODULES-VOCODERS] [SYNTH-MODULES-VOCODERMATH] Dudley (1940) band multiplication and summation with sibilance
    pass-through: a zero envelope silences the band, band scaling is bilinear in carrier and envelope, zero sibilance
    mix returns the bare band sum, and silent bands plus silent sibilance produce zero. -/
theorem bandSum (c1 c2 e1 e2 bandSum1 bandSum2 sibMix sib1 sib2 : R) :
    bandContribution c1 0 = 0 ∧
    bandContribution c1 1 = c1 ∧
    bandContribution (c1 + c2) e1 = bandContribution c1 e1 + bandContribution c2 e1 ∧
    bandContribution c1 (e1 + e2) = bandContribution c1 e1 + bandContribution c1 e2 ∧
    wetSample 0 0 sib1 = 0 ∧
    wetSample bandSum1 0 sib1 = bandSum1 ∧
    wetSample 0 1 sib1 = sib1 ∧
    wetSample (bandSum1 + bandSum2) sibMix sib1 = wetSample bandSum1 sibMix sib1 + bandSum2 ∧
    wetSample bandSum1 sibMix (sib1 + sib2) - wetSample bandSum1 sibMix sib1 = sibMix * sib2 := by
  unfold bandContribution wetSample
  exact ⟨by ring, by ring, by ring, by ring, by ring, by ring, by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-VOCODERS] [SYNTH-MODULES-VOCODERMATH] Full-wave rectification is non-negative, even, homogeneous of
    degree 1, and calibrated by `pi / 2` at unity so a unit sine wave averages to 1. -/
theorem rectifiedCalibration (x : R) :
    0 ≤ rectified x ∧
    rectified (-x) = rectified x ∧
    rectified (1 : R) = 1.5707963267948966 ∧
    rectified (2 * x) = 2 * rectified x := by
  have cpos : (0 : R) ≤ 1.5707963267948966 := sci_nonneg 15707963267948966 16
  unfold rectified
  refine ⟨mul_nonneg _ _ (abs_nonneg x) cpos, ?_, ?_, ?_⟩
  · rw [abs_neg]
  · have h1 : Exact.abs (1 : R) = 1 := abs_nonneg_eq (1 : R) zero_le_one
    exact (congrArg (· * (1.5707963267948966 : R)) h1).trans (one_mul _)
  · rw [abs_mul_nonneg (le_of_lt two_pos) x]; ring
end Exact.synth.VocoderMath
