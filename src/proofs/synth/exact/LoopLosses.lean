import Order
import Formula_loop_losses
/- The one-zero loss filter of src/synth/src/loop_losses.lean. Source: Smith, One-Zero Loss Filter. -/
open Field Exact
namespace Exact.synth.LoopLosses
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-LOOPLOSSES] [SYNTH-MODULES-LOSSFILTERS] [SYNTH-MODULES-WAVEGUIDES] The gain is `gain` at 0 Hz and
    `gain · brightness` at half the rate, where the input alternates in sign. Between those, samples no larger than
    `peak` come out no larger than `gain · peak`, so the loop cannot grow. -/
theorem neverGrows (x p g b peak : R) (g0 : 0 ≤ g) (b0 : 0 ≤ b) (b1 : b ≤ 1)
    (lx : -peak ≤ x) (hx : x ≤ peak) (lp : -peak ≤ p) (hp : p ≤ peak) :
    lost x x g (smoothing b) = g * x ∧ lost x (-x) g (smoothing b) = g * b * x ∧
    -(g * peak) ≤ lost x p g (smoothing b) ∧ lost x p g (smoothing b) ≤ g * peak := by
  unfold lost smoothing
  have near : 0 ≤ 1 - 0.5 * (1 - b) := by
    rw [show 1 - 0.5 * (1 - b) = 0.5 + 0.5 * b by ring]
    exact add_nonneg half_nonneg (mul_nonneg _ _ half_nonneg b0)
  have far : 0 ≤ 0.5 * (1 - b) := mul_nonneg _ _ half_nonneg (sub_nonneg b1)
  refine ⟨by ring, by ring, ?_, ?_⟩
  · exact le_by (mul_nonneg _ _ g0 (add_nonneg (mul_nonneg _ _ near (sub_nonneg lx)) (mul_nonneg _ _ far (sub_nonneg lp)))) (by ring)
  · exact le_by (mul_nonneg _ _ g0 (add_nonneg (mul_nonneg _ _ near (sub_nonneg hx)) (mul_nonneg _ _ far (sub_nonneg hp)))) (by ring)
end Exact.synth.LoopLosses
