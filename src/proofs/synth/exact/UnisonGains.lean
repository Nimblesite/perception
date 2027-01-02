import Order
import Formula_unison_gains
/- The gains of a unison's voices, src/synth/src/unison_gains.lean. The identity behind the pan is sin² + cos² = 1. -/
open Field Elementary Exact
namespace Exact.synth.UnisonGains
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-UNISONGAINS] [SYNTH-MODULES-SUPEROSCILLATORS] Equal power: wherever a voice is panned, its two gains carry the power of its level. -/
theorem equalPower (pan g : R) : left pan g * left pan g + right pan g * right pan g = g * g := by
  unfold left right
  generalize (pan + 1) * 0.7853981633974483 = a
  rw [show cos a * g * (cos a * g) + sin a * g * (sin a * g) = (sin a * sin a + cos a * cos a) * (g * g) by ring, sin_sq_add_cos_sq]
  ring

/-- [SYNTH-MODULES-UNISONGAINS] [SYNTH-MODULES-SUPEROSCILLATORS] `voices` voices of this level carry the power of one voice at full level. -/
theorem unitPower (voices : R) (h : 0 < voices) : voices * (level voices * level voices) = 1 ∧ 0 ≤ level voices := by
  have s := sqrt_sq voices (le_of_lt h)
  have n : sqrt voices ≠ 0 := fun e => ne_of_lt h (by rw [← s, e]; ring)
  have p : 0 < sqrt voices := lt_of_le_ne (sqrt_nonneg voices) (fun e => n e.symm)
  have u := mul_inv (sqrt voices) n
  unfold level
  rw [div_eq]
  refine ⟨?_, by rw [one_mul]; exact le_of_lt (inv_pos p)⟩
  generalize inv (sqrt voices) = i at u
  rw [show voices * (1 * i * (1 * i)) = sqrt voices * sqrt voices * (i * i) by rw [s]; ring,
    show sqrt voices * sqrt voices * (i * i) = (sqrt voices * i) * (sqrt voices * i) by ring, u]; ring
end Exact.synth.UnisonGains
