import Order
import Formula_crossfeeds
/- Two delay lines that feed each other, src/synth/src/crossfeeds.lean. Source: Smith, Householder Feedback Matrix: a
   feedback matrix that adds no energy keeps the network stable. -/
open Field Exact
namespace Exact.synth.Crossfeeds
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-CROSSFEEDS] The energy fed back is `feedback²` times the energy that came out, less what the blend cancels. So for every blend
    from 0 to 1 the pair of lines never gains energy. -/
theorem energyFed (l r f c : R) (h0 : 0 ≤ c) (h1 : c ≤ 1) :
    fed l r f c * fed l r f c + fed r l f c * fed r l f c
      = f * f * (l * l + r * r) - 2 * (f * f) * (c * (1 - c)) * ((l - r) * (l - r)) ∧
    fed l r f c * fed l r f c + fed r l f c * fed r l f c ≤ f * f * (l * l + r * r) := by
  unfold fed
  exact ⟨by ring, le_by (mul_nonneg _ _ (mul_nonneg _ _ (mul_nonneg _ _ (le_of_lt two_pos) (square_nonneg f))
    (mul_nonneg _ _ h0 (sub_nonneg h1))) (square_nonneg (l - r))) (by ring)⟩
end Exact.synth.Crossfeeds
