/-! Modulator, envelope, LFO, smoother, sequencer, arpeggiator, clock, modulation, formula and evolution-strategy
formulas [SYNTH-MODULES-MODULATORMATH] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates
the Osprey from it.
Proofs: src/proofs/synth/exact/ModulatorMath.lean.
Sources: [Puckette, Continuous and discontinuous control changes](https://msp.ucsd.edu/techniques/latest/book-html/node61.html);
[Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html);
[Smith, One-Pole](https://www.dsprelated.com/freebooks/filters/One_Pole.html);
[Toussaint, The Euclidean Algorithm Generates Traditional Musical Rhythms](http://cgm.cs.mcgill.ca/~godfried/publications/banff.pdf);
[MIDI 1.0 Detailed Specification](https://midi.org/midi-1-0-detailed-specification);
[Beyer and Schwefel, Evolution Strategies, Natural Computing 1(1), 2002](https://doi.org/10.1023/A:1015059928466). -/
namespace synth.ModulatorMath

/-- Linear ADSR attack step `min(1, level + step)`, clamped at `1.0`.
# Examples
```osprey
print "${ModulatorMath::attackLevel (0.5, 0.25)} ${ModulatorMath::attackLevel (0.9, 0.25)}"
```
```output
0.75 1.0
```
-/
def attackLevel (level step : Float) : Float := min 1 (level + step)

/-- Linear ADSR decay step `max(sustain, level - step)`, clamped at `sustain`.
# Examples
```osprey
print "${ModulatorMath::decayLevel (1.0, 0.5, 0.25)} ${ModulatorMath::decayLevel (0.6, 0.5, 0.25)}"
```
```output
0.75 0.5
```
-/
def decayLevel (level sustain step : Float) : Float := max sustain (level - step)

/-- Linear ADSR release step toward `0.0`.
# Examples
```osprey
print "${ModulatorMath::releaseLevel (0.5, 0.25)} ${ModulatorMath::releaseLevel (0.1, 0.25)}"
```
```output
0.25 0.0
```
-/
def releaseLevel (level step : Float) : Float := max 0 (level - step)

/-- Velocity weighting `1 - amount + amount * velocity` in `[0, 1]`.
# Examples
```osprey
print "${ModulatorMath::velocityWeight (0.0, 0.5)} ${ModulatorMath::velocityWeight (1.0, 0.5)}"
```
```output
1.0 0.5
```
-/
def velocityWeight (amount velocity : Float) : Float := 1 - amount + amount * velocity

/-- Curved segment interpolation `fromLevel + (target - fromLevel) * curved`.
# Examples
```osprey
print "${ModulatorMath::curveBlend (0.2, 0.8, 0.5)}"
```
```output
0.5
```
-/
def curveBlend (fromLevel target curved : Float) : Float := fromLevel + (target - fromLevel) * curved

/-- Unit-interval power curve `t^exponent` for `t in (0, 1]` and `exponent > 0`.
# Examples
```osprey
print "${ModulatorMath::curvePower (1.0, 2.0)}"
```
```output
1.0
```
-/
def curvePower (t exponent : Float) : Float := Float.exp (exponent * Float.log (min 1 t))

/-- Unit clamp into `[0, 1]` for envelope followers.
# Examples
```osprey
print "${ModulatorMath::unitClip (-0.5)} ${ModulatorMath::unitClip 1.5}"
```
```output
0.0 1.0
```
-/
def unitClip (x : Float) : Float := min 1 (max 0 x)

/-- Unipolar sine LFO shape `0.5 * (sin(2πw) + 1)`.
# Examples
```osprey
print "${ModulatorMath::lfoSine 0.0}"
```
```output
0.5
```
-/
def lfoSine (w : Float) : Float := 0.5 * (Float.sin (6.283185307179586 * w) + 1)

/-- Unipolar triangle LFO shape `1 - |2w - 1|`.
# Examples
```osprey
print "${ModulatorMath::lfoTriangle 0.0} ${ModulatorMath::lfoTriangle 0.5}"
```
```output
0.0 1.0
```
-/
def lfoTriangle (w : Float) : Float := 1 - Float.abs (2 * w - 1)

/-- Unipolar downward ramp LFO shape `1 - w`.
# Examples
```osprey
print "${ModulatorMath::lfoRampDown 0.25}"
```
```output
0.75
```
-/
def lfoRampDown (w : Float) : Float := 1 - w

/-- Unipolar square LFO shape: `1` while `w < width`, else `0`.
# Examples
```osprey
print "${ModulatorMath::lfoSquare (0.25, 0.5)} ${ModulatorMath::lfoSquare (0.5, 0.5)}"
```
```output
1.0 0.0
```
-/
def lfoSquare (w width : Float) : Float := if w < width then 1 else 0

/-- Linear drift between two random LFO cycle endpoints `a` and `b`.
# Examples
```osprey
print "${ModulatorMath::lfoDrift (0.2, 0.8, 0.5)}"
```
```output
0.5
```
-/
def lfoDrift (a b w : Float) : Float := a + (b - a) * w

/-- One-pole smoother step reaching `1 - e⁻¹ ≈ 63.2%` after `time * rate` samples (Smith, One-Pole).
# Examples
```osprey
print "${ModulatorMath::onePoleStep (1.0, 1.0, 0.01, 48000.0)}"
```
```output
1.0
```
-/
def onePoleStep (held target time rate : Float) : Float :=
  held + (1 - Float.exp (-1 / (time * rate))) * (target - held)

/-- Exact rational step-sequencer position at absolute sample `frame` (zero drift).
# Examples
```osprey
print "${ModulatorMath::stepPosition (0.0, 24000.0, 48000.0, 120.0, 1.0, 1.0)}"
```
```output
1.0
```
-/
def stepPosition (startSec frame rate tempo divisor count : Float) : Float :=
  ((startSec * rate + frame) * tempo * divisor) / (60 * rate * count)

/-- Exact rational arpeggiator step start position with optional swing offset (zero drift).
# Examples
```osprey
print "${ModulatorMath::arpPosition (2.0, 1000.0, 0.0)}"
```
```output
2000.0
```
-/
def arpPosition (stepIndex stepLen swing : Float) : Float := stepIndex * stepLen + swing * stepLen

/-- Exact 24-PPQN MIDI clock tick position in samples (zero drift; MIDI 1.0).
# Examples
```osprey
print "${ModulatorMath::clockTickPosition (24.0, 120.0, 48000.0)}"
```
```output
24000.0
```
-/
def clockTickPosition (clockIndex bpm rate : Float) : Float := (clockIndex * 60 * rate) / (24 * bpm)

/-- Modulated parameter value clamped to `[low, high]`.
# Examples
```osprey
print "${ModulatorMath::clampedMod (0.5, 1.0, 0.0, 1.0)}"
```
```output
1.0
```
-/
def clampedMod (base offset low high : Float) : Float := min high (max low (base + offset))

/-- Minimum of two candidate costs (voice-leading motion and evolution-strategy loss).
# Examples
```osprey
print "${ModulatorMath::lesserCost (3.0, 2.0)}"
```
```output
2.0
```
-/
def lesserCost (prev cand : Float) : Float := min prev cand

/-- Floored remainder `a - b * floor(a / b)` taking the divisor's sign; used for formula `%` and whole-octave pitch folding.
# Examples
```osprey
print "${ModulatorMath::flooredMod (13.0, 12.0)} ${ModulatorMath::flooredMod (-5.0, 12.0)}"
```
```output
1.0 7.0
```
-/
def flooredMod (a b : Float) : Float := a - b * Float.floor (a / b)

/-- Per-step evolution-strategy step adaptation: expand by `1.5` on improvement, contract by `0.82` otherwise.
# Examples
```osprey
print "${ModulatorMath::esStepAdapt (1.0, 1.0)} ${ModulatorMath::esStepAdapt (1.0, 0.0)}"
```
```output
1.5 0.82
```
-/
def esStepAdapt (step improved : Float) : Float := if improved > 0 then step * 1.5 else step * 0.82

/-- Exact sample count per groove step `60 * rate / (bpm * stepsPerBeat)` (zero drift).
# Examples
```osprey
print "${ModulatorMath::grooveStepSamples (48000.0, 120.0, 4.0)}"
```
```output
6000.0
```
-/
def grooveStepSamples (rate bpm stepsPerBeat : Float) : Float := (60 * rate) / (bpm * stepsPerBeat)

end synth.ModulatorMath
