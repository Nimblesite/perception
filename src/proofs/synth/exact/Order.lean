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
end Exact
