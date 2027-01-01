import Order
import Formula_kernel_windows
/- The window of src/synth/src/kernel_windows.lean. Source: Harris, On the Use of Windows for Harmonic Analysis with the
   DFT, 1978 (https://doi.org/10.1109/PROC.1978.10837): the Hanning window, a raised cosine. -/
open Field Elementary Exact
namespace Exact.synth.KernelWindows
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-KERNELWINDOWS] [SYNTH-MODULES-LINEARPHASEEQS] The window is the same on both sides of the middle, which a
    linear phase needs, is 1 in the middle, and is the square `cos² (π away / 2 half)`, so it never goes below 0. -/
theorem symmetric (away half : R) (h : half ≠ 0) :
    hann (-away) half = hann away half ∧ hann 0 half = 1 ∧
    hann away half = cos (3.141592653589793 * away / (2 * half)) * cos (3.141592653589793 * away / (2 * half)) := by
  have two : 3.141592653589793 * away / half = 3.141592653589793 * away / (2 * half) + 3.141592653589793 * away / (2 * half) := by
    refine div_of h ?_
    rw [show (3.141592653589793 * away / (2 * half) + 3.141592653589793 * away / (2 * half)) * half = 3.141592653589793 * away / (2 * half) * (2 * half) by ring]
    exact div_mul (mul_ne (ne_of_lt two_pos) h)
  refine ⟨?_, ?_, ?_⟩
  · unfold hann
    rw [show 3.141592653589793 * -away / half = -(3.141592653589793 * away / half) by rw [div_eq, div_eq]; ring, cos_neg]
  · unfold hann
    rw [show 3.141592653589793 * (0 : R) / half = 0 from div_of h (by ring), cos_zero]; ring
  · unfold hann
    rw [two, cos_add]
    have u := sin_sq_add_cos_sq (3.141592653589793 * away / (2 * half))
    generalize sin (3.141592653589793 * away / (2 * half)) = s at u ⊢
    generalize cos (3.141592653589793 * away / (2 * half)) = c at u ⊢
    rw [show 0.5 + 0.5 * (c * c - s * s) = 0.5 * (1 - (s * s + c * c)) + c * c by ring, u]; ring
end Exact.synth.KernelWindows
