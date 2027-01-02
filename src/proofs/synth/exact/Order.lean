import Ring
/- Steps for inequalities. Each is proved from the laws in Exact.lean; none is a result about Perception. -/
open Field

namespace Exact
variable {R : Type} [Field R]
theorem sub_nonneg {a b : R} (h : a ≤ b) : 0 ≤ b - a := by
  have k := add_le_add a b (-a) h
  rw [add_neg] at k; rw [sub_eq]; exact k
theorem of_sub {a b : R} (h : 0 ≤ b - a) : a ≤ b := by
  have k := add_le_add 0 (b - a) a h
  rw [zero_add, show b - a + a = b by ring] at k; exact k
/-- `a ≤ b` because `b - a` is `d`, which is not negative. -/
theorem le_by {a b d : R} (h : 0 ≤ d) (e : b - a = d) : a ≤ b := of_sub (e.symm ▸ h)
theorem add_nonneg {a b : R} (ha : 0 ≤ a) (hb : 0 ≤ b) : 0 ≤ a + b := by
  have k := add_le_add 0 a b ha
  rw [zero_add] at k; exact le_trans _ _ _ hb k
theorem le_of_lt {a b : R} (h : a < b) : a ≤ b := (le_total a b).elim id (fun k => absurd k (not_le_of_lt a b h))
theorem le_of_not_lt {a b : R} (h : ¬ a < b) : b ≤ a := by
  by_cases k : b ≤ a
  · exact k
  · exact absurd (lt_of_not_le b a k) h
theorem ne_of_lt {a b : R} (h : a < b) : b ≠ a := fun e => not_le_of_lt a b h (e ▸ le_refl _)
theorem lt_of_le_ne {a b : R} (h : a ≤ b) (n : a ≠ b) : a < b := lt_of_not_le b a (fun k => n (le_antisymm a b h k))
theorem lt_le {a b c : R} (h : a < b) (k : b ≤ c) : a < c := lt_of_not_le c a (fun j => not_le_of_lt a b h (le_trans _ _ _ k j))
theorem le_lt {a b c : R} (h : a ≤ b) (k : b < c) : a < c := lt_of_not_le c a (fun j => not_le_of_lt b c k (le_trans _ _ _ j h))
theorem sub_pos {a b : R} (h : a < b) : 0 < b - a := lt_of_le_ne (sub_nonneg (le_of_lt h)) (fun e => ne_of_lt h (by
  rw [show b = b - a + a by ring, ← e, zero_add]))
theorem of_sub_pos {a b : R} (h : 0 < b - a) : a < b := lt_of_le_ne (of_sub (le_of_lt h)) (fun e => ne_of_lt h (by rw [e]; ring))
theorem lt_by {a b d : R} (h : 0 < d) (e : b - a = d) : a < b := of_sub_pos (e.symm ▸ h)
theorem add_pos {a b : R} (ha : 0 < a) (hb : 0 ≤ b) : 0 < a + b := lt_le ha (le_by hb (by ring))
theorem mul_ne {a b : R} (ha : a ≠ 0) (hb : b ≠ 0) : a * b ≠ 0 := fun e => hb (by
  rw [← one_mul b, ← mul_inv a ha, show a * inv a * b = inv a * (a * b) by ring, e, mul_zero])
theorem mul_pos {a b : R} (ha : 0 < a) (hb : 0 < b) : 0 < a * b :=
  lt_of_le_ne (mul_nonneg _ _ (le_of_lt ha) (le_of_lt hb)) (fun e => mul_ne (ne_of_lt ha) (ne_of_lt hb) e.symm)
theorem one_pos : (0 : R) < 1 := lt_of_le_ne zero_le_one zero_ne_one
theorem square_nonneg (a : R) : 0 ≤ a * a := (le_total 0 a).elim (fun h => mul_nonneg a a h h) (fun h => by
  have k : 0 ≤ -a := le_by (sub_nonneg h) (by ring)
  rw [show a * a = -a * -a by ring]; exact mul_nonneg _ _ k k)
theorem inv_nonneg {a : R} (h : 0 < a) : 0 ≤ inv a := by
  have e : inv a = a * (inv a * inv a) := by
    rw [show a * (inv a * inv a) = a * inv a * inv a by ring, mul_inv a (ne_of_lt h), one_mul]
  rw [e]; exact mul_nonneg _ _ (le_of_lt h) (square_nonneg _)
theorem inv_pos {a : R} (h : 0 < a) : 0 < inv a := lt_of_le_ne (inv_nonneg h) (fun e => zero_ne_one (R := R) (by
  rw [← mul_inv a (ne_of_lt h), ← e, mul_zero]))
theorem div_mul {a b : R} (h : b ≠ 0) : a / b * b = a := by
  rw [div_eq, show a * inv b * b = a * (b * inv b) by ring, mul_inv b h, mul_one]
/-- A quotient is what gives the numerator back. -/
theorem div_of {a b c : R} (h : b ≠ 0) (e : c * b = a) : a / b = c := by
  rw [← e, div_eq, mul_assoc, mul_inv b h, mul_one]
theorem half_nonneg : (0 : R) ≤ 0.5 := by
  rw [show (0.5 : R) = 0.5 * 0.5 + 0.5 * 0.5 by ring]; exact add_nonneg (square_nonneg _) (square_nonneg _)
theorem two_pos : (0 : R) < 2 := by rw [show (2 : R) = 1 + 1 by ring]; exact add_pos one_pos zero_le_one
theorem nat_nonneg : ∀ n : Nat, (0 : R) ≤ Ops.nat n
  | 0 => le_refl 0
  | n + 1 => by rw [nat_add]; exact add_nonneg (nat_nonneg n) zero_le_one
theorem tenth_nonneg : (0 : R) ≤ Field.tenth := by
  have ten_pos : (0 : R) < 10 := by
    rw [show (10 : R) = 1 + 9 by ring]
    exact add_pos one_pos (nat_nonneg 9)
  have e : (Field.tenth : R) = inv (10 : R) := by
    rw [← one_mul (Field.tenth : R), ← mul_inv (10 : R) (ne_of_lt ten_pos),
      show (10 : R) * inv (10 : R) * Field.tenth = inv (10 : R) * ((10 : R) * Field.tenth) by ring, ten_tenth]; ring
  rw [e]; exact inv_nonneg ten_pos
theorem sci_nonneg (m : Nat) : ∀ e : Nat, (0 : R) ≤ Ops.sci m true e
  | 0 => by rw [sci_zero]; exact nat_nonneg m
  | e + 1 => by rw [sci_succ]; exact mul_nonneg _ _ (sci_nonneg m e) tenth_nonneg
theorem abs_nonneg (a : R) : 0 ≤ Exact.abs a := (le_total 0 a).elim
  (fun h => by rw [abs_nonneg_eq a h]; exact h)
  (fun h => by rw [abs_neg_eq a h]; exact le_by (sub_nonneg h) (by ring))
theorem abs_neg (a : R) : Exact.abs (-a) = Exact.abs a := (le_total 0 a).elim
  (fun h => by
    have na : -a ≤ 0 := le_by h (by ring)
    rw [abs_neg_eq (-a) na, abs_nonneg_eq a h]; ring)
  (fun h => by
    have na : 0 ≤ -a := le_by (sub_nonneg h) (by ring)
    rw [abs_nonneg_eq (-a) na, abs_neg_eq a h])
theorem abs_mul_nonneg {c : R} (hc : 0 ≤ c) (a : R) : Exact.abs (c * a) = c * Exact.abs a := (le_total 0 a).elim
  (fun h => by rw [abs_nonneg_eq _ (mul_nonneg _ _ hc h), abs_nonneg_eq a h])
  (fun h => by
    have na : 0 ≤ -a := le_by (sub_nonneg h) (by ring)
    have ca : c * a ≤ 0 := le_by (mul_nonneg _ _ hc na) (by ring)
    rw [abs_neg_eq _ ca, abs_neg_eq a h]; ring)
theorem three_pos : (0 : R) < 3 := by
  rw [show (3 : R) = 2 + 1 by ring]; exact add_pos two_pos zero_le_one
theorem four_pos : (0 : R) < 4 := by
  rw [show (4 : R) = 2 * 2 by ring]; exact mul_pos two_pos two_pos
theorem half_pos : (0 : R) < 0.5 := by
  rw [show (0.5 : R) = inv (2 : R) by
    rw [← one_mul (0.5 : R), ← mul_inv (2 : R) (ne_of_lt two_pos),
      show (2 : R) * inv 2 * 0.5 = inv 2 * (2 * 0.5) by ring, show (2 : R) * 0.5 = 1 by ring]; ring]
  exact inv_pos two_pos
theorem le_max_l (a b : R) : a ≤ max a b := by
  show a ≤ if a ≤ b then b else a
  by_cases h : a ≤ b
  · rw [if_pos h]; exact h
  · rw [if_neg h]; exact le_refl a
theorem le_max_r (a b : R) : b ≤ max a b := by
  show b ≤ if a ≤ b then b else a
  by_cases h : a ≤ b
  · rw [if_pos h]; exact le_refl b
  · rw [if_neg h]; exact le_of_lt (lt_of_not_le _ _ h)
theorem max_le_of {a b c : R} (ha : a ≤ c) (hb : b ≤ c) : max a b ≤ c := by
  show (if a ≤ b then b else a) ≤ c
  by_cases h : a ≤ b
  · rw [if_pos h]; exact hb
  · rw [if_neg h]; exact ha
theorem min_le_l (a b : R) : min a b ≤ a := by
  show (if a ≤ b then a else b) ≤ a
  by_cases h : a ≤ b
  · rw [if_pos h]; exact le_refl a
  · rw [if_neg h]; exact le_of_lt (lt_of_not_le _ _ h)
theorem min_le_r (a b : R) : min a b ≤ b := by
  show (if a ≤ b then a else b) ≤ b
  by_cases h : a ≤ b
  · rw [if_pos h]; exact h
  · rw [if_neg h]; exact le_refl b
theorem le_min_of {a b c : R} (ha : c ≤ a) (hb : c ≤ b) : c ≤ min a b := by
  show c ≤ if a ≤ b then a else b
  by_cases h : a ≤ b
  · rw [if_pos h]; exact ha
  · rw [if_neg h]; exact hb
theorem max_eq_l {a b : R} (h : b ≤ a) : max a b = a := by
  show (if a ≤ b then b else a) = a
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm b a h k
  · rw [if_neg k]
theorem max_eq_r {a b : R} (h : a ≤ b) : max a b = b := by
  show (if a ≤ b then b else a) = b; rw [if_pos h]
theorem min_eq_l {a b : R} (h : a ≤ b) : min a b = a := by
  show (if a ≤ b then a else b) = a; rw [if_pos h]
theorem min_eq_r {a b : R} (h : b ≤ a) : min a b = b := by
  show (if a ≤ b then a else b) = b
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm a b k h
  · rw [if_neg k]
section
variable {E : Type} [Elementary E]
open Elementary
theorem pow_add (a b c : E) (h : 0 < a) : a ^ (b + c) = a ^ b * a ^ c := by
  rw [pow_eq _ _ h, pow_eq _ _ h, pow_eq _ _ h, show (b + c) * Exact.log a = b * Exact.log a + c * Exact.log a by ring, exp_add]
theorem pow_one (a : E) (h : 0 < a) : a ^ (1 : E) = a := by rw [pow_eq _ _ h, show 1 * Exact.log a = Exact.log a by ring, exp_log _ h]
theorem pow_zero (a : E) (h : 0 < a) : a ^ (0 : E) = 1 := by rw [pow_eq _ _ h, show 0 * Exact.log a = 0 by ring, exp_zero]
end
end Exact
