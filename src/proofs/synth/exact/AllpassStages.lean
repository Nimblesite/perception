import Order
import Formula_allpass_stages
/- The all-pass sections of src/synth/src/allpass_stages.lean. Source: Regalia, Mitra and Vaidyanathan, 1988: an
   all-pass section is lossless, so what it stores and gives out equals what it stored and took in. -/
open Field Exact
namespace Exact.synth.AllpassStages
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-ALLPASSSTAGES] [SYNTH-MODULES-ALLPASSES] [SYNTH-MODULES-BLOCKKERNELS] A first-order all-pass section. Lossless: it holds `before - c · output`, and the energy out and the new store equal
    the energy in and the old store at every sample, so no frequency gains or loses level. A steady input passes
    unchanged, and one that alternates in sign, at half the rate, comes out turned over. A coefficient of zero delays by exactly one sample. -/
theorem firstAllpass (c x before output : R) :
    (let y := first c x before output
     let held := before - c * output
     let next := x - c * y
     (1 - c * c) * (y * y) + next * next = (1 - c * c) * (x * x) + held * held) ∧
    first c x x x = x ∧ first c x (-x) x = -x ∧ first 0 x before output = before := by
  dsimp only; unfold first; exact ⟨by ring, by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-ALLPASSSTAGES] Lossless in steps of two samples. The section holds `before + c · output` for each of its two interleaved halves. -/
theorem secondLossless (c x before output : R) :
    let y := second c x before output
    let held := before + c * output
    let next := x + c * y
    (1 - c * c) * (y * y) + next * next = (1 - c * c) * (x * x) + held * held := by
  dsimp only; unfold second; ring

/-- [SYNTH-MODULES-ALLPASSSTAGES] The bilinear map: the coefficient `c` of a warped frequency `t` solves `1 + c = t (1 - c)`, and it lies strictly
    between -1 and 1 for every positive frequency, so the pole is inside the circle and the section is stable. -/
theorem coefficientStable (t : R) (h : 0 < t) :
    1 + coefficient t = t * (1 - coefficient t) ∧ -1 < coefficient t ∧ coefficient t < 1 := by
  have p : 0 < t + 1 := add_pos h zero_le_one
  have unit := mul_inv (t + 1) (ne_of_lt p)
  have back : coefficient t = 1 - 2 * inv (t + 1) := by
    unfold coefficient
    apply div_of (ne_of_lt p)
    rw [show (1 - 2 * inv (t + 1)) * (t + 1) = (t + 1) - 2 * ((t + 1) * inv (t + 1)) by ring, unit]; ring
  refine ⟨?_, ?_, ?_⟩
  · rw [back, show 1 + (1 - 2 * inv (t + 1)) = 2 * ((t + 1) * inv (t + 1)) - 2 * inv (t + 1) by rw [unit]; ring]; ring
  · apply lt_by (mul_pos two_pos (mul_pos h (inv_pos p)))
    rw [back, show 2 * (t * inv (t + 1)) = 2 * ((t + 1) * inv (t + 1)) - 2 * inv (t + 1) by ring, unit]; ring
  · rw [back]; exact lt_by (mul_pos two_pos (inv_pos p)) (by ring)
end Exact.synth.AllpassStages
