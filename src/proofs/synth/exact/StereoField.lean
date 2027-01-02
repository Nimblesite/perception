import Order
import Formula_stereo_field
/- The Mid/Side pair of src/synth/src/stereo_field.lean. Source: Blumlein, British patent 394325, 1933. -/
open Field Exact
namespace Exact.synth.StereoField
variable {R : Type} [Field R] (l r m s w : R)

/-- [SYNTH-MODULES-STEREOEQS] [SYNTH-MODULES-STEREOFIELD] [SYNTH-MODULES-CHANNELS] [SYNTH-MODULES-STEREOIMAGERS] At width 1 the pair comes back as
    it was. -/
theorem rebuilt : left (mid l r) (side l r) 1 = l ∧ right (mid l r) (side l r) 1 = r := by
  unfold left right mid side; exact ⟨by ring, by ring⟩

/-- [SYNTH-MODULES-STEREOEQS] [SYNTH-MODULES-STEREOFIELD] [SYNTH-MODULES-CHANNELS] [SYNTH-MODULES-STEREOIMAGERS] Width scales the side alone, so
    width 0 is mono; the middle, which is all a mono listener hears, never changes. -/
theorem widthMovesSideOnly : mid (left m s w) (right m s w) = m ∧ side (left m s w) (right m s w) = w * s := by
  unfold left right mid side; exact ⟨by ring, by ring⟩

/-- [SYNTH-MODULES-STEREOFIELD] [SYNTH-MODULES-CHANNELS] [SYNTH-MODULES-STEREOIMAGERS] The pair's power is twice the
    middle's and the widened side's. -/
theorem power : left m s w * left m s w + right m s w * right m s w = 2 * (m * m + w * s * (w * s)) := by
  unfold left right; ring
end Exact.synth.StereoField
