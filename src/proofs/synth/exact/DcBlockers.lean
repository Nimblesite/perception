import Order
import Formula_dc_blockers
/- The DC blocker of src/synth/src/dc_blockers.lean. Source: Smith, DC Blocker: a zero at 0 Hz and a pole just below it. -/
open Field Exact
namespace Exact.synth.DcBlockers
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-DCBLOCKERS] While the input holds still, the output only decays by the coefficient, so an offset dies away. At half the rate,
    where the input alternates in sign, the output that repeats itself is the input times `2 / (1 + coefficient)`. -/
theorem offsetDies (x y c : R) (h : 1 + c ≠ 0) :
    blocked x x y c = c * y ∧ blocked x (-x) (-(2 * x / (1 + c))) c = 2 * x / (1 + c) := by
  unfold blocked
  refine ⟨by ring, ?_⟩
  have steady : 2 * x / (1 + c) * (1 + c) = 2 * x := div_mul h
  generalize 2 * x / (1 + c) = out at steady
  have split : x - -x + c * -out = 2 * x - out * (1 + c) + out := by ring
  rw [split, steady]; ring
end Exact.synth.DcBlockers
