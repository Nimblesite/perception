import Outcomes
/- Theorems about Seek in src/synth/src/graph.ospml: the search finds the first match and the count misses none. -/
open Osprey
namespace synth
variable {α : Type}
instance : Inhabited Fault := ⟨.MissingResource ""⟩

--! Outcomes::missing (why : String) : Result α Fault
--! Seek::from (items : List α) (matches_ : α → Bool) (index : Int) : Result α Fault within items.length + 1
--! Seek::first (items : List α) (matches_ : α → Bool) : Result α Fault
--! Seek::counted (items : List α) (matches_ : α → Bool) (index : Int) (total : Int) : Int within items.length + 1
--! Seek::count (items : List α) (matches_ : α → Bool) : Int

/-- The first match by its definition: the head if it matches, else the first match of the tail. -/
def firstMatch (wanted : α → Bool) : List α → Option α
  | [] => none
  | item :: rest => if wanted item then some item else firstMatch wanted rest

/-- How many match, by its definition. -/
def matching (wanted : α → Bool) : List α → Nat
  | [] => 0
  | item :: rest => if wanted item then matching wanted rest + 1 else matching wanted rest

private theorem shorter {before rest : List α} {item : α} (room : Indexable (before ++ item :: rest)) :
    before.length + 1 ≤ 9223372036854775807 := by
  have whole : before.length + (rest.length + 1) ≤ 9223372036854775807 := by rw [← List.length_cons, ← length_append]; exact room
  exact Nat.le_trans (Nat.add_le_add_left (Nat.succ_le_succ (Nat.zero_le _)) _) whole

private theorem moved (before rest : List α) (item : α) : before ++ item :: rest = (before ++ [item]) ++ rest := by
  rw [append_assoc]; rfl

private theorem searched (wanted : α → Bool) (rest before : List α) (steps : Nat) (enough : rest.length + 1 ≤ steps)
    (room : Indexable (before ++ rest)) :
    Seek.from_Loop steps (before ++ rest) wanted before.length =
      match firstMatch wanted rest with | some item => .Success item | none => Outcomes.missing "No item matches." := by
  induction rest generalizing before steps with
  | nil =>
    cases steps with
    | zero => exact absurd enough (Nat.not_succ_le_zero _)
    | succ steps => rw [append_nil]; unfold Seek.from_Loop; rw [listGet_end]; rfl
  | cons item rest again =>
    cases steps with
    | zero => exact absurd enough (Nat.not_succ_le_zero _)
    | succ steps =>
      unfold Seek.from_Loop firstMatch
      rw [listGet_past]; dsimp only
      cases wanted item with
      | true => rfl
      | false =>
        have next := again (before ++ [item]) steps (Nat.le_of_succ_le_succ enough) (by rw [← moved]; exact room)
        rw [← moved, length_append] at next
        rw [satAdd_one (shorter room)]; exact next

private theorem tallied (wanted : α → Bool) (rest before : List α) (steps total : Nat) (enough : rest.length + 1 ≤ steps)
    (room : Indexable (before ++ rest)) (few : total ≤ before.length) :
    Seek.countedLoop steps (before ++ rest) wanted before.length total = ((total + matching wanted rest : Nat) : Int) := by
  induction rest generalizing before steps total with
  | nil =>
    cases steps with
    | zero => exact absurd enough (Nat.not_succ_le_zero _)
    | succ steps => rw [append_nil]; unfold Seek.countedLoop; rw [listGet_end]; rfl
  | cons item rest again =>
    cases steps with
    | zero => exact absurd enough (Nat.not_succ_le_zero _)
    | succ steps =>
      unfold Seek.countedLoop matching
      rw [listGet_past]; dsimp only
      have more := again (before ++ [item]) steps
      rw [← moved, length_append] at more
      rw [satAdd_one (shorter room)]
      cases wanted item with
      | false => exact more total (Nat.le_of_succ_le_succ enough) room (Nat.le_succ_of_le few)
      | true =>
        have next := more (total + 1) (Nat.le_of_succ_le_succ enough) room (Nat.succ_le_succ few)
        rw [satAdd_one (Nat.le_trans (Nat.succ_le_succ few) (shorter room))]
        show Seek.countedLoop steps _ wanted _ _ = ((total + (matching wanted rest + 1) : Nat) : Int)
        rw [← Nat.add_assoc, Nat.add_right_comm]; exact next

/-- [SYNTH-MODULES-SEEK] The search ends, answers the first item that matches, and refuses only when none does. -/
theorem searchFindsTheFirstMatch (items : List α) (wanted : α → Bool) (room : Indexable items) :
    Seek.first items wanted = match firstMatch wanted items with | some item => .Success item | none => Outcomes.missing "No item matches." :=
  searched wanted items [] (items.length + 1) (Nat.le_refl _) room

/-- [SYNTH-MODULES-SEEK] The count ends and is the number of items that match. -/
theorem countIsEveryMatch (items : List α) (wanted : α → Bool) (room : Indexable items) :
    Seek.count items wanted = ((matching wanted items : Nat) : Int) := by
  have all := tallied wanted items [] (items.length + 1) 0 (Nat.le_refl _) room (Nat.le_refl _)
  rw [Nat.zero_add] at all; exact all

end synth
