import Order
import Formula_interpolation
/- Linear interpolation of src/synth/src/interpolation.lean.
   Source: Smith, Physical Audio Signal Processing, Linear Interpolation, equation (5.1)
   (https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html). -/
open Field Exact
namespace Exact.synth.Interpolation
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-INTERPOLATION] [SYNTH-MODULES-DELAYLINES] [SYNTH-MODULES-COMBFILTERS] [SYNTH-MODULES-SHIMMERREVERBS] [SYNTH-MODULES-GRAPHSWEEPS]
    For every fraction, `linear a b f` is Smith eq. (5.1), `(1 - f) * a + f * b`. So it gives `a` at 0 and `b` at 1, leaves a constant
    alone, and stays within `[a, b]` for `0 ≤ f ≤ 1` and `a ≤ b`. -/
theorem linearExact (a b f : R) :
    linear a b f = (1 - f) * a + f * b ∧
    linear a b 0 = a ∧
    linear a b 1 = b ∧
    linear a a f = a ∧
    (0 ≤ f → f ≤ 1 → a ≤ b → a ≤ linear a b f ∧ linear a b f ≤ b) := by
  have line (a b f : R) : linear a b f = (1 - f) * a + f * b := by
    unfold linear
    cases zero : f == 0 with
    | true => rw [(beq_iff _ _).1 zero]; exact (show a = (1 - 0) * a + 0 * b by ring)
    | false => cases one : f == 1 with
      | true => rw [(beq_iff _ _).1 one]; exact (show b = (1 - 1) * a + 1 * b by ring)
      | false => exact (show a + (b - a) * f = (1 - f) * a + f * b by ring)
  refine ⟨line a b f, (line a b 0).trans (by ring), (line a b 1).trans (by ring), (line a a f).trans (by ring), fun low high order => ?_⟩
  rw [line]
  exact ⟨le_by (mul_nonneg _ _ low (sub_nonneg order)) (by ring), le_by (mul_nonneg _ _ (sub_nonneg high) (sub_nonneg order)) (by ring)⟩

end Exact.synth.Interpolation
