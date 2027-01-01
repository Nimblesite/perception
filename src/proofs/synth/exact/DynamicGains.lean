import Order
import Formula_dynamic_gains
/- How far a dynamic EQ band moves: src/synth/src/dynamic_gains.lean, our own design. -/
open Field Exact
namespace Exact.synth.DynamicGains
variable {R : Type} [Field R]

private theorem maxOf (a b : R) : a ≤ max a b ∧ b ≤ max a b ∧ (max a b = a ∨ max a b = b) := by
  show a ≤ (if a ≤ b then b else a) ∧ b ≤ (if a ≤ b then b else a) ∧ ((if a ≤ b then b else a) = a ∨ (if a ≤ b then b else a) = b)
  by_cases h : a ≤ b
  · rw [if_pos h]; exact ⟨h, le_refl b, Or.inr rfl⟩
  · rw [if_neg h]; exact ⟨le_refl a, le_of_lt (lt_of_not_le _ _ h), Or.inl rfl⟩
private theorem minOf (a b : R) : min a b ≤ a ∧ min a b ≤ b ∧ (min a b = a ∨ min a b = b) := by
  show (if a ≤ b then a else b) ≤ a ∧ (if a ≤ b then a else b) ≤ b ∧ ((if a ≤ b then a else b) = a ∨ (if a ≤ b then a else b) = b)
  by_cases h : a ≤ b
  · rw [if_pos h]; exact ⟨le_refl a, h, Or.inl rfl⟩
  · rw [if_neg h]; exact ⟨le_of_lt (lt_of_not_le _ _ h), le_refl b, Or.inr rfl⟩

private theorem shiftTie (reduction : R) : max 0 (min reduction 0) = min 0 (max (-reduction) 0) := by
  have a := maxOf 0 (min reduction 0)
  have b := minOf 0 (max (-reduction) 0)
  rw [a.2.2.elim id (fun x => by rw [x]; exact le_antisymm _ _ (minOf reduction 0).2.1 (by rw [← x]; exact a.1)),
    b.2.2.elim id (fun x => by rw [x]; exact le_antisymm _ _ (by rw [← x]; exact b.1) (maxOf (-reduction) 0).2.1)]

/-- [SYNTH-MODULES-DYNAMICGAINS] [SYNTH-MODULES-DYNAMICEQS] A band that cuts never boosts and never cuts past its range. It
    moves by exactly what the detector asks until it gets there, so below the threshold, where that is 0, it does not move. -/
theorem cuts (reduction range : R) (r : range < 0) (d : reduction ≤ 0) :
    range ≤ shift reduction range ∧ shift reduction range ≤ 0 ∧ (range ≤ reduction → shift reduction range = reduction) := by
  have inner : min reduction 0 = reduction := by
    show (if reduction ≤ 0 then reduction else 0) = reduction
    rw [if_pos d]
  have e : shift reduction range = max range reduction := by unfold shift; rw [if_pos r, inner]
  rw [e]
  have m := maxOf range reduction
  refine ⟨m.1, ?_, fun h => ?_⟩
  · exact m.2.2.elim (fun x => by rw [x]; exact le_of_lt r) (fun x => by rw [x]; exact d)
  · show (if range ≤ reduction then reduction else range) = reduction
    rw [if_pos h]

/-- [SYNTH-MODULES-DYNAMICGAINS] [SYNTH-MODULES-DYNAMICEQS] A band that boosts does the same the other way up. -/
theorem boosts (reduction range : R) (r : 0 ≤ range) (d : reduction ≤ 0) :
    shift reduction range ≤ range ∧ 0 ≤ shift reduction range ∧ (-reduction ≤ range → shift reduction range = -reduction) := by
  have up : 0 ≤ -reduction := le_by (sub_nonneg d) (by ring)
  have inner : max (-reduction) 0 = -reduction := by
    have m := maxOf (-reduction) 0
    exact m.2.2.elim id (fun x => by rw [x]; exact le_antisymm _ _ up (by rw [← x]; exact m.1))
  have e : shift reduction range = min range (-reduction) := by
    unfold shift; rw [if_neg (fun h => not_le_of_lt _ _ h r), inner]
  rw [e]
  have m := minOf range (-reduction)
  refine ⟨m.1, ?_, fun h => ?_⟩
  · exact m.2.2.elim (fun x => by rw [x]; exact r) (fun x => by rw [x]; exact up)
  · exact m.2.2.elim (fun x => by rw [x]; exact le_antisymm _ _ (by rw [← x]; exact m.2.1) h) id
end Exact.synth.DynamicGains
