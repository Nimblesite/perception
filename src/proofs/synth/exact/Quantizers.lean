import Order
import Formula_quantizers
/- Uniform quantization, src/synth/src/quantizers.lean. Source: Widrow, Kollár and Liu, 1996: the error of a uniform
   quantizer never exceeds half a step. -/
open Field Elementary Exact
namespace Exact.synth.Quantizers
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-QUANTIZERS] In steps, the output is a whole number: the floor itself. -/
theorem onGrid (x n d : R) (h : 0 < n) : nearest x n d * n = floor (x * n + d + 0.5) := by
  unfold nearest; exact div_mul (ne_of_lt h)

/-- [SYNTH-MODULES-QUANTIZERS] The output is within half a step of the dithered input, for every input, depth and dither. -/
theorem halfStep (x n d : R) (h : 0 < n) :
    nearest x n d * n - (x * n + d) ≤ 0.5 ∧ -0.5 < nearest x n d * n - (x * n + d) := by
  rw [onGrid x n d h]
  exact ⟨le_by (sub_nonneg (floor_le (x * n + d + 0.5))) (by ring),
    lt_by (sub_pos (lt_floor_add_one (x * n + d + 0.5))) (by ring)⟩
end Exact.synth.Quantizers
