import Order
import Formula_coupled_modes
/- The coupled-form resonator of src/synth/src/coupled_modes.lean. Source: Rader and Gold, 1967. -/
open Field Elementary Exact
namespace Exact.synth.CoupledModes
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-COUPLEDMODES] [SYNTH-MODULES-RESONATORS] [SYNTH-MODULES-MODALBANKS] Left alone, a mode's energy falls
    by exactly `radius²` each step, whatever its angle, so retuning a sounding mode never adds energy. What drives it is
    added to the real part alone. -/
theorem energyDecays (r a x y drive : R) :
    real x y (cosine r a) (sine r a) 0 * real x y (cosine r a) (sine r a) 0
      + imaginary x y (cosine r a) (sine r a) * imaginary x y (cosine r a) (sine r a) = r * r * (x * x + y * y) ∧
    real x y (cosine r a) (sine r a) drive = real x y (cosine r a) (sine r a) 0 + drive := by
  unfold real imaginary cosine sine
  refine ⟨?_, by ring⟩
  generalize e : cos a = c
  generalize f : sin a = s
  have unit : s * s + c * c = 1 := by rw [← e, ← f]; exact sin_sq_add_cos_sq a
  rw [show (r * c * x - r * s * y + 0) * (r * c * x - r * s * y + 0) + (r * s * x + r * c * y) * (r * s * x + r * c * y)
    = (s * s + c * c) * (r * r * (x * x + y * y)) by ring, unit]; ring

/-- [SYNTH-MODULES-COUPLEDMODES] [SYNTH-MODULES-RESONATORS] [SYNTH-MODULES-MODALBANKS] The angle is how far a mode turns:
    a unit vector at angle `b` goes to angle `b + a`, so the mode sounds at the frequency it is given. -/
theorem turnsByAngle (a b : R) :
    real (cos b) (sin b) (cosine 1 a) (sine 1 a) 0 = cos (a + b) ∧
    imaginary (cos b) (sin b) (cosine 1 a) (sine 1 a) = sin (a + b) := by
  unfold real imaginary cosine sine
  rw [cos_add, sin_add]; exact ⟨by ring, by ring⟩
end Exact.synth.CoupledModes
