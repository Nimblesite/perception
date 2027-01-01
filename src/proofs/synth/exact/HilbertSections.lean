import Order
import Formula_hilbert_sections
/- The all-pass section of src/synth/src/hilbert_sections.lean. Source: Regalia, Mitra and Vaidyanathan, 1988. -/
open Field Exact
namespace Exact.synth.HilbertSections
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-HILBERTSECTIONS] Lossless in steps of two samples: the section holds `a² y - x`, and the energy out and the new store equal the
    energy in and the old store, so the pair changes phase and never level. -/
theorem sectionLossless (a x older olderOut : R) :
    let y := passed a x older olderOut
    let held := a * a * olderOut - older
    let next := a * a * y - x
    (1 - a * a * (a * a)) * (y * y) + next * next = (1 - a * a * (a * a)) * (x * x) + held * held := by
  dsimp only; unfold passed; ring
end Exact.synth.HilbertSections
