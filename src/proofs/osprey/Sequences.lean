import Osprey
import Halves
/- Theorems about src/synth/src/sequences.ospml: copying a list keeps every item, in order, and adds none. -/
open Osprey
namespace synth
variable {α β : Type}

--! Sequences::takeLoop (items : List α) (i : Int) (count : Int) (fallback : α) (acc : List α) : List α within items.length + 1
--! Sequences::take (items : List α) (count : Int) : List α
--! Sequences::joined (left : List α) (right : List α) : List α
--! Sequences::flattened (parts : List (List α)) : List α
--! Sequences::mapIndexedLoop (items : List α) (apply : Int → α → β) (i : Int) (count : Int) (fallback : α) (acc : List β) : List β within items.length + 1
--! Sequences::mapIndexed (items : List α) (apply : Int → α → β) : List β
--! Sequences::replaced (values : List α) (index : Int) (value : α) : List α

private theorem shorter {before rest : List α} {item : α} {most : Nat} (room : (before ++ item :: rest).length ≤ most) : before.length + 1 ≤ most := by
  rw [length_append] at room
  exact Nat.le_trans (Nat.add_le_add_left (Nat.succ_le_succ (Nat.zero_le _)) _) room

private theorem moved (before rest : List α) (item : α) : before ++ item :: rest = (before ++ [item]) ++ rest := by
  rw [append_assoc]; rfl

private theorem longer (before : List α) (item : α) : (before ++ [item]).length = before.length + 1 := length_append _ _

private theorem copied (before want after acc : List α) (fallback : α) (steps : Nat) (enough : want.length < steps)
    (room : before.length + want.length ≤ 9223372036854775807) :
    Sequences.takeLoopLoop steps (before ++ (want ++ after)) before.length ((before.length + want.length : Nat) : Int) fallback acc = acc ++ want := by
  induction want generalizing before acc steps with
  | nil => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      unfold Sequences.takeLoopLoop
      show (match Compared.less (before.length : Int) before.length with | true => _ | false => _) = _
      rw [less_same]; exact (append_nil _).symm
  | cons item rest same => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      have next : before.length + 1 ≤ 9223372036854775807 := Nat.le_trans (Nat.add_le_add_left (Nat.succ_le_succ (Nat.zero_le _)) _) room
      have total : before.length + (rest.length + 1) = (before ++ [item]).length + rest.length := by
        rw [longer, Nat.add_assoc, Nat.add_comm 1]
      unfold Sequences.takeLoopLoop
      rw [less_true (show before.length < before.length + (item :: rest).length from Nat.lt_add_of_pos_right (Nat.succ_pos _)), satAdd_one next]
      show Sequences.takeLoopLoop steps _ _ _ fallback (acc ++ [match listGet (before ++ item :: (rest ++ after)) before.length with | .Success v => v | .Error _ => fallback]) = _
      rw [listGet_past]; dsimp only
      show Sequences.takeLoopLoop steps (before ++ item :: (rest ++ after)) ((before.length + 1 : Nat) : Int) ((before.length + (rest.length + 1) : Nat) : Int) fallback (acc ++ [item]) = _
      rw [total, ← longer before item, moved before (rest ++ after) item, same (before ++ [item]) (acc ++ [item]) steps (Nat.lt_of_succ_lt_succ enough) (total ▸ room), append_assoc]; rfl

private theorem cut (items : List α) (count : Nat) (h : count ≤ items.length) :
    ∃ after, items = items.take count ++ after ∧ (items.take count).length = count := by
  induction items generalizing count with
  | nil => cases count with
    | zero => exact ⟨[], rfl, rfl⟩
    | succ _ => exact absurd h (Nat.not_succ_le_zero _)
  | cons item rest same => cases count with
    | zero => exact ⟨item :: rest, rfl, rfl⟩
    | succ count =>
      have ⟨after, whole, size⟩ := same count (Nat.le_of_succ_le_succ h)
      exact ⟨after, congrArg _ whole, congrArg _ size⟩

private theorem takeAll (items : List α) (count : Nat) (h : items.length ≤ count) : items.take count = items := by
  induction items generalizing count with
  | nil => cases count <;> rfl
  | cons item rest same => cases count with
    | zero => exact absurd h (Nat.not_succ_le_zero _)
    | succ count => exact congrArg _ (same count (Nat.le_of_succ_le_succ h))

/-- [SYNTH-MODULES-SEQUENCES] Taking a number of items gives exactly the first ones, all of them when there are fewer, and none for zero
    or less. Joining is one list after the other, and flattening is every piece after the one before it: nothing lost, repeated or reordered. -/
theorem copyingKeepsEveryItem (items left : List α) (parts : List (List α)) (count : Nat) (room : Indexable items)
    (rooms : ∀ part ∈ parts, Indexable part) :
    Sequences.take items count = items.take count ∧
    Sequences.take items (.negSucc count) = [] ∧
    Sequences.joined left items = left ++ items ∧
    Sequences.flattened parts = parts.flatten := by
  have joins : ∀ left right : List α, Indexable right → Sequences.joined left right = left ++ right := by
    intro left right room
    cases left with
    | nil => rfl
    | cons head tail =>
      cases right with
      | nil => exact (append_nil _).symm
      | cons first rest =>
        have all := copied [] (first :: rest) [] (head :: tail) first ((first :: rest).length + 1) (Nat.lt_succ_self _) (by rw [show ([] : List α).length = 0 from rfl, Nat.zero_add]; exact room)
        rw [append_nil] at all
        rw [show ([] : List α).length + (first :: rest).length = (first :: rest).length from Nat.zero_add _] at all
        exact all
  refine ⟨?_, rfl, joins _ _ room, ?_⟩
  · cases count with
    | zero => rfl
    | succ count =>
      unfold Sequences.take
      rw [show Compared.atMost ((count + 1 : Nat) : Int) 0 = false from congrArg not (less_true (Nat.succ_pos count))]
      show (match !(Nat.blt (count + 1) items.length) with | true => items | false => _) = _
      cases fits : Nat.blt (count + 1) items.length with
      | false =>
        refine (takeAll _ _ ?_).symm
        cases Nat.lt_or_ge (count + 1) items.length with
        | inl less => exact Bool.noConfusion ((Nat.ble_eq_true_of_le less).symm.trans fits)
        | inr most => exact most
      | true =>
        have less := Nat.le_of_lt (Nat.le_of_ble_eq_true fits)
        cases items with
        | nil => exact absurd less (Nat.not_succ_le_zero _)
        | cons first rest =>
          have ⟨after, whole, size⟩ := cut (first :: rest) (count + 1) less
          have all := copied [] ((first :: rest).take (count + 1)) after [] first ((first :: rest).length + 1)
            (by rw [size]; exact Nat.lt_succ_of_le less) (by rw [size, show ([] : List α).length = 0 from rfl, Nat.zero_add]; exact Nat.le_trans less room)
          rw [size, show ([] : List α).length + (count + 1) = count + 1 from Nat.zero_add _] at all
          have same : ([] : List α) ++ ((first :: rest).take (count + 1) ++ after) = first :: rest := whole.symm
          rw [same] at all; exact all
  · have from_ : ∀ (parts : List (List α)) (before : List α), (∀ part ∈ parts, Indexable part) →
        parts.foldl (fun all part => Sequences.joined all part) before = before ++ parts.flatten := by
      intro parts
      induction parts with
      | nil => intro before _; exact (append_nil _).symm
      | cons part rest same =>
        intro before rooms
        show rest.foldl _ (Sequences.joined before part) = before ++ (part ++ rest.flatten)
        rw [joins _ _ (rooms part (.head _)), same _ fun each there => rooms each (.tail _ there), append_assoc]
    exact from_ parts [] rooms

/-- Each item with its position, by its definition. -/
def numbered (apply : Int → α → β) : Nat → List α → List β
  | _, [] => []
  | at_, item :: rest => apply at_ item :: numbered apply (at_ + 1) rest

private theorem counted (apply : Int → α → β) (before rest : List α) (fallback : α) (acc : List β) (steps : Nat) (enough : rest.length < steps)
    (room : (before ++ rest).length ≤ 9223372036854775807) :
    Sequences.mapIndexedLoopLoop steps (before ++ rest) apply before.length ((before ++ rest).length : Nat) fallback acc = acc ++ numbered apply before.length rest := by
  induction rest generalizing before acc steps with
  | nil => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps => unfold Sequences.mapIndexedLoopLoop; rw [append_nil, less_same]; exact (append_nil _).symm
  | cons item rest same => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      unfold Sequences.mapIndexedLoopLoop
      rw [less_true (show before.length < (before ++ item :: rest).length by rw [length_append]; exact Nat.lt_add_of_pos_right (Nat.succ_pos _)),
        satAdd_one (shorter room), listGet_past]
      dsimp only
      rw [← longer before item, moved before rest item, same (before ++ [item]) _ steps (Nat.lt_of_succ_lt_succ enough) (moved before rest item ▸ room)]
      show (acc ++ [apply before.length item]) ++ _ = acc ++ (apply before.length item :: _)
      rw [append_assoc, longer]; rfl

private theorem numbered_at (apply : Int → α → β) (items : List α) (start index : Nat) :
    (numbered apply start items)[index]? = (items[index]?).map (apply ((start + index : Nat) : Int)) := by
  induction items generalizing start index with
  | nil => rfl
  | cons item rest same => cases index with
    | zero => rfl
    | succ index =>
      show (numbered apply (start + 1) rest)[index]? = _
      rw [same, Nat.add_assoc, Nat.add_comm 1]; rfl

/-- [SYNTH-MODULES-SEQUENCES] Mapping with positions gives every item its own position, counted from 0. Replacing an item changes the one
    at that position and no other, and never the length. -/
theorem replacingChangesOneItem (items : List α) (apply : Int → α → β) (index at_ : Nat) (value : α) (room : Indexable items) :
    (Sequences.mapIndexed items apply)[index]? = (items[index]?).map (apply index) ∧
    (Sequences.replaced items at_ value)[index]? = (items[index]?).map (fun held => if ((index : Int) == (at_ : Int)) = true then value else held) := by
  have each : ∀ {γ : Type} (apply : Int → α → γ), (Sequences.mapIndexed items apply)[index]? = (items[index]?).map (apply index) := by
    intro γ apply
    cases items with
    | nil => rfl
    | cons first rest =>
      have all := counted apply [] (first :: rest) first [] ((first :: rest).length + 1) (Nat.lt_succ_self _) room
      show (Sequences.mapIndexedLoopLoop ((first :: rest).length + 1) ([] ++ first :: rest) apply (([] : List α).length : Int) (([] ++ first :: rest).length : Nat) first [])[index]? = _
      rw [all]
      show (numbered apply 0 (first :: rest))[index]? = _
      rw [numbered_at, Nat.zero_add]
  refine ⟨each apply, ?_⟩
  unfold Sequences.replaced; rw [each]
  cases items[index]? with
  | none => rfl
  | some held => dsimp only [Option.map]; cases ((index : Int) == (at_ : Int)) <;> rfl

--! Sequences::filled (samples : List Flt) (count : Int) : List Flt

private theorem counting_at (more start index : Nat) :
    (counting start more).length = more ∧
    (index < more → (counting start more)[index]? = some ((start + index : Nat) : Int)) ∧ (more ≤ index → (counting start more)[index]? = none) := by
  induction more generalizing start index with
  | zero => exact ⟨rfl, fun h => absurd h (Nat.not_lt_zero _), fun _ => by cases index <;> rfl⟩
  | succ more same =>
    refine ⟨congrArg Nat.succ (same (start + 1) 0).1, fun h => ?_, fun h => ?_⟩
    · cases index with
      | zero => rfl
      | succ index =>
        show (counting ((start + 1 : Nat) : Int) more)[index]? = _
        rw [(same (start + 1) index).2.1 (Nat.lt_of_succ_lt_succ h), Nat.add_assoc, Nat.add_comm 1]
    · cases index with
      | zero => exact absurd h (Nat.not_succ_le_zero _)
      | succ index => exact (same (start + 1) index).2.2 (Nat.le_of_succ_le_succ h)

/-- [SYNTH-MODULES-SEQUENCES] Filling a block gives exactly `count` samples: each one is the sample at its own place, and silence past the
    last one given. -/
theorem fillingPadsWithSilence (samples : List Flt) (count index : Nat) :
    (Sequences.filled samples count).length = count ∧
    (index < count → (Sequences.filled samples count)[index]? = some (match samples[index]? with | some sample => sample | none => Flt.lit 0 0)) ∧
    (count ≤ index → (Sequences.filled samples count)[index]? = none) := by
  have ⟨long, inside, past⟩ := counting_at count 0 index
  have all : Sequences.filled samples count = (counting ((0 : Nat) : Int) count).map (fun i => match listGet samples i with | .Success value => value | .Error _ => Flt.lit 0 0) := rfl
  rw [all]
  refine ⟨(map_length _ _).trans long, fun h => ?_, fun h => by rw [map_at, past h]; rfl⟩
  rw [map_at, inside h, Nat.zero_add]
  show some (match listGet samples (index : Int) with | .Success value => value | .Error _ => Flt.lit 0 0) = _
  cases here : samples[index]? with
  | none => rw [listGet_none here]
  | some sample => rw [listGet_some here]

variable {γ : Type}

--! Sequences::halvedLoop (one : List α) (other : List β) (apply : Int → α → β → γ) (i : Int) (half : Int) (a0 : α) (b0 : β) (acc : List γ) : List γ within one.length + 1
--! Sequences::halved (one : List α) (other : List β) (lower : Int → α → β → γ) (upper : Int → α → β → γ) : List γ

-- Lean's own library proves these with the axiom `propext`; here they need none.
private theorem wholes {a b : Nat} (most : a ≤ b) : (a : Int) ≤ b := by
  cases a with
  | zero => exact Int.NonNeg.mk b
  | succ a => show Int.NonNeg (Int.subNatNat b (a + 1)); rw [subNat b a most]; exact .mk _
private theorem passed {a b : Nat} (less : b < a) : ¬(a : Int) ≤ b := by
  cases a with
  | zero => exact absurd less (Nat.not_lt_zero _)
  | succ a =>
    show ¬Int.NonNeg (Int.subNatNat b (a + 1))
    unfold Int.subNatNat
    cases over : a + 1 - b with
    | zero =>
      have same := rejoin (Nat.le_of_lt less)
      rw [over, Nat.zero_add] at same
      exact absurd (same ▸ less) (Nat.lt_irrefl _)
    | succ more => exact fun h => nomatch h

private theorem shortest (one : List α) (other : List β) : min (length one) (length other) = ((one.zip other).length : Int) := by
  have zipped : (one.zip other).length = if one.length ≤ other.length then one.length else other.length := by
    induction one generalizing other with
    | nil => exact (if_pos (Nat.zero_le _)).symm
    | cons _ xs same => cases other with
      | nil => exact (if_neg (Nat.not_succ_le_zero _)).symm
      | cons _ ys =>
        show (xs.zip ys).length + 1 = if xs.length + 1 ≤ ys.length + 1 then xs.length + 1 else ys.length + 1
        rw [same]
        cases Nat.lt_or_ge ys.length xs.length with
        | inl less => rw [if_neg (Nat.not_le_of_gt less), if_neg (Nat.not_le_of_gt (Nat.succ_lt_succ less))]
        | inr most => rw [if_pos most, if_pos (Nat.succ_le_succ most)]
  rw [zipped]
  show (if (one.length : Int) ≤ (other.length : Int) then (one.length : Int) else (other.length : Int)) = _
  cases Nat.lt_or_ge other.length one.length with
  | inl less => rw [if_neg (Nat.not_le_of_gt less), if_neg (passed less)]
  | inr most => rw [if_pos most, if_pos (wholes most)]

private theorem ended (apply : Int → α → β → γ) (a0 : α) (b0 : β) (one : List α) (other : List β) (at_ : Nat) (acc : List γ) (steps : Nat)
    (some_ : 0 < steps) : Sequences.halvedLoopLoop steps one other apply at_ at_ a0 b0 acc = acc ++ [] := by
  cases steps with
  | zero => exact absurd some_ (Nat.lt_irrefl _)
  | succ steps => unfold Sequences.halvedLoopLoop; rw [less_same]; exact (append_nil _).symm

private theorem paired (apply : Int → α → β → γ) (a0 : α) (b0 : β) (xs : List α) (ys : List β) (before : List α) (behind : List β)
    (level : before.length = behind.length) (acc : List γ) (steps : Nat) (enough : xs.length < steps)
    (room : before.length + xs.length ≤ 9223372036854775807) :
    Sequences.halvedLoopLoop steps (before ++ xs) (behind ++ ys) apply before.length ((before.length + (xs.zip ys).length : Nat) : Int) a0 b0 acc =
      acc ++ Halves.zippedFrom (fun index => apply (index : Int)) before.length xs ys := by
  induction xs generalizing ys before behind acc steps with
  | nil => exact ended apply a0 b0 _ _ _ acc steps enough
  | cons x xs same => cases ys with
    | nil => exact ended apply a0 b0 _ _ _ acc steps (Nat.lt_of_le_of_lt (Nat.zero_le _) enough)
    | cons y ys => cases steps with
      | zero => exact absurd enough (Nat.not_lt_zero _)
      | succ steps =>
        have next : before.length + 1 ≤ 9223372036854775807 := Nat.le_trans (Nat.add_le_add_left (Nat.succ_le_succ (Nat.zero_le _)) _) room
        have total : ∀ n, before.length + (n + 1) = (before ++ [x]).length + n := fun n => by rw [longer, Nat.add_assoc, Nat.add_comm 1]
        have other : listGet (behind ++ y :: ys) before.length = .Success y := by rw [level]; exact listGet_past behind ys y
        unfold Sequences.halvedLoopLoop
        rw [less_true (show before.length < before.length + ((x :: xs).zip (y :: ys)).length from Nat.lt_add_of_pos_right (Nat.succ_pos _)),
          satAdd_one next, listGet_past, other]
        dsimp only
        have rest := same ys (before ++ [x]) (behind ++ [y]) (by rw [longer, longer, level]) (acc ++ [apply before.length x y]) steps
          (Nat.lt_of_succ_lt_succ enough) (total xs.length ▸ room)
        rw [← total, ← moved, ← moved, append_assoc, longer] at rest
        exact rest

/-- [SYNTH-MODULES-SEQUENCES] [SYNTH-MODULES-FFTS] Halving runs `lower` over every position and pair up to the shorter list, then `upper`
    over the same. The FFT theorems rest on exactly this. -/
theorem halvingJoinsBothPasses (one : List α) (other : List β) (lower upper : Int → α → β → γ) (room : Indexable one) :
    Sequences.halved one other lower upper =
      Halves.halved (fun index => lower (index : Int)) (fun index => upper (index : Int)) one other := by
  cases one with
  | nil => rfl
  | cons x xs => cases other with
    | nil => rfl
    | cons y ys =>
      have pass (apply : Int → α → β → γ) (acc : List γ) := paired apply x y (x :: xs) (y :: ys) [] [] rfl acc ((x :: xs).length + 1)
        (Nat.lt_succ_self _) ((Nat.zero_add _).symm ▸ room)
      have sized := shortest (x :: xs) (y :: ys)
      show Sequences.halvedLoopLoop _ _ _ upper 0 (min (length (x :: xs)) (length (y :: ys))) x y
        (Sequences.halvedLoopLoop _ _ _ lower 0 (min (length (x :: xs)) (length (y :: ys))) x y []) = _
      rw [sized]
      have first := pass lower []
      have second := pass upper (Halves.zippedFrom (fun index => lower (index : Int)) 0 (x :: xs) (y :: ys))
      rw [show ([] : List α).length + ((x :: xs).zip (y :: ys)).length = ((x :: xs).zip (y :: ys)).length from Nat.zero_add _] at first second
      exact (congrArg _ first).trans second

end synth
