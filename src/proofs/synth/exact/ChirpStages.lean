import Order
import Formula_chirp_stages
/- The one-multiplier all-pass stage of src/synth/src/chirp_stages.lean. Source: Regalia, Mitra and Vaidyanathan, 1988:
   an all-pass section is lossless, so what it stores and gives out equals what it stored and took in. -/
open Field Exact
namespace Exact.synth.ChirpStages
variable {R : Type} [Field R]

/-- [SYNTH-MODULES-CHIRPSTAGES] [SYNTH-MODULES-SPRINGREVERBS] Lossless at every sample, for every coefficient: a chain of
    these delays frequencies differently, which is the spring's chirp, and changes the level of none. A steady input
    passes unchanged. -/
theorem chirpLossless (a x held : R) :
    (1 - a * a) * (passed a x held * passed a x held) + kept a x (passed a x held) * kept a x (passed a x held)
      = (1 - a * a) * (x * x) + held * held ∧
    passed a x (kept a x x) = x := by
  unfold passed kept; exact ⟨by ring, by ring⟩

/-- [SYNTH-MODULES-CHIRPSTAGES] [SYNTH-MODULES-DIFFUSERS] The same two formulas around a whole delay line are
    Schroeder's all-pass, `v = x + g d` and `y = d - g v`: lossless at every sample, for every gain.
    Source: Schroeder and Logan, 1961, doi:10.1109/tau.1961.1166351. -/
theorem schroederLossless (g x delayed : R) :
    let v := kept g x delayed
    let y := passed g v delayed
    y * y + (1 - g * g) * (v * v) = x * x + (1 - g * g) * (delayed * delayed) ∧ y = (1 - g * g) * delayed - g * x := by
  dsimp only; unfold passed kept; exact ⟨by ring, by ring⟩
end Exact.synth.ChirpStages
