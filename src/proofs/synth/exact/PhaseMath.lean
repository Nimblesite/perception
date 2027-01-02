import Order
import Formula_phase_math
/- The phase shapes of src/synth/src/phase_math.lean. Source: Smart, Wave Pulse Phase Modulation: Hybridising Phase
   Modulation and Phase Distortion, DAFx25, 2025. Equation numbers are that paper's. -/
open Field Elementary Exact
namespace Exact.synth.PhaseMath
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-PHASEMATH] Equations (1) and (5): the window is the carrier's own half-angle, so both run on one turn per cycle.
    The carrier is the same on both sides of zero and stays between -1 and 1. -/
theorem carrierIsSquaredWindow (t : R) :
    carrier t = 2 * (window t * window t) - 1 ∧ carrier (-t) = carrier t ∧ carrier t * carrier t ≤ 1 := by
  unfold carrier window
  rw [show (6.283185307179586 : R) * -t = -(6.283185307179586 * t) by ring, cos_neg]
  refine ⟨?_, rfl, le_by (square_nonneg (sin (6.283185307179586 * t))) ?_⟩
  · rw [show (6.283185307179586 : R) * t = 3.141592653589793 * t + 3.141592653589793 * t by ring]
    generalize (3.141592653589793 : R) * t = a
    rw [cos_add, show cos a * cos a = sin a * sin a + cos a * cos a - sin a * sin a by ring, sin_sq_add_cos_sq]; ring
  · generalize (6.283185307179586 : R) * t = a
    rw [show (1 : R) - -1 * cos a * (-1 * cos a) = 1 - cos a * cos a by ring, ← sin_sq_add_cos_sq a]; ring

private theorem halfIsPlain (phase : R) : distorted phase 0.5 = phase := by
  have one : (2 * 0.5 : R) = 1 := by ring
  have rest : (2 * (1 - 0.5) : R) = 1 := by ring
  have whole (x : R) : x / 1 = x := div_of (fun e => zero_ne_one e.symm) (by ring)
  unfold distorted
  rw [one, rest, whole, whole]
  split <;> ring

private theorem mirrored (phase d : R) (h : 0 < d) (k : d < 1) : distorted (1 - phase) (1 - d) = 1 - distorted phase d := by
  have n : 2 * d ≠ 0 := mul_ne (ne_of_lt two_pos) (ne_of_lt h)
  have m : 2 * (1 - d) ≠ 0 := mul_ne (ne_of_lt two_pos) (ne_of_lt (sub_pos k))
  have e : 2 * (1 - (1 - d)) = 2 * d := by ring
  unfold distorted
  rw [e]
  rcases (inferInstance : Decidable (phase < d)) with a | a
  · rcases (inferInstance : Decidable (1 - phase < 1 - d)) with b | b
    · have same : phase = d := le_antisymm _ _ (le_by (sub_nonneg (le_of_not_lt b)) (by ring)) (le_of_not_lt a)
      rw [if_neg a, if_neg b, same]
      rw [show (1 - d - (1 - d) : R) = 0 by ring, show (d - d : R) = 0 by ring, div_eq, div_eq]; ring
    · rw [if_neg a, if_pos b]
      refine div_of m ?_
      rw [show (1 - (0.5 + (phase - d) / (2 * (1 - d)))) * (2 * (1 - d)) = (1 - d) - (phase - d) / (2 * (1 - d)) * (2 * (1 - d)) by ring, div_mul m]; ring
  · have b : ¬ 1 - phase < 1 - d := fun b => not_le_of_lt _ _ a (le_by (sub_nonneg (le_of_lt b)) (by ring))
    rw [if_pos a, if_neg b]
    have key : (1 - phase - (1 - d)) / (2 * d) = 0.5 - phase / (2 * d) := by
      refine div_of n ?_
      rw [show (0.5 - phase / (2 * d)) * (2 * d) = d - phase / (2 * d) * (2 * d) by ring, div_mul n]; ring
    rw [key]; ring

private theorem wholeCycle (d : R) (h : 0 < d) (k : d < 1) : distorted 0 d = 0 ∧ distorted d d = 0.5 ∧ distorted 1 d = 1 := by
  have n : 2 * d ≠ 0 := mul_ne (ne_of_lt two_pos) (ne_of_lt h)
  have m : 2 * (1 - d) ≠ 0 := mul_ne (ne_of_lt two_pos) (ne_of_lt (sub_pos k))
  unfold distorted
  rw [if_pos h, if_neg (fun e => not_le_of_lt d d e (le_refl d)), if_neg (fun e => not_le_of_lt 1 d e (le_of_lt k))]
  refine ⟨div_of n (by ring), by rw [div_eq]; ring, ?_⟩
  rw [show (1 - d) / (2 * (1 - d)) = 0.5 from div_of m (by ring)]; ring

/-- At the breakpoint both branches give one half, so which of them it takes changes nothing. -/
private theorem distortedTie (d : R) (h : 0 < d) : d / (2 * d) = 0.5 + (d - d) / (2 * (1 - d)) := by
  rw [show d / (2 * d) = 0.5 from div_of (mul_ne (ne_of_lt two_pos) (ne_of_lt h)) (by ring), div_eq (d - d)]; ring

/-- [SYNTH-MODULES-PHASEMATH] [SYNTH-MODULES-PHASEOPERATORS] [SYNTH-MODULES-OPERATORKERNELS] Equation (7) and §2.3: a distorted cycle starts at 0, passes
    one half at the breakpoint and ends at 1. A breakpoint of one half leaves the phase as it was, and moving it from `d`
    to `1 - d` gives the mirror image. -/
theorem distortsAroundTheBreakpoint (phase d : R) (h : 0 < d) (k : d < 1) :
    (distorted 0 d = 0 ∧ distorted d d = 0.5 ∧ distorted 1 d = 1) ∧ distorted phase 0.5 = phase ∧
    distorted (1 - phase) (1 - d) = 1 - distorted phase d := ⟨wholeCycle d h k, halfIsPlain phase, mirrored phase d h k⟩

/-- [SYNTH-MODULES-PHASEMATH] §3.1: each segment gives its pulse a full ramp. Two segments of a cycle mirror each other,
    and the distorted phase is half of that ramp, one half further on after the breakpoint. -/
theorem segmentDrivesBoth (phase d : R) (h : 0 < d) (k : d < 1) :
    distorted phase d = (if phase < d then 0 else 0.5) + 0.5 * segment phase d ∧ segment 0 d = 0 ∧ segment d d = 0 ∧ segment 1 d = 1 := by
  have p : d ≠ 0 := ne_of_lt h
  have q : 1 - d ≠ 0 := ne_of_lt (sub_pos k)
  have half (x y : R) (z : y ≠ 0) : x / (2 * y) = 0.5 * (x / y) := by
    refine div_of (mul_ne (ne_of_lt two_pos) z) ?_
    rw [show 0.5 * (x / y) * (2 * y) = x / y * y by ring, div_mul z]
  refine ⟨?_, ?_, ?_, ?_⟩
  · unfold distorted segment
    rw [half _ _ p, half _ _ q]
    split <;> ring
  · unfold segment; rw [if_pos h]; exact div_of p (by ring)
  · unfold segment; rw [if_neg (fun e => not_le_of_lt d d e (le_refl d))]; exact div_of q (by ring)
  · unfold segment; rw [if_neg (fun e => not_le_of_lt 1 d e (le_of_lt k))]; exact div_of q (by ring)

private theorem pulseIsWindowedModulation (t index ratio p : R) :
    windowedPhase t index ratio = t + pulse t index ratio 0 ∧
    pulse t index ratio p = pulse t index ratio 0 * cos (6.283185307179586 * p) +
      window t * index * cos (6.283185307179586 * (ratio * t)) * sin (6.283185307179586 * p) := by
  unfold windowedPhase pulse
  constructor
  · rw [show (6.283185307179586 : R) * (ratio * t + 0) = 6.283185307179586 * ratio * t by ring]
  · rw [show (6.283185307179586 : R) * (ratio * t + p) = 6.283185307179586 * (ratio * t) + 6.283185307179586 * p by ring, sin_add,
      show (6.283185307179586 : R) * (ratio * t + 0) = 6.283185307179586 * (ratio * t) by ring]; ring

private theorem pulseStartsAtZeroAndIsBounded (t index ratio p : R) :
    pulse 0 index ratio p = 0 ∧ pulse t index ratio p * pulse t index ratio p ≤ index * index := by
  have unit (a : R) : sin a * sin a ≤ 1 := le_by (square_nonneg (cos a)) (by rw [← sin_sq_add_cos_sq a]; ring)
  have under {a b : R} (s : 0 ≤ a) (u : b ≤ 1) : a * b ≤ a := le_by (mul_nonneg _ _ s (sub_nonneg u)) (by ring)
  unfold pulse window
  constructor
  · rw [show (3.141592653589793 : R) * 0 = 0 by ring, sin_zero]; ring
  · generalize (3.141592653589793 : R) * t = a
    generalize (6.283185307179586 : R) * (ratio * t + p) = b
    rw [show sin a * index * sin b * (sin a * index * sin b) = index * index * (sin a * sin a) * (sin b * sin b) by ring]
    exact le_trans _ _ _ (under (mul_nonneg _ _ (square_nonneg index) (square_nonneg (sin a))) (unit b)) (under (square_nonneg index) (unit a))

/-- [SYNTH-MODULES-PHASEMATH] Equation (8): with no offset a pulse is the modulation of equation (6), and an offset of `p` turns
    the modulator by that share of a turn. Whatever its ratio and offset, it starts at zero (§2.2) and never moves the
    phase by more than its index. -/
theorem pulseIsBoundedModulation (t index ratio p : R) :
    windowedPhase t index ratio = t + pulse t index ratio 0 ∧
    pulse t index ratio p = pulse t index ratio 0 * cos (6.283185307179586 * p) +
      window t * index * cos (6.283185307179586 * (ratio * t)) * sin (6.283185307179586 * p) ∧
    pulse 0 index ratio p = 0 ∧ pulse t index ratio p * pulse t index ratio p ≤ index * index :=
  ⟨(pulseIsWindowedModulation t index ratio p).1, (pulseIsWindowedModulation t index ratio p).2, pulseStartsAtZeroAndIsBounded t index ratio p⟩

/-- At the breakpoint both pulses are at zero, so which of them it takes changes nothing. -/
private theorem wavePulseTie (d i r p j q s : R) (h : 0 < d) (k : d < 1) :
    pulse (segment d d) i r p = pulse (segment d d) j q s := by
  rw [(segmentDrivesBoth d d h k).2.2.1, (pulseStartsAtZeroAndIsBounded 0 i r p).1, (pulseStartsAtZeroAndIsBounded 0 j q s).1]

/-- [SYNTH-MODULES-PHASEMATH] [SYNTH-MODULES-PHASEOPERATORS] [SYNTH-MODULES-OPERATORKERNELS] Equation (9): each pulse sounds in its own segment alone,
    and with an index of zero it leaves the distorted phase of equation (7). Whatever the controls, the cycle still starts at 0 and passes one half at the
    breakpoint, so neither pulse breaks the phase there. -/
theorem pulsesKeepTheirSegments (phase d i r p j q s : R) (h : 0 < d) (k : d < 1) :
    (phase < d → wavePulse phase d 0 r p j q s = distorted phase d) ∧
    (d ≤ phase → wavePulse phase d i r p 0 q s = distorted phase d) ∧
    (phase < d → wavePulse phase d i r p j q s = phase / (2 * d) + pulse (phase / d) i r p) ∧
    (d ≤ phase → wavePulse phase d i r p j q s =
      0.5 + (phase - d) / (2 * (1 - d)) + pulse ((phase - d) / (1 - d)) j q s) ∧
    wavePulse 0 d i r p j q s = 0 ∧ wavePulse d d i r p j q s = 0.5 := by
  have still (t r p : R) : pulse t 0 r p = 0 := by unfold pulse; ring
  have rest (i r p : R) : pulse 0 i r p = 0 := (pulseStartsAtZeroAndIsBounded 0 i r p).1
  obtain ⟨_, zero, turn, _⟩ := segmentDrivesBoth phase d h k
  obtain ⟨start, middle, _⟩ := wholeCycle d h k
  have self : ¬ d < d := fun e => not_le_of_lt d d e (le_refl d)
  unfold wavePulse
  refine ⟨fun b => ?_, fun b => ?_, fun b => ?_, fun b => ?_, ?_, ?_⟩
  · rw [if_pos b, still]; ring
  · rw [if_neg (fun e => not_le_of_lt _ _ e b), still]; ring
  · rw [if_pos b]; unfold distorted segment; rw [if_pos b, if_pos b]
  · have a := fun e => not_le_of_lt _ _ e b
    rw [if_neg a]; unfold distorted segment; rw [if_neg a, if_neg a]
  · rw [if_pos h, zero, rest, start]; ring
  · rw [if_neg self, turn, rest, middle]; ring

/-- [SYNTH-MODULES-PHASEMATH] Our own feedback: two samples that alternate in sign cancel, and two equal ones pass whole,
    so the mean removes the fastest oscillation and no other level. -/
theorem feedbackIsTheMean (shaped modulation depth x feedback : R) :
    modulated shaped modulation depth x (-x) feedback = shaped + depth * modulation ∧
    modulated shaped modulation depth x x feedback = shaped + depth * modulation + feedback * x := by
  have n : (2 : R) ≠ 0 := ne_of_lt two_pos
  unfold modulated
  rw [show feedback * (x + -x) / 2 = 0 from div_of n (by ring), show feedback * (x + x) / 2 = feedback * x from div_of n (by ring)]
  exact ⟨by ring, rfl⟩

/-- [SYNTH-MODULES-PHASEMATH] Our own sweep: equal swings up and down average to the carrier's frequency, and a swing of
    `-frequency / spread` stops the phase. -/
theorem sweepIsCentred (frequency modulation spread : R) (h : spread ≠ 0) :
    instantaneous frequency modulation spread + instantaneous frequency (-modulation) spread = 2 * frequency ∧
    instantaneous frequency (-(frequency / spread)) spread = 0 := by
  unfold instantaneous
  constructor
  · ring
  · rw [show frequency + spread * -(frequency / spread) = frequency - frequency / spread * spread by ring, div_mul h]; ring
end Exact.synth.PhaseMath
