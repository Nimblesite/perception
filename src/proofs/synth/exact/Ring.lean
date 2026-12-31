import Lean
import Exact
/- `ring`: equalities of a commutative ring with decimal literals, decided by computation. It uses no axiom, which
   Lean's own `grind` and Mathlib's `ring` both do, so every theorem built on it replays in Osprey's kernel as
   `axioms: none`. -/
open Field

namespace Exact
section laws
variable {R : Type} [Field R]
theorem add_zero (a : R) : a + 0 = a := by rw [add_comm, zero_add]
theorem mul_one (a : R) : a * 1 = a := by rw [mul_comm, one_mul]
theorem add_mul (a b c : R) : (a + b) * c = a * c + b * c := by rw [mul_comm, mul_add, mul_comm c a, mul_comm c b]
theorem add_neg (a : R) : a + -a = 0 := by rw [add_comm, neg_add]
theorem add_cancel {a b c : R} (h : a + c = b + c) : a = b := by
  have k := congrArg (fun x => x + -c) h
  dsimp only at k
  rw [add_assoc, add_assoc, add_neg, add_zero, add_zero] at k
  exact k
theorem zero_mul (a : R) : (0 : R) * a = 0 := by
  apply add_cancel (c := (0 : R) * a)
  rw [← add_mul, zero_add, zero_add]
theorem mul_zero (a : R) : a * (0 : R) = 0 := by rw [mul_comm, zero_mul]
theorem neg_unique {a b : R} (h : a + b = 0) : a = -b := add_cancel (h.trans (neg_add b).symm)
theorem add_left (a b c : R) : a + (b + c) = b + (a + c) := by rw [← add_assoc, add_comm a b, add_assoc]
theorem mul_left (a b c : R) : a * (b * c) = b * (a * c) := by rw [← mul_assoc, mul_comm a b, mul_assoc]
theorem add_swap (a b c d : R) : (a + b) + (c + d) = (a + c) + (b + d) := by
  rw [add_assoc, add_left b c d, ← add_assoc]
end laws

namespace Solve
/-- `count · tenth ^ places · (product of the variables)`. -/
structure T where
  count : Nat
  places : Nat
  vars : List Nat

def insertVar (i : Nat) : List Nat → List Nat
  | [] => [i]
  | j :: rest => cond (Nat.ble i j) (i :: j :: rest) (j :: insertVar i rest)
def mergeVars : List Nat → List Nat → List Nat
  | [], other => other
  | i :: rest, other => insertVar i (mergeVars rest other)
def times (a b : T) : T := ⟨a.count * b.count, a.places + b.places, mergeVars a.vars b.vars⟩
def timesAll (a : T) : List T → List T
  | [] => []
  | b :: rest => times a b :: timesAll a rest
def product : List T → List T → List T
  | [], _ => []
  | a :: rest, other => timesAll a other ++ product rest other

def tenfold (count : Nat) : Nat → Nat
  | 0 => count
  | n + 1 => tenfold count n * 10
def raise (n : Nat) (t : T) : T := ⟨tenfold t.count n, t.places + n, t.vars⟩
def larger (a b : Nat) : Nat := cond (Nat.ble a b) b a
def deepest : List T → Nat
  | [] => 0
  | t :: rest => larger t.places (deepest rest)
def level (d : Nat) : List T → List T
  | [] => []
  | t :: rest => raise (d - t.places) t :: level d rest

def before : List Nat → List Nat → Bool
  | [], _ => true
  | _ :: _, [] => false
  | i :: a, j :: b => cond (Nat.beq i j) (before a b) (Nat.ble i j)
def sameVars : List Nat → List Nat → Bool
  | [], [] => true
  | i :: a, j :: b => cond (Nat.beq i j) (sameVars a b) false
  | _, _ => false
def alike (t s : T) : Bool := cond (Nat.beq t.places s.places) (sameVars t.vars s.vars) false
def insert (t : T) : List T → List T
  | [] => [t]
  | s :: rest => cond (alike t s) (⟨t.count + s.count, s.places, s.vars⟩ :: rest)
                   (cond (before t.vars s.vars) (t :: s :: rest) (s :: insert t rest))
def sort : List T → List T
  | [] => []
  | t :: rest => cond (Nat.beq t.count 0) (sort rest) (insert t (sort rest))
def canon (d : Nat) (ts : List T) : List T := sort (level d ts)
def equal : List T → List T → Bool
  | [], [] => true
  | t :: a, s :: b => cond (Nat.beq t.count s.count) (cond (alike t s) (equal a b) false) false
  | _, _ => false
/-- The `i`th variable's value; past the end, the last one's. -/
def nth {α : Type} (last : α) : List α → Nat → α
  | [], _ => last
  | a :: _, 0 => a
  | _ :: rest, i + 1 => nth last rest i

section meaning
variable {R : Type} [Field R] (ρ : Nat → R)
def places : Nat → R
  | 0 => 1
  | n + 1 => places n * tenth
def vars : List Nat → R
  | [] => 1
  | i :: rest => ρ i * vars rest
def val (t : T) : R := Ops.nat t.count * (places t.places * vars ρ t.vars)
def sum : List T → R
  | [] => 0
  | t :: rest => val ρ t + sum rest

theorem places_add (m n : Nat) : (places (m + n) : R) = places m * places n := by
  induction n with
  | zero => exact (mul_one _).symm
  | succ n ih => show places (m + n) * tenth = _ * (places n * tenth); rw [ih, mul_assoc]
theorem insertVar_val (i : Nat) (l : List Nat) : vars ρ (insertVar i l) = ρ i * vars ρ l := by
  induction l with
  | nil => rfl
  | cons j rest ih =>
    unfold insertVar
    cases Nat.ble i j with
    | true => rfl
    | false => show ρ j * vars ρ (insertVar i rest) = _; rw [ih]; exact mul_left _ _ _
theorem mergeVars_val (a b : List Nat) : vars ρ (mergeVars a b) = vars ρ a * vars ρ b := by
  induction a with
  | nil => exact (one_mul _).symm
  | cons i rest ih => show vars ρ (insertVar i _) = _; rw [insertVar_val, ih]; exact (mul_assoc _ _ _).symm
theorem mul_swap (a b c d : R) : (a * b) * (c * d) = (a * c) * (b * d) := by rw [mul_assoc, mul_left b c d, ← mul_assoc]
theorem times_val (a b : T) : val ρ (times a b) = val ρ a * val ρ b := by
  show Ops.nat (a.count * b.count) * (places (a.places + b.places) * vars ρ (mergeVars a.vars b.vars)) = _
  rw [nat_mul, places_add, mergeVars_val, mul_swap (places _), mul_swap (Ops.nat _)]; rfl
theorem sum_append (a b : List T) : sum ρ (a ++ b) = sum ρ a + sum ρ b := by
  induction a with
  | nil => exact (zero_add _).symm
  | cons t rest ih => show val ρ t + sum ρ (rest ++ b) = _; rw [ih]; exact (add_assoc _ _ _).symm
theorem timesAll_sum (a : T) (b : List T) : sum ρ (timesAll a b) = val ρ a * sum ρ b := by
  induction b with
  | nil => exact (mul_zero _).symm
  | cons t rest ih => show val ρ (times a t) + sum ρ (timesAll a rest) = _; rw [ih, times_val]; exact (mul_add _ _ _).symm
theorem product_sum (a b : List T) : sum ρ (product a b) = sum ρ a * sum ρ b := by
  induction a with
  | nil => exact (zero_mul _).symm
  | cons t rest ih => show sum ρ (timesAll t b ++ product rest b) = _; rw [sum_append, timesAll_sum, ih]; exact (add_mul _ _ _).symm
theorem sci_val (m e : Nat) : (Ops.sci m true e : R) = Ops.nat m * places e := by
  induction e with
  | zero => rw [sci_zero]; exact (mul_one _).symm
  | succ e ih => rw [sci_succ, ih, mul_assoc]; rfl

theorem raise_val (n : Nat) (t : T) : val ρ (raise n t) = val ρ t := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [← ih]
    show Ops.nat (tenfold t.count n * 10) * (places (t.places + n) * tenth * vars ρ t.vars) =
      Ops.nat (tenfold t.count n) * (places (t.places + n) * vars ρ t.vars)
    rw [nat_mul, mul_assoc, mul_comm (places _) tenth, mul_assoc tenth, ← mul_assoc (Ops.nat 10),
      show (Ops.nat 10 : R) * tenth = 1 from ten_tenth, one_mul]
theorem level_sum (d : Nat) (ts : List T) : sum ρ (level d ts) = sum ρ ts := by
  induction ts with
  | nil => rfl
  | cons t rest ih => show val ρ (raise _ t) + sum ρ (level d rest) = _; rw [raise_val, ih]; rfl
theorem sameVars_eq {a b : List Nat} (h : sameVars a b = true) : a = b := by
  induction a generalizing b with
  | nil => cases b with
    | nil => rfl
    | cons j b => exact Bool.noConfusion h
  | cons i a ih => cases b with
    | nil => exact Bool.noConfusion h
    | cons j b =>
      unfold sameVars at h
      cases k : Nat.beq i j with
      | false => rw [k] at h; exact Bool.noConfusion h
      | true => rw [k] at h; rw [Nat.eq_of_beq_eq_true k, ih h]
theorem alike_eq {t s : T} (h : alike t s = true) : t.places = s.places ∧ t.vars = s.vars := by
  unfold alike at h
  cases k : Nat.beq t.places s.places with
  | false => rw [k] at h; exact Bool.noConfusion h
  | true => rw [k] at h; exact ⟨Nat.eq_of_beq_eq_true k, sameVars_eq h⟩
theorem equal_sum (a b : List T) (h : equal a b = true) : sum ρ a = sum ρ b := by
  induction a generalizing b with
  | nil => cases b with
    | nil => rfl
    | cons s b => exact Bool.noConfusion h
  | cons t a ih => cases b with
    | nil => exact Bool.noConfusion h
    | cons s b =>
      unfold equal at h
      cases k : Nat.beq t.count s.count with
      | false => rw [k] at h; exact Bool.noConfusion h
      | true => cases m : alike t s with
        | false => rw [k, m] at h; exact Bool.noConfusion h
        | true =>
          rw [k, m] at h
          show Ops.nat t.count * (places t.places * vars ρ t.vars) + sum ρ a = Ops.nat s.count * (places s.places * vars ρ s.vars) + sum ρ b
          rw [Nat.eq_of_beq_eq_true k, (alike_eq m).1, (alike_eq m).2, ih b h]
theorem insert_sum (t : T) (ts : List T) : sum ρ (insert t ts) = val ρ t + sum ρ ts := by
  induction ts with
  | nil => rfl
  | cons s rest ih =>
    unfold insert
    cases h : alike t s with
    | true =>
      show Ops.nat (t.count + s.count) * (places s.places * vars ρ s.vars) + sum ρ rest = _
      rw [nat_add, add_mul, add_assoc]
      show _ = Ops.nat t.count * (places t.places * vars ρ t.vars) + (Ops.nat s.count * (places s.places * vars ρ s.vars) + sum ρ rest)
      rw [(alike_eq h).1, (alike_eq h).2]
    | false =>
      show sum ρ (cond (before t.vars s.vars) (t :: s :: rest) (s :: insert t rest)) = _
      cases before t.vars s.vars with
      | true => rfl
      | false => show val ρ s + sum ρ (insert t rest) = _; rw [ih]; exact add_left _ _ _
theorem sort_sum (ts : List T) : sum ρ (sort ts) = sum ρ ts := by
  induction ts with
  | nil => rfl
  | cons t rest ih =>
    unfold sort
    cases h : Nat.beq t.count 0 with
    | true =>
      show sum ρ (sort rest) = Ops.nat t.count * _ + sum ρ rest
      rw [ih, Nat.eq_of_beq_eq_true h, show (Ops.nat 0 : R) = 0 from rfl, zero_mul, zero_add]
    | false => show sum ρ (insert t (sort rest)) = _; rw [insert_sum, ih]; rfl

theorem canon_sum (d : Nat) (ts : List T) : sum ρ (canon d ts) = sum ρ ts := (sort_sum ρ _).trans (level_sum ρ d ts)

/-- `x` is what `plus` adds up to less what `minus` does. The tactic writes both lists out at every step, so a kernel
    only ever computes with small literals. -/
def Is (x : R) (plus minus : List T) : Prop := x + sum ρ minus = sum ρ plus

variable {ρ}
variable {x y : R} {p n p' n' P N : List T}
theorem is_var (i : Nat) : Is ρ (ρ i) [⟨1, 0, [i]⟩] [] := by
  show ρ i + 0 = Ops.nat 1 * (1 * (ρ i * 1)) + 0
  rw [mul_one, one_mul, show (Ops.nat 1 : R) = 1 from rfl, one_mul]
theorem is_nat (k : Nat) : Is ρ (Ops.nat k) [⟨k, 0, []⟩] [] := by
  show Ops.nat k + 0 = Ops.nat k * (1 * 1) + 0; rw [mul_one, mul_one]
theorem is_sci (m e : Nat) : Is ρ (Ops.sci m true e) [⟨m, e, []⟩] [] := by
  show Ops.sci m true e + 0 = Ops.nat m * (places e * 1) + 0; rw [mul_one, sci_val]
theorem is_neg (h : Is ρ x p n) : Is ρ (-x) n p := by
  unfold Is at *; rw [← h, ← add_assoc, neg_add, zero_add]
theorem is_add (h : Is ρ x p n) (k : Is ρ y p' n') (hp : sort (p ++ p') = P) (hn : sort (n ++ n') = N) : Is ρ (x + y) P N := by
  unfold Is at *; rw [← hp, ← hn, sort_sum, sort_sum, sum_append, sum_append, add_swap, h, k]
theorem is_sub (h : Is ρ x p n) (k : Is ρ y p' n') (hp : sort (p ++ n') = P) (hn : sort (n ++ p') = N) : Is ρ (x - y) P N := by
  rw [sub_eq]; exact is_add h (is_neg k) hp hn
theorem is_mul (h : Is ρ x p n) (k : Is ρ y p' n') (hp : sort (product p p' ++ product n n') = P)
    (hn : sort (product p n' ++ product n p') = N) : Is ρ (x * y) P N := by
  unfold Is at *
  rw [← hp, ← hn, sort_sum, sort_sum, sum_append, sum_append, product_sum, product_sum, product_sum, product_sum, ← h, ← k]
  generalize sum ρ n = u; generalize sum ρ n' = v
  rw [add_mul, add_mul, mul_add, mul_add]
  rw [add_comm ((x * y + x * v) + (u * y + u * v)) (u * v), ← add_assoc (u * v), add_comm (u * v) (x * y + x * v),
    add_assoc (x * y) (x * v) (u * v), add_assoc (x * y)]
theorem is_same (h : Is ρ x p n) (k : Is ρ y p' n') (d : Nat)
    (e : equal (canon d (p ++ n')) (canon d (p' ++ n)) = true) : x = y := by
  have s := equal_sum ρ _ _ e
  unfold Is at *
  rw [canon_sum, canon_sum, sum_append, sum_append, ← h, ← k] at s
  apply add_cancel (c := sum ρ n + sum ρ n')
  rw [← add_assoc, s, add_assoc, add_comm (sum ρ n')]
end meaning
end Solve

open Lean Meta in
/-- An expression's terms and the proof that it `Is` them; anything that is not ring arithmetic is a variable. -/
partial def read (type ρ : Expr) (seen : IO.Ref (Array Expr)) (e : Expr) : MetaM (Expr × List Solve.T × List Solve.T) := do
  let e ← instantiateMVars e
  let quoted (ts : List Solve.T) : MetaM Expr := mkListLit (mkConst ``Solve.T)
    (ts.map fun t => mkApp3 (mkConst ``Solve.T.mk) (mkRawNatLit t.count) (mkRawNatLit t.places)
      (t.vars.foldr (fun i l => mkApp3 (mkConst ``List.cons [levelZero]) (mkConst ``Nat) (mkRawNatLit i) l)
        (mkApp (mkConst ``List.nil [levelZero]) (mkConst ``Nat))))
  let joined (lemma : Name) (h k : Expr) (P N : List Solve.T) := do
    let P' ← quoted P
    let N' ← quoted N
    return (← mkAppM lemma #[h, k, ← mkEqRefl P', ← mkEqRefl N'], P, N)
  let two (lemma : Name) (a b : Expr) (terms : _ → _ → _ → _ → List Solve.T × List Solve.T) := do
    let (h, p, n) ← read type ρ seen a
    let (k, p', n') ← read type ρ seen b
    let (P, N) := terms p n p' n'
    joined lemma h k P N
  let one (i : Nat) := do return (← mkAppOptM ``Solve.is_var #[type, none, ρ, mkRawNatLit i], [⟨1, 0, [i]⟩], [])
  let atom := do
    let known ← seen.get
    for i in [0:known.size] do
      if ← isDefEq known[i]! e then return ← one i
    seen.set (known.push e)
    one known.size
  match e.consumeMData.getAppFnArgs with
  | (``HAdd.hAdd, #[_, _, _, _, a, b]) => two ``Solve.is_add a b fun p n p' n' => (Solve.sort (p ++ p'), Solve.sort (n ++ n'))
  | (``HSub.hSub, #[_, _, _, _, a, b]) => two ``Solve.is_sub a b fun p n p' n' => (Solve.sort (p ++ n'), Solve.sort (n ++ p'))
  | (``HMul.hMul, #[_, _, _, _, a, b]) => two ``Solve.is_mul a b fun p n p' n' =>
      (Solve.sort (Solve.product p p' ++ Solve.product n n'), Solve.sort (Solve.product p n' ++ Solve.product n p'))
  | (``Neg.neg, #[_, _, a]) =>
    let (h, p, n) ← read type ρ seen a
    return (← mkAppM ``Solve.is_neg #[h], n, p)
  | (``OfNat.ofNat, #[_, k, _]) =>
    let some k ← getNatValue? k | atom
    return (← mkAppOptM ``Solve.is_nat #[type, none, ρ, mkRawNatLit k], [⟨k, 0, []⟩], [])
  | (``OfScientific.ofScientific, #[_, _, m, _, x]) =>
    let some m ← getNatValue? m | atom
    let some x ← getNatValue? x | atom
    return (← mkAppOptM ``Solve.is_sci #[type, none, ρ, mkRawNatLit m, mkRawNatLit x], [⟨m, x, []⟩], [])
  | _ => atom

open Lean Elab Tactic Meta in
elab "ring" : tactic => withMainContext do
  let goal ← getMainGoal
  let some (type, a, b) := (← whnfR (← instantiateMVars (← goal.getType))).eq? | throwError "ring: not an equality"
  let seen ← IO.mkRef #[]
  let proof ← withLocalDeclD `ρ (← mkArrow (mkConst ``Nat) type) fun ρ => do
    let (h, p, n) ← read type ρ seen a
    let (k, p', n') ← read type ρ seen b
    let d := Solve.larger (Solve.deepest (p ++ n')) (Solve.deepest (p' ++ n))
    unless Solve.equal (Solve.canon d (p ++ n')) (Solve.canon d (p' ++ n)) do throwError "ring: the two sides differ"
    mkLambdaFVars #[ρ] (← mkAppM ``Solve.is_same #[h, k, mkRawNatLit d, ← mkEqRefl (mkConst ``Bool.true)])
  let zero ← mkAppOptM ``OfNat.ofNat #[type, mkRawNatLit 0, none]
  let list ← mkListLit type (← seen.get).toList
  let ρ ← withLocalDeclD `i (mkConst ``Nat) fun i => do mkLambdaFVars #[i] (← mkAppM ``Solve.nth #[zero, list, i])
  goal.assign (← mkExpectedTypeHint (mkApp proof ρ) (← goal.getType))
end Exact

section check
open Exact
variable {R : Type} [Field R]
theorem ring_check_decimal (x y : R) : (x + y) * (x - y) + 0.5 * y * y * 2 = x * x := by ring
theorem ring_check_literal (x : R) : 1 - 2 * (0.5 - x * 0.25) = x * 0.5 := by ring
end check
#print axioms ring_check_decimal
#print axioms ring_check_literal
