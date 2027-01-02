import Order
import Formula_voice_math
/- The state-variable filter of src/synth/src/voice_math.lean. Source: Zavalishin, The Art of VA Filter Design, revision
   2.1.2, 2020: two trapezoidal integrators in a loop, solved with no added delay. -/
open Field Elementary Exact
namespace Exact.synth.VoiceMath
variable {R : Type}

/-- [SYNTH-MODULES-VOICEMATH] [SYNTH-MODULES-FILTERS] [SYNTH-MODULES-RENDERKERNELS] The shipped coefficients solve the circuit for every state and input: the band is the first integrator driven by the
    high, the low is the second driven by the band, and both integrators move on by twice what drives them. -/
theorem circuitSolved [Field R] (g k one two x : R) (h : 1 + g * (g + k) ≠ 0) :
    let b := bandpass (gainOne g k) (gainTwo g k) one two x
    let l := lowpass (gainTwo g k) (gainThree g k) one two x
    b = one + g * highpass k x b l ∧ l = two + g * b ∧
    integrated b one = one + 2 * (g * highpass k x b l) ∧ integrated l two = two + 2 * (g * b) := by
  have unit : (1 + g * (g + k)) * gainOne g k = 1 := by
    unfold gainOne; rw [mul_comm]; exact div_mul h
  unfold gainTwo gainThree
  generalize gainOne g k = a at unit
  dsimp only
  have low : lowpass (g * a) (g * g * a) one two x = two + g * bandpass a (g * a) one two x := by
    unfold lowpass bandpass; ring
  have band : bandpass a (g * a) one two x = one + g * highpass k x (bandpass a (g * a) one two x) (lowpass (g * a) (g * g * a) one two x) := by
    rw [low]
    have whole : (1 + g * (g + k)) * bandpass a (g * a) one two x = one + g * (x - two) := by
      rw [show (1 + g * (g + k)) * bandpass a (g * a) one two x = (1 + g * (g + k)) * a * (one + g * (x - two)) by unfold bandpass; ring, unit]; ring
    generalize bandpass a (g * a) one two x = b at whole
    unfold highpass
    rw [show one + g * (x - k * b - (two + g * b)) = one + g * (x - two) - (1 + g * (g + k)) * b + b by ring, whole]; ring
  generalize lowpass (g * a) (g * g * a) one two x = l at low band
  generalize bandpass a (g * a) one two x = b at low band
  have drivenBand : g * highpass k x b l = b - one := by
    rw [show g * highpass k x b l = one + g * highpass k x b l - one by ring, ← band]
  have drivenLow : g * b = l - two := by rw [show g * b = two + g * b - two by ring, ← low]
  have next (v s : R) : integrated v s = s + 2 * (v - s) := by unfold integrated; ring
  exact ⟨band, low, by rw [drivenBand]; exact next _ _, by rw [drivenLow]; exact next _ _⟩

/-- [SYNTH-MODULES-VOICEMATH] [SYNTH-MODULES-FILTERS] [SYNTH-MODULES-RENDERKERNELS] The integrator gain is `tan (π fc / fs)`, the bilinear transform's prewarping. -/
theorem prewarped [Elementary R] (cutoff rate : R) :
    warped cutoff rate = tan (3.141592653589793 * cutoff / rate) := by unfold warped; exact (tan_eq _).symm

/-- [SYNTH-MODULES-VOICEMATH] [SYNTH-MODULES-FILTERS] The damping is what a resonance of `q` is worth: `k q = 1`. -/
theorem dampingUndoesQ [Field R] (q : R) (h : q ≠ 0) : damping q * q = 1 := by unfold damping; exact div_mul h
end Exact.synth.VoiceMath
