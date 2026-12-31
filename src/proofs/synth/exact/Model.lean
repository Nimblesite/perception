import Exact
/- The laws of `Field` have a model, the rational numbers, so no theorem here rests on laws that contradict each other. -/
namespace Exact.Model
def power : Nat → Rat
  | 0 => 1
  | e + 1 => power e * (10 : Rat)⁻¹
instance rational : Ops Rat where
  add a b := a + b
  sub a b := a - b
  mul a b := a * b
  div a b := a / b
  neg a := -a
  pow a _ := a
  nat n := (n : Rat)
  sci m s e := if s then (m : Rat) * power e else (m : Rat)
  le a b := a ≤ b
  lt a b := a < b
  decLe a b := inferInstanceAs (Decidable (a ≤ b))
  decLt a b := inferInstanceAs (Decidable (a < b))
  beq a b := decide (a = b)
  sqrt a := a
  exp a := a
  log a := a
  sin a := a
  cos a := a
  tan a := a
  floor a := a
  ceil a := a
  abs a := if 0 ≤ a then a else -a
  log2 a := a
  log10 a := a
  atan2 a _ := a
instance : Field Rat where
  add_comm := Rat.add_comm
  add_assoc := Rat.add_assoc
  zero_add := Rat.zero_add
  neg_add := Rat.neg_add_cancel
  sub_eq := Rat.sub_eq_add_neg
  mul_comm := Rat.mul_comm
  mul_assoc := Rat.mul_assoc
  one_mul := Rat.one_mul
  mul_add := Rat.mul_add
  nat_add := Rat.natCast_add
  nat_mul := Rat.natCast_mul
  tenth := (10 : Rat)⁻¹
  ten_tenth := Rat.mul_inv_cancel 10 (by decide)
  sci_zero m := Rat.mul_one (m : Rat)
  sci_succ m e := (Rat.mul_assoc (m : Rat) (power e) (10 : Rat)⁻¹).symm
  inv a := a⁻¹
  mul_inv := Rat.mul_inv_cancel
  div_eq := Rat.div_def
  le_refl _ := Rat.le_refl
  le_trans _ _ _ := Rat.le_trans
  le_antisymm _ _ := Rat.le_antisymm
  le_total _ _ := Rat.le_total
  lt_of_not_le _ _ := Rat.not_le.mp
  not_le_of_lt _ _ := Rat.not_le.mpr
  add_le_add _ _ _ := Rat.add_le_add_right.mpr
  mul_nonneg _ _ := Rat.mul_nonneg
  zero_le_one := (by decide : (0 : Rat) ≤ 1)
  zero_ne_one := (by decide : (0 : Rat) ≠ 1)
  beq_iff _ _ := decide_eq_true_iff
  abs_nonneg_eq _ h := if_pos h
  abs_neg_eq a h := by
    show (if 0 ≤ a then a else -a) = -a
    split
    · next k => rw [Rat.le_antisymm h k]; rfl
    · rfl
end Exact.Model
