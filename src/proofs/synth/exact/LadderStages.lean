import Order
import Formula_ladder_stages
/- The ladder stages of src/synth/src/ladder_stages.lean. Source: Zavalishin, The Art of VA Filter Design, revision
   2.1.2, 2020: trapezoidal integration of a one-pole stage, and a feedback loop solved with no added delay. -/
open Field Exact
namespace Exact.synth.LadderStages
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-LADDERSTAGES] [SYNTH-MODULES-LADDERFILTERS] A stage is `dy/dt = x - y` under the trapezoidal rule: for the integrator gain `g`, the output is what is held plus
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

/-- [SYNTH-MODULES-LADDERSTAGES] [SYNTH-MODULES-LADDERFILTERS] The feedback loop is solved, not delayed: the first stage gets the input less `k` times what the fourth stage gives
    out in that same sample, for every state, share and resonance. -/
theorem loopSolved (d k a b c e part : R) (h : 1 + k * (part * part * (part * part)) ≠ 0) :
    entering d (echo a b c e part) k part =
      d - k * passed (passed (passed (passed (entering d (echo a b c e part) k part) a part) b part) c part) e part := by
  have whole : entering d (echo a b c e part) k part * (1 + k * (part * part * (part * part))) = d - k * echo a b c e part := by
    unfold entering; exact div_mul h
  generalize entering d (echo a b c e part) k part = u at whole
  have lone : u = d - k * echo a b c e part - k * (u * (part * part * (part * part))) := by rw [← whole]; ring
  exact lone.trans (by unfold passed echo; ring)
/-- [SYNTH-MODULES-LADDERSTAGES] [SYNTH-MODULES-LADDERFILTERS] §5.5: `p` being the response `1 / (1 + s)` of one stage,
    `1 - p` is `s / (1 + s)`. The mixes of a chain of four are then the high-pass `s⁴ / (1 + s)⁴` of equation (5.15) and four
    times the band-pass `s² / (1 + s)⁴` of (5.16), times what enters. The feedback only changes what enters. -/
theorem mixes (u p : R) :
    highMix u (p * u) (p * (p * u)) (p * (p * (p * u))) (p * (p * (p * (p * u)))) = (1 - p) * (1 - p) * ((1 - p) * (1 - p)) * u ∧
    bandMix (p * (p * u)) (p * (p * (p * u))) (p * (p * (p * (p * u)))) = 4 * ((1 - p) * (1 - p) * (p * p) * u) := by
  unfold highMix bandMix
  exact ⟨by ring, by ring⟩

/-- [SYNTH-MODULES-LADDERSTAGES] [SYNTH-MODULES-LADDERFILTERS] The saturated loop is bounded: both of its inputs come out
    of a `tanh`, so they stay within -1 and 1, and then what enters the stages stays within `1 + k`, whatever the stages
    hold, and a loop with its stages shut gets there. Saturating the held part alone is our own shortcut; equation (6.12) has no closed form. -/
theorem loopBounded (driven feedback k part : R) (k0 : 0 ≤ k) (d0 : -1 ≤ driven) (d1 : driven ≤ 1) (f0 : -1 ≤ feedback) (f1 : feedback ≤ 1) :
    entering driven feedback k part ≤ 1 + k ∧ -(1 + k) ≤ entering driven feedback k part ∧
    entering 1 (-1) k 0 = 1 + k ∧ entering (-1) 1 k 0 = -(1 + k) := by
  have shut (x : R) : x / (1 + k * (0 * 0 * (0 * 0))) = x := div_of (by
    rw [show 1 + k * (0 * 0 * (0 * 0)) = (1 : R) by ring]; exact ne_of_lt one_pos) (by ring)
  unfold entering
  rw [shut, shut]
  have g0 : 0 ≤ k * (part * part * (part * part)) := mul_nonneg _ _ k0 (square_nonneg (part * part))
  generalize k * (part * part * (part * part)) = g at g0
  have n0 : 0 < 1 + g := add_pos one_pos g0
  have i0 : 0 ≤ inv (1 + g) := inv_nonneg n0
  have i1 : inv (1 + g) ≤ 1 := le_by (mul_nonneg _ _ g0 i0) (by
    rw [show g * inv (1 + g) = (1 + g) * inv (1 + g) - inv (1 + g) by ring, mul_inv _ (ne_of_lt n0)])
  have top : 0 ≤ 1 + k - (driven - k * feedback) :=
    le_trans _ _ _ (add_nonneg (sub_nonneg d1) (mul_nonneg _ _ k0 (sub_nonneg f0))) (le_by (le_refl 0) (by ring))
  have bottom : 0 ≤ 1 + k + (driven - k * feedback) :=
    le_trans _ _ _ (add_nonneg (sub_nonneg d0) (mul_nonneg _ _ k0 (sub_nonneg f1))) (le_by (le_refl 0) (by ring))
  have whole : 0 ≤ (1 + k) * (1 - inv (1 + g)) := mul_nonneg _ _ (add_nonneg zero_le_one k0) (sub_nonneg i1)
  rw [div_eq]
  generalize inv (1 + g) = i at i0 whole ⊢
  exact ⟨le_by (add_nonneg whole (mul_nonneg _ _ top i0)) (by ring), le_by (add_nonneg whole (mul_nonneg _ _ bottom i0)) (by ring), by ring, by ring⟩
end Exact.synth.LadderStages
