import Order
import Formula_glides
/- One-pole movement, src/synth/src/glides.lean. Source: Giannoulis, Massberg and Reiss, 2012, whose level detectors
   are this recursion, with one coefficient for attack and one for release. -/
open Field Exact
namespace Exact.synth.Glides
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-GLIDES] [SYNTH-MODULES-POLYVOICES] [SYNTH-MODULES-COMBFILTERS] Each step keeps exactly the share `keep` of the distance to the target. It never overshoots: whatever range holds
    both the old value and the target holds the new value too. -/
theorem towardStays (held target keep low high : R) (h0 : 0 ≤ keep) (h1 : keep ≤ 1)
    (a : low ≤ held) (b : held ≤ high) (c : low ≤ target) (d : target ≤ high) :
    toward held target keep - target = keep * (held - target) ∧
    low ≤ toward held target keep ∧ toward held target keep ≤ high := by
  unfold toward
  exact ⟨by ring,
    le_by (add_nonneg (mul_nonneg _ _ h0 (sub_nonneg a)) (mul_nonneg _ _ (sub_nonneg h1) (sub_nonneg c))) (by ring),
    le_by (add_nonneg (mul_nonneg _ _ h0 (sub_nonneg b)) (mul_nonneg _ _ (sub_nonneg h1) (sub_nonneg d))) (by ring)⟩

/-- At a tie the attack and the release branch agree, so which of them a tie takes changes nothing. -/
private theorem followedTie (x attack release : R) : toward x x attack = toward x x release := by unfold toward; ring

/-- [SYNTH-MODULES-GLIDES] A follower rises by the attack and falls by the release, and never leaves the range of its level and its input. -/
theorem followedStays (held target attack release low high : R) (a0 : 0 ≤ attack) (a1 : attack ≤ 1) (r0 : 0 ≤ release)
    (r1 : release ≤ 1) (a : low ≤ held) (b : held ≤ high) (c : low ≤ target) (d : target ≤ high) :
    (held < target → followed held target attack release - target = attack * (held - target)) ∧
    (target ≤ held → followed held target attack release - target = release * (held - target)) ∧
    low ≤ followed held target attack release ∧ followed held target attack release ≤ high := by
  unfold followed
  by_cases up : held < target
  · rw [if_pos up]
    obtain ⟨shrinks, stays⟩ := towardStays held target attack low high a0 a1 a b c d
    exact ⟨fun _ => shrinks, fun k => absurd k (not_le_of_lt _ _ up), stays⟩
  · rw [if_neg up]
    obtain ⟨shrinks, stays⟩ := towardStays held target release low high r0 r1 a b c d
    exact ⟨fun k => absurd k up, fun _ => shrinks, stays⟩
/-- [SYNTH-MODULES-ROTARYSPEAKERS] Strict contraction toward the target: whenever `0 ≤ keep < 1`, the target is a fixed
    point (`toward target target keep = target`), `keep = 1` holds the current value, and every non-target speed moves
    strictly closer to the target in squared distance (`(toward held target keep - target)² < (held - target)²`), so
    rotor speed settles on its target. -/
theorem towardSettles (held target keep : R) (h0 : 0 ≤ keep) (h1 : keep < 1) :
    toward target target keep = target ∧
    toward held target 1 = held ∧
    (held ≠ target →
      (toward held target keep - target) * (toward held target keep - target) < (held - target) * (held - target)) := by
  unfold toward
  refine ⟨by ring, by ring, fun hne => ?_⟩
  have dNe : held - target ≠ 0 := fun e => hne (by rw [show held = held - target + target by ring, e, zero_add])
  have dSq : 0 < (held - target) * (held - target) :=
    lt_of_le_ne (square_nonneg _) (fun e => mul_ne dNe dNe e.symm)
  have kGap : 0 < 1 - keep * keep := by
    have p1 : 0 < 1 - keep := sub_pos h1
    have p2 : 0 < 1 + keep := add_pos one_pos h0
    exact lt_by (mul_pos p1 p2) (by ring)
  exact lt_by (mul_pos kGap dSq) (by ring)
end Exact.synth.Glides
