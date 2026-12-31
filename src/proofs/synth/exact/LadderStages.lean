import Order
import Formula_ladder_stages
/- The ladder stages of src/synth/src/ladder_stages.lean. Source: Zavalishin, The Art of VA Filter Design, revision
   2.1.2, 2020: trapezoidal integration of a one-pole stage, and a feedback loop solved with no added delay. -/
open Field Exact
namespace Exact.synth.LadderStages
variable {R : Type} [Field R]

/-- A stage is `dy/dt = x - y` under the trapezoidal rule: for the integrator gain `g`, the output is what is held plus
    `g` times what drives the stage, and the integrator moves on by twice that. -/
theorem trapezoidal (g x s : R) (h : 0 ≤ g) :
    passed x s (share g) = s + g * (x - passed x s (share g)) ∧
    stored (passed x s (share g)) s = s + 2 * (g * (x - passed x s (share g))) := by
  have p : 0 < 1 + g := add_pos one_pos h
  have back : share g * (1 + g) = g := by unfold share; exact div_mul (ne_of_lt p)
  generalize share g = part at back
  have key : g * (1 - part) = part := by
    rw [show g * (1 - part) = g - part * (1 + g) + part by ring, back]; ring
  have solved : passed x s part = s + g * (x - passed x s part) := by
    unfold passed
    rw [show s + g * (x - ((x - s) * part + s)) = s + g * (1 - part) * (x - s) by ring, key]; ring
  have driven : g * (x - passed x s part) = passed x s part - s := by
    rw [show g * (x - passed x s part) = s + g * (x - passed x s part) - s by ring, ← solved]
  have next : stored (passed x s part) s = s + 2 * (passed x s part - s) := by unfold stored; ring
  exact ⟨solved, by rw [driven]; exact next⟩

/-- The feedback loop is solved, not delayed: the first stage gets the input less `k` times what the fourth stage gives
    out in that same sample, for every state, share and resonance. -/
theorem loopSolved (d k a b c e part : R) (h : 1 + k * (part * part * (part * part)) ≠ 0) :
    entering d (echo a b c e part) k part =
      d - k * passed (passed (passed (passed (entering d (echo a b c e part) k part) a part) b part) c part) e part := by
  have whole : entering d (echo a b c e part) k part * (1 + k * (part * part * (part * part))) = d - k * echo a b c e part := by
    unfold entering; exact div_mul h
  generalize entering d (echo a b c e part) k part = u at whole
  have lone : u = d - k * echo a b c e part - k * (u * (part * part * (part * part))) := by rw [← whole]; ring
  exact lone.trans (by unfold passed echo; ring)
end Exact.synth.LadderStages
