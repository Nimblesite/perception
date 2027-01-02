import Order
import Formula_interpolation
/- Linear interpolation of src/synth/src/interpolation.lean.
   Source: Smith, Physical Audio Signal Processing, Linear Interpolation, equation (5.1)
   (https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html). -/
open Field Exact
namespace Exact.synth.Interpolation
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-INTERPOLATION] [SYNTH-MODULES-DELAYLINES] [SYNTH-MODULES-COMBFILTERS] [SYNTH-MODULES-SHIMMERREVERBS] [SYNTH-MODULES-GRAPHSWEEPS] Smith eq. (5.1): `linear a b f = (1 - f) * a + f * b` hits both endpoints `a` and `b`
    exactly at `f = 0` and `f = 1`, agrees with `a + (b - a) * f` everywhere, leaves constant inputs unchanged, and stays
    within `[a, b]` for `0 ≤ f ≤ 1` and `a ≤ b`. -/
theorem linearExact (a b f : R) (hf0 : 0 ≤ f) (hf1 : f ≤ 1) (hab : a ≤ b) :
    linear a b 0 = a ∧
    linear a b 1 = b ∧
    linear a b f = a + (b - a) * f ∧
    linear a a f = a ∧
    a ≤ linear a b f ∧
    linear a b f ≤ b := by
  unfold linear
  have hlo : a ≤ (1 - f) * a + f * b :=
    le_by (mul_nonneg _ _ hf0 (sub_nonneg hab)) (by ring)
  have hhi : (1 - f) * a + f * b ≤ b :=
    le_by (mul_nonneg _ _ (sub_nonneg hf1) (sub_nonneg hab)) (by ring)
  exact ⟨by ring, by ring, by ring, by ring, hlo, hhi⟩

end Exact.synth.Interpolation
