import Order
import Formula_onset_shares
/- The lead of one envelope over another, src/synth/src/onset_shares.lean. No paper: the statement is what the module
   promises, an amount from 0 to 1 that scales a gain in decibels. -/
open Field Exact
namespace Exact.synth.OnsetShares
variable {R : Type} [Field R]
private theorem small_pos : (0 : R) < 0.000001 := lt_of_le_ne (by
  rw [show (0.000001 : R) = 0.001 * 0.001 by ring]; exact square_nonneg _) (fun e => zero_ne_one (R := R) (by
  rw [show (1 : R) = 1000000 * 0.000001 by ring, ← e]; ring))

/-- [SYNTH-MODULES-ONSETSHARES] [SYNTH-MODULES-TRANSIENTSHAPERS] For levels that are not negative, the lead is from 0 up
    to but not including 1, is 0 when there is none, and is otherwise the difference as a share of the leading level. -/
theorem leadIsShare (one other : R) (h : 0 ≤ one) (k : 0 ≤ other) :
    0 ≤ lead one other ∧ lead one other < 1 ∧ (one ≤ other → lead one other = 0) ∧
    (other < one → lead one other * (one + 0.000001) = one - other) := by
  have p : 0 < one + 0.000001 := by rw [show one + 0.000001 = 0.000001 + one by ring]; exact add_pos small_pos h
  have whole : (one - other) / (one + 0.000001) * (one + 0.000001) = one - other := div_mul (ne_of_lt p)
  have i := inv_pos p
  rw [show lead one other = if 0 ≤ (one - other) / (one + 0.000001) then (one - other) / (one + 0.000001) else 0 from rfl]
  by_cases up : 0 ≤ (one - other) / (one + 0.000001)
  · rw [if_pos up]
    refine ⟨up, ?_, ?_, fun _ => whole⟩
    · rw [div_eq]
      refine lt_by (mul_pos (add_pos small_pos k) i) ?_
      rw [show (1 : R) = (one + 0.000001) * inv (one + 0.000001) from (mul_inv _ (ne_of_lt p)).symm]; ring
    · intro e
      have : 0 ≤ (other - one) * inv (one + 0.000001) := mul_nonneg _ _ (sub_nonneg e) (le_of_lt i)
      exact le_antisymm _ _ (le_by this (by rw [div_eq]; ring)) up
  · rw [if_neg up]
    refine ⟨le_refl 0, lt_of_le_ne zero_le_one zero_ne_one, fun _ => rfl, fun e => ?_⟩
    exact absurd (by rw [div_eq]; exact le_of_lt (mul_pos (sub_pos e) i)) up
end Exact.synth.OnsetShares
