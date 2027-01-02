/- [SYNTH-DSP-PROOFS-GENERATED] Exact arithmetic for the formulas Perception ships.

   A formula is written once, in a `.lean` file among the synth's sources, and the compiler generates the Osprey
   that runs from it (`osprey math`). Lean's `Float` is opaque, so nothing about its arithmetic can be proved. The
   proof build therefore reads the same text a second time over any type with these operations, and checks by `rfl`
   that the reading at `Float` is the shipped definition itself. The theorems then hold for every ordered field with
   these laws, the real numbers among them. They say nothing about rounding. -/

/-- The operations a formula may use. `Float` has them all. -/
class Ops (R : Type) where
  add : R → R → R
  sub : R → R → R
  mul : R → R → R
  div : R → R → R
  neg : R → R
  pow : R → R → R
  nat : Nat → R
  sci : Nat → Bool → Nat → R
  le : R → R → Prop
  lt : R → R → Prop
  decLe : ∀ a b, Decidable (le a b)
  decLt : ∀ a b, Decidable (lt a b)
  beq : R → R → Bool
  sqrt : R → R
  exp : R → R
  log : R → R
  sin : R → R
  cos : R → R
  tan : R → R
  floor : R → R
  ceil : R → R
  abs : R → R
  log2 : R → R
  log10 : R → R
  atan2 : R → R → R

namespace Exact
variable {R : Type} [Ops R]
instance : Add R := ⟨Ops.add⟩
instance : Sub R := ⟨Ops.sub⟩
instance : Mul R := ⟨Ops.mul⟩
instance : Div R := ⟨Ops.div⟩
instance : Neg R := ⟨Ops.neg⟩
instance : HPow R R R := ⟨Ops.pow⟩
instance : LE R := ⟨Ops.le⟩
instance : LT R := ⟨Ops.lt⟩
instance : BEq R := ⟨Ops.beq⟩
instance (n : Nat) : OfNat R n := ⟨Ops.nat n⟩
instance : OfScientific R := ⟨Ops.sci⟩
instance (a b : R) : Decidable (a ≤ b) := Ops.decLe a b
instance (a b : R) : Decidable (a < b) := Ops.decLt a b
instance : Max R := ⟨fun a b => if a ≤ b then b else a⟩
instance : Min R := ⟨fun a b => if a ≤ b then a else b⟩
def sqrt (x : R) : R := Ops.sqrt x
def exp (x : R) : R := Ops.exp x
def log (x : R) : R := Ops.log x
def sin (x : R) : R := Ops.sin x
def cos (x : R) : R := Ops.cos x
def tan (x : R) : R := Ops.tan x
def floor (x : R) : R := Ops.floor x
def ceil (x : R) : R := Ops.ceil x
def abs (x : R) : R := Ops.abs x
def log2 (x : R) : R := Ops.log2 x
def log10 (x : R) : R := Ops.log10 x
def atan2 (y x : R) : R := Ops.atan2 y x
end Exact

/-- The machine's own operations: what the shipped code runs. -/
instance machine : Ops Float where
  add a b := a + b
  sub a b := a - b
  mul a b := a * b
  div a b := a / b
  neg a := -a
  pow a b := a ^ b
  nat n := OfNat.ofNat n
  sci m s e := OfScientific.ofScientific m s e
  le a b := a ≤ b
  lt a b := a < b
  decLe a b := inferInstanceAs (Decidable (a ≤ b))
  decLt a b := inferInstanceAs (Decidable (a < b))
  beq a b := a == b
  sqrt := Float.sqrt
  exp := Float.exp
  log := Float.log
  sin := Float.sin
  cos := Float.cos
  tan := Float.tan
  floor := Float.floor
  ceil := Float.ceil
  abs := Float.abs
  log2 := Float.log2
  log10 := Float.log10
  atan2 := Float.atan2

/-- 64-bit whole numbers, for a formula file written on `Int64`. Such a file only adds, subtracts, multiplies and
    compares, and `formula.py` refuses `/` and `%`. The operations it cannot use answer 0. As rounding is for `Float`,
    wrapping past 64 bits is outside the theorems. -/
instance words : Ops Int64 where
  add a b := a + b
  sub a b := a - b
  mul a b := a * b
  div _ _ := 0
  neg a := -a
  pow _ _ := 0
  nat n := OfNat.ofNat n
  sci _ _ _ := 0
  le a b := a ≤ b
  lt a b := a < b
  decLe a b := inferInstanceAs (Decidable (a ≤ b))
  decLt a b := inferInstanceAs (Decidable (a < b))
  beq a b := a == b
  sqrt _ := 0
  exp _ := 0
  log _ := 0
  sin _ := 0
  cos _ := 0
  tan _ := 0
  floor _ := 0
  ceil _ := 0
  abs _ := 0
  log2 _ := 0
  log10 _ := 0
  atan2 _ _ := 0

/-- The laws of an ordered field, as the real numbers have them. `tenth` gives decimal literals their value. -/
class Field (R : Type) extends Ops R where
  add_comm : ∀ a b : R, a + b = b + a
  add_assoc : ∀ a b c : R, a + b + c = a + (b + c)
  zero_add : ∀ a : R, (0 : R) + a = a
  neg_add : ∀ a : R, -a + a = 0
  sub_eq : ∀ a b : R, a - b = a + -b
  mul_comm : ∀ a b : R, a * b = b * a
  mul_assoc : ∀ a b c : R, a * b * c = a * (b * c)
  one_mul : ∀ a : R, (1 : R) * a = a
  mul_add : ∀ a b c : R, a * (b + c) = a * b + a * c
  nat_add : ∀ m n : Nat, (Ops.nat (m + n) : R) = Ops.nat m + Ops.nat n
  nat_mul : ∀ m n : Nat, (Ops.nat (m * n) : R) = Ops.nat m * Ops.nat n
  tenth : R
  ten_tenth : (10 : R) * tenth = 1
  sci_zero : ∀ m : Nat, (Ops.sci m true 0 : R) = Ops.nat m
  sci_succ : ∀ m e : Nat, (Ops.sci m true (e + 1) : R) = Ops.sci m true e * tenth
  inv : R → R
  mul_inv : ∀ a : R, a ≠ 0 → a * inv a = 1
  div_eq : ∀ a b : R, a / b = a * inv b
  le_refl : ∀ a : R, a ≤ a
  le_trans : ∀ a b c : R, a ≤ b → b ≤ c → a ≤ c
  le_antisymm : ∀ a b : R, a ≤ b → b ≤ a → a = b
  le_total : ∀ a b : R, a ≤ b ∨ b ≤ a
  lt_of_not_le : ∀ a b : R, ¬ a ≤ b → b < a
  not_le_of_lt : ∀ a b : R, a < b → ¬ b ≤ a
  add_le_add : ∀ a b c : R, a ≤ b → a + c ≤ b + c
  mul_nonneg : ∀ a b : R, 0 ≤ a → 0 ≤ b → 0 ≤ a * b
  zero_le_one : (0 : R) ≤ 1
  zero_ne_one : (0 : R) ≠ 1
  beq_iff : ∀ a b : R, (a == b) = true ↔ a = b
  abs_nonneg_eq : ∀ a : R, 0 ≤ a → Exact.abs a = a
  abs_neg_eq : ∀ a : R, a ≤ 0 → Exact.abs a = -a

/-- What the elementary functions are known to satisfy over the reals. -/
class Elementary (R : Type) extends Field R where
  exp_add : ∀ a b : R, Exact.exp (a + b) = Exact.exp a * Exact.exp b
  exp_zero : Exact.exp (0 : R) = 1
  exp_mono : ∀ a b : R, a ≤ b → Exact.exp a ≤ Exact.exp b
  exp_pos : ∀ a : R, 0 < Exact.exp a
  log_exp : ∀ a : R, Exact.log (Exact.exp a) = a
  exp_log : ∀ a : R, 0 < a → Exact.exp (Exact.log a) = a
  pow_eq : ∀ a b : R, 0 < a → a ^ b = Exact.exp (b * Exact.log a)
  sin_sq_add_cos_sq : ∀ a : R, Exact.sin a * Exact.sin a + Exact.cos a * Exact.cos a = 1
  sin_add : ∀ a b : R, Exact.sin (a + b) = Exact.sin a * Exact.cos b + Exact.cos a * Exact.sin b
  cos_add : ∀ a b : R, Exact.cos (a + b) = Exact.cos a * Exact.cos b - Exact.sin a * Exact.sin b
  sin_neg : ∀ a : R, Exact.sin (-a) = -Exact.sin a
  cos_neg : ∀ a : R, Exact.cos (-a) = Exact.cos a
  sin_zero : Exact.sin (0 : R) = 0
  cos_zero : Exact.cos (0 : R) = 1
  tan_eq : ∀ a : R, Exact.tan a = Exact.sin a / Exact.cos a
  sqrt_nonneg : ∀ a : R, 0 ≤ Exact.sqrt a
  sqrt_sq : ∀ a : R, 0 ≤ a → Exact.sqrt a * Exact.sqrt a = a
  floor_le : ∀ a : R, Exact.floor a ≤ a
  lt_floor_add_one : ∀ a : R, a < Exact.floor a + 1
