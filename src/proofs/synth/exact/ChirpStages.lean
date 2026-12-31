import Order
import Formula_chirp_stages
/- The one-multiplier all-pass stage of src/synth/src/chirp_stages.lean. Source: Regalia, Mitra and Vaidyanathan, 1988:
   an all-pass section is lossless, so what it stores and gives out equals what it stored and took in. -/
open Field Exact
namespace Exact.synth.ChirpStages
variable {R : Type} [Field R]

/-- Lossless at every sample, for every coefficient: a chain of these delays frequencies differently, which is the
    spring's chirp, and changes the level of none. A steady input passes unchanged. -/
theorem chirpLossless (a x held : R) :
    (1 - a * a) * (passed a x held * passed a x held) + kept a x (passed a x held) * kept a x (passed a x held)
      = (1 - a * a) * (x * x) + held * held ∧
    passed a x (kept a x x) = x := by
  unfold passed kept; exact ⟨by ring, by ring⟩
end Exact.synth.ChirpStages
