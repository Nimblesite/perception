/- [SYNTH-DSP-PROOFS-OSPREY] What the Osprey in these proofs means: its built-in functions on numbers, lists and results.
   scripts/proof/osprey.py translates each proven function, from the compiler's own syntax tree, into calls of these. -/
namespace Osprey

inductive Result (α ε : Type) where
  | Success (value : α)
  | Error (message : ε)

/-- What a function without an argument is given. -/
abbrev Nothing := Unit

/-- A 64-bit float is its bits. Its arithmetic is left unknown, so what is proven holds whatever a float rounds to. -/
structure Flt where
  bits : Nat
opaque Flt.lit : Int → Nat → Flt := fun _ _ => ⟨0⟩
opaque Flt.add : Flt → Flt → Flt := fun a _ => a
opaque Flt.sub : Flt → Flt → Flt := fun a _ => a
opaque Flt.mul : Flt → Flt → Flt := fun a _ => a
opaque Flt.div : Flt → Flt → Flt := fun a _ => a
opaque Flt.beq : Flt → Flt → Bool := fun _ _ => true
opaque Flt.ltb : Flt → Flt → Bool := fun _ _ => true
opaque Flt.leb : Flt → Flt → Bool := fun _ _ => true
opaque floatToInt : Flt → Result Int Unit := fun _ => .Error ()
opaque toFloat : Int → Flt := fun _ => ⟨0⟩
instance : Add Flt := ⟨Flt.add⟩
instance : Sub Flt := ⟨Flt.sub⟩
instance : Mul Flt := ⟨Flt.mul⟩
instance : Div Flt := ⟨Flt.div⟩
instance : BEq Flt := ⟨Flt.beq⟩

class Compared (α : Type) where
  less : α → α → Bool
  atMost : α → α → Bool
def intLess : Int → Int → Bool
  | .ofNat a, .ofNat b => Nat.blt a b
  | .negSucc _, .ofNat _ => true
  | .ofNat _, .negSucc _ => false
  | .negSucc a, .negSucc b => Nat.blt b a
instance : Compared Int := ⟨intLess, fun a b => !intLess b a⟩
instance : Compared Flt := ⟨Flt.ltb, Flt.leb⟩

/-- 64-bit whole numbers stop at their ends instead of wrapping. -/
def saturated : Int → Int
  | .ofNat n => if n ≤ 9223372036854775807 then .ofNat n else .ofNat 9223372036854775807
  | .negSucc n => if n ≤ 9223372036854775807 then .negSucc n else .negSucc 9223372036854775807
def satAdd (a b : Int) : Int := saturated (a + b)
def satSub (a b : Int) : Int := saturated (a - b)
def satMul (a b : Int) : Int := saturated (a * b)

class Long (α : Type) where
  size : α → Nat
instance : Long (List α) := ⟨List.length⟩
/-- How long a text is and how two join are left unknown too: Lean's own answers use axioms. -/
opaque characters : String → Nat := fun _ => 0
opaque textJoin : String → String → String := fun a _ => a
instance : Long String := ⟨characters⟩
def length [Long α] (long : α) : Int := Long.size long
def listGet (items : List α) : Int → Result α Unit
  | .ofNat index => match items[index]? with
    | some item => .Success item
    | none => .Error ()
  | .negSucc _ => .Error ()
def listAppend (items : List α) (item : α) : List α := items ++ [item]
def listPrepend (items : List α) (item : α) : List α := item :: items
def listConcat (one other : List α) : List α := one ++ other
def listDrop (items : List α) (count : Int) : List α := items.drop count.toNat
def listContains [BEq α] (items : List α) (item : α) : Bool := items.any (· == item)
def foldList (items : List α) (start : β) (step : β → α → β) : β := items.foldl step start
def mapList (items : List α) (apply : α → β) : List β := items.map apply
def filterList (items : List α) (keep : α → Bool) : List α := items.filter keep
/-- The whole numbers from `first` up to, not including, `stop`. A list, where Osprey hands them out one by one. -/
def counting (first : Int) : Nat → List Int
  | 0 => []
  | more + 1 => first :: counting (first + 1) more
def range (first stop : Int) : List Int := counting first (stop - first).toNat
def map (items : List α) (apply : α → β) : List β := items.map apply
def toList (items : List α) : List α := items
def structuralEquals [BEq α] (one other : α) : Bool := one == other

instance [Inhabited ε] : Inhabited (Result α ε) := ⟨.Error default⟩
/-- What a loop answers when it has not ended within the steps its proof allows: nobody knows. Nothing can be proven about a loop that
    gets here, so a theorem about a loop also says that it ends in time. -/
opaque stuck {α : Type} [Inhabited α] : α

/-- A list a program can index from end to end. Every list in memory is one. -/
def Indexable (items : List α) : Prop := items.length ≤ 9223372036854775807

-- Lean's own library proves these with the axiom `propext`; here they need none.
theorem cancel : ∀ n m : Nat, n + m - m = n
  | _, 0 => rfl
  | n, m + 1 => (Nat.succ_sub_succ_eq_sub (n + m) m).trans (cancel n m)
theorem gone : ∀ {a b : Nat}, a ≤ b → a - b = 0
  | 0, b, _ => Nat.zero_sub b
  | a + 1, 0, h => absurd h (Nat.not_succ_le_zero a)
  | a + 1, b + 1, h => (Nat.succ_sub_succ_eq_sub a b).trans (gone (Nat.le_of_succ_le_succ h))
theorem rejoin : ∀ {a b : Nat}, b ≤ a → a - b + b = a
  | _, 0, _ => rfl
  | 0, b + 1, h => absurd h (Nat.not_succ_le_zero b)
  | a + 1, b + 1, h => by rw [Nat.succ_sub_succ_eq_sub]; exact congrArg Nat.succ (rejoin (Nat.le_of_succ_le_succ h))
theorem sub_under {a b c : Nat} (h : a ≤ b + c) : a - c ≤ b := by
  have less := Nat.sub_le_sub_right h c; rw [cancel] at less; exact less
theorem room_for {a b c : Nat} (h : a + b ≤ c) : a ≤ c - b := by
  have less := Nat.sub_le_sub_right h b; rw [cancel] at less; exact less
theorem sub_back {a b : Nat} (h : b ≤ a) : a - (a - b) = b := by
  have whole := rejoin h
  generalize a - b = d at whole ⊢; rw [← whole, Nat.add_comm, cancel]
theorem carry (a : Nat) {b c : Nat} (h : c ≤ b) : a + b - c = a + (b - c) := by
  have whole := rejoin h
  generalize b - c = d at whole ⊢; rw [← whole, ← Nat.add_assoc, cancel]

theorem satAdd_one {n : Nat} (room : n + 1 ≤ 9223372036854775807) : satAdd n 1 = ((n + 1 : Nat) : Int) :=
  show (if n + 1 ≤ 9223372036854775807 then Int.ofNat (n + 1) else _) = _ from if_pos room
theorem satAdd_nat {a b : Nat} (room : a + b ≤ 9223372036854775807) : satAdd a b = ((a + b : Nat) : Int) :=
  show (if a + b ≤ 9223372036854775807 then Int.ofNat (a + b) else _) = _ from if_pos room
theorem subNat (top b : Nat) (fits : b + 1 ≤ top) : Int.subNatNat top (b + 1) = ((top - (b + 1) : Nat) : Int) := by
  unfold Int.subNatNat; rw [gone fits]; rfl
theorem within {n : Nat} (room : n ≤ 9223372036854775807) : saturated (n : Int) = n :=
  show (if n ≤ 9223372036854775807 then Int.ofNat n else _) = _ from if_pos room
theorem left_under (top b : Nat) (known : top ≤ 9223372036854775807) (fits : b + 1 ≤ top) :
    satSub (top : Int) ((b + 1 : Nat) : Int) = ((top - (b + 1) : Nat) : Int) := by
  show saturated (Int.subNatNat top (b + 1)) = _
  rw [subNat top b fits]; exact within (Nat.le_trans (Nat.sub_le _ _) known)
/-- Taking away never passes zero once the answer is a count. -/
theorem satSub_toNat (a b : Nat) (room : a ≤ 9223372036854775807) : (satSub a b).toNat = a - b := by
  cases b with
  | zero =>
    show (saturated (Int.ofNat a)).toNat = a
    show (if a ≤ 9223372036854775807 then Int.ofNat a else _).toNat = a
    rw [if_pos room]; rfl
  | succ b =>
    show (saturated (Int.subNatNat a (b + 1))).toNat = _
    unfold Int.subNatNat
    cases over : b + 1 - a with
    | zero =>
      show (if a - (b + 1) ≤ 9223372036854775807 then Int.ofNat (a - (b + 1)) else _).toNat = _
      rw [if_pos (Nat.le_trans (Nat.sub_le _ _) room)]; rfl
    | succ more =>
      have none : a - (b + 1) = 0 := by
        cases Nat.lt_or_ge a (b + 1) with
        | inl less => exact gone (Nat.le_of_lt less)
        | inr most => exact Nat.noConfusion (over.symm.trans (gone most))
      rw [none]
      show (if more ≤ 9223372036854775807 then Int.negSucc more else _).toNat = 0
      cases Nat.lt_or_ge 9223372036854775807 more with
      | inl big => rw [if_neg (Nat.not_le_of_gt big)]; rfl
      | inr small => rw [if_pos small]; rfl
theorem listGet_some {items : List α} {index : Nat} {item : α} (there : items[index]? = some item) : listGet items index = .Success item := by
  show (match items[index]? with | some item => _ | none => _) = _; rw [there]
theorem listGet_none {items : List α} {index : Nat} (past : items[index]? = none) : listGet items index = .Error () := by
  show (match items[index]? with | some item => _ | none => _) = _; rw [past]
theorem listGet_past (before rest : List α) (item : α) : listGet (before ++ item :: rest) before.length = .Success item := by
  have found : (before ++ item :: rest)[before.length]? = some item := by
    induction before with
    | nil => rfl
    | cons _ _ same => exact same
  show (match (before ++ item :: rest)[before.length]? with | some item => _ | none => _) = _
  rw [found]
theorem listGet_end (items : List α) : listGet items items.length = .Error () := by
  have gone : items[items.length]? = none := by
    induction items with
    | nil => rfl
    | cons _ _ same => exact same
  show (match items[items.length]? with | some item => _ | none => _) = _
  rw [gone]
theorem length_append (one two : List α) : (one ++ two).length = one.length + two.length := by
  induction one with
  | nil => exact (Nat.zero_add _).symm
  | cons _ rest same => show (rest ++ two).length + 1 = rest.length + 1 + two.length; rw [same, Nat.add_right_comm]

theorem less_true {a b : Nat} (h : a < b) : Compared.less (a : Int) b = true := Nat.ble_eq_true_of_le h
theorem less_same (a : Nat) : Compared.less (a : Int) a = false := by
  show Nat.ble (a + 1) a = false
  cases said : Nat.ble (a + 1) a with
  | false => rfl
  | true => exact absurd (Nat.le_of_ble_eq_true said) (Nat.not_succ_le_self a)
theorem atMost_true {a b : Nat} (h : a ≤ b) : Compared.atMost (a : Int) b = true := by
  show (!Nat.ble (b + 1) a) = true
  cases said : Nat.ble (b + 1) a with
  | false => rfl
  | true => exact absurd (Nat.lt_of_lt_of_le (Nat.le_of_ble_eq_true said) h) (Nat.lt_irrefl _)
theorem atMost_false {a b : Nat} (h : b < a) : Compared.atMost (a : Int) b = false := congrArg not (less_true h)
private theorem fits_below (top at_ b : Nat) (known : top ≤ 9223372036854775807) (room : at_ + (b + 1) ≤ top) :
    Compared.atMost (at_ : Int) (satSub (top : Int) ((b + 1 : Nat) : Int)) = true := by
  rw [left_under top b known (Nat.le_trans (Nat.le_add_left _ _) room)]; exact atMost_true (room_for room)
private theorem passes_top (top at_ b : Nat) (known : top ≤ 9223372036854775807) (most : b + 1 ≤ top) (past : top < at_ + (b + 1)) :
    Compared.atMost (at_ : Int) (satSub (top : Int) ((b + 1 : Nat) : Int)) = false := by
  rw [left_under top b known most]
  refine atMost_false ?_
  cases Nat.lt_or_ge (top - (b + 1)) at_ with
  | inl less => exact less
  | inr enough => exact absurd (Nat.lt_of_lt_of_le past (rejoin most ▸ Nat.add_le_add_right enough (b + 1))) (Nat.lt_irrefl _)
/-- Whether a whole number has room for `b + 1` more under the largest one. -/
theorem fits_under {at_ b : Nat} (room : at_ + (b + 1) ≤ 9223372036854775807) :
    Compared.atMost (at_ : Int) (satSub 9223372036854775807 ((b + 1 : Nat) : Int)) = true := fits_below _ at_ b (Nat.le_refl _) room
theorem passes_over {at_ b : Nat} (most : b + 1 ≤ 9223372036854775807) (past : 9223372036854775807 < at_ + (b + 1)) :
    Compared.atMost (at_ : Int) (satSub 9223372036854775807 ((b + 1 : Nat) : Int)) = false := passes_top _ at_ b (Nat.le_refl _) most past
theorem no_and (b : Bool) : (false && b) = false := rfl
theorem yes_and (b : Bool) : (true && b) = b := rfl
theorem both_hold {a b : Bool} (one : a = true) (other : b = true) : (a && b) = true := by rw [one, other]; rfl
theorem both {a b : Bool} (h : (a && b) = true) : a = true ∧ b = true := by cases a <;> cases b <;> first | exact ⟨rfl, rfl⟩ | exact Bool.noConfusion h
theorem neither {a b : Bool} (h : (a || b) = false) : a = false ∧ b = false := by cases a <;> cases b <;> first | exact ⟨rfl, rfl⟩ | exact Bool.noConfusion h
theorem map_at (apply : α → β) (items : List α) (index : Nat) : (items.map apply)[index]? = (items[index]?).map apply := by
  induction items generalizing index with
  | nil => rfl
  | cons _ _ same => cases index with
    | zero => rfl
    | succ index => exact same index
theorem map_length (apply : α → β) (items : List α) : (items.map apply).length = items.length := by
  induction items with
  | nil => rfl
  | cons _ _ same => exact congrArg _ same
theorem kept_iff (keep : α → Bool) (items : List α) (item : α) : item ∈ items.filter keep ↔ item ∈ items ∧ keep item = true := by
  induction items with
  | nil => exact ⟨fun h => (nomatch h), fun h => (nomatch h.1)⟩
  | cons head rest same =>
    unfold List.filter
    cases fits : keep head with
    | true => exact ⟨fun h => by cases h with
        | head => exact ⟨.head _, fits⟩
        | tail _ h => exact ⟨.tail _ (same.1 h).1, (same.1 h).2⟩,
      fun ⟨there, yes⟩ => by cases there with
        | head => exact .head _
        | tail _ h => exact .tail _ (same.2 ⟨h, yes⟩)⟩
    | false => exact ⟨fun h => ⟨.tail _ (same.1 h).1, (same.1 h).2⟩,
      fun ⟨there, yes⟩ => by cases there with
        | head => exact Bool.noConfusion (fits.symm.trans yes)
        | tail _ h => exact same.2 ⟨h, yes⟩⟩
theorem map_map (apply : α → β) (next : β → γ) (items : List α) : (items.map apply).map next = items.map (fun item => next (apply item)) := by
  induction items with
  | nil => rfl
  | cons _ _ same => exact congrArg _ same
theorem map_same {apply next : α → β} (items : List α) (h : ∀ item, apply item = next item) : items.map apply = items.map next := by
  induction items with
  | nil => rfl
  | cons item _ same => show apply item :: _ = next item :: _; rw [h, same]

-- Lean's own library proves these with the axiom `propext`; here they need none.
theorem append_nil (items : List α) : items ++ [] = items := by
  induction items with
  | nil => rfl
  | cons _ _ same => exact congrArg _ same
theorem append_assoc (one two three : List α) : one ++ two ++ three = one ++ (two ++ three) := by
  induction one with
  | nil => rfl
  | cons _ _ same => exact congrArg _ same

end Osprey
