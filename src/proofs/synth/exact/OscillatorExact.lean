import Order
import Formula_oscillator_exact
/- Exact-arithmetic theorems for src/synth/src/oscillator_exact.lean.
   Source: Puckette, Superposing Signals, §1.6 (detuned copies of one tone); the even spacing is our own design. -/
open Field Exact Elementary
namespace Exact.synth.OscillatorExact
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-OSCILLATOREXACT] [SYNTH-MODULES-SUPEROSCILLATORS]
    The voices of a unison reach from -1 to 1, evenly spaced, and mirror each other around 0. -/
theorem unisonVoicesMirror (k voices : R) (hv : 1 < voices) :
    unisonPosition (voices - 1 - k) voices = -unisonPosition k voices ∧
    unisonPosition 0 voices = -1 ∧
    unisonPosition (voices - 1) voices = 1 ∧
    (unisonPosition (k + 1) voices - unisonPosition k voices) * (voices - 1) = 2 := by
  have hvm1 : voices - 1 ≠ 0 := ne_of_lt (sub_pos hv)
  unfold unisonPosition
  refine ⟨?_, by rw [div_eq]; ring, by rw [div_eq, mul_assoc, mul_inv _ hvm1]; ring, ?_⟩
  · rw [div_eq, div_eq, show 2 * (voices - 1 - k) * inv (voices - 1) - 1 =
        2 * ((voices - 1) * inv (voices - 1)) - 2 * k * inv (voices - 1) - 1 by ring, mul_inv _ hvm1]; ring
  · rw [div_eq, div_eq, show (2 * (k + 1) * inv (voices - 1) - 1 - (2 * k * inv (voices - 1) - 1)) * (voices - 1) =
        2 * ((voices - 1) * inv (voices - 1)) by ring, mul_inv _ hvm1]; ring

end Exact.synth.OscillatorExact
