/-! The shapes of the oscillators and the performance timbres [SYNTH-MODULES-WAVES]. This file is the code: the compiler
generates the Osprey from it. A phase is a share of one cycle, from 0 up to 1, `step` is the phase a sample advances
(frequency over sample rate), and every shape stays near -1 to 1. The corrections lower the aliasing of a jump or a
corner; they do not remove it ([SYNTH-RESEARCH-ANTIALIASING]).
Proofs: src/proofs/synth/exact/Waves.lean.
Sources: the jump correction is Table I of [Välimäki, Pekonen and Nam, JASA 131(1), 2012](https://doi.org/10.1121/1.3651227); the
corner correction is Table 1 of [Esqueda, Välimäki and Bilbao, EUSIPCO 2015](https://new.eurasip.org/Proceedings/Eusipco/Eusipco2015/papers/1570104119.pdf).
The timbres, the tone and warp controls and the release are our own design. -/
namespace synth.Waves

/-- MIDI equal-tempered pitch with A4 = 440 Hz [SYNTH-HOST-MIDI-OSCILLATOR].
# Examples
```osprey
print "${Waves::midiFrequency 69.0} ${Waves::midiFrequency 57.0}"
```
```output
440.0 220.0
```
-/
def midiFrequency (pitch : Float) : Float := 440 * 2 ^ ((pitch - 69) / 12)

/-- A whole cycle is the start of the next one: a tiny negative phase rounds up to 1.
# Examples
```osprey
print "${Waves::started 1.0} ${Waves::started 0.75}"
```
```output
0.0 0.75
```
-/
def started (part : Float) : Float := if 1 <= part then 0 else part

/-- The fractional part of a phase: a phase wrapped into `[0, 1)`.
# Examples
```osprey
print "${Waves::wrap 1.25} ${Waves::wrap (-0.25)} ${Waves::wrap (-0.00000000000000001)}"
```
```output
0.25 0.75 0.0
```
-/
def wrap (phase : Float) : Float := started (phase - Float.floor phase)

/-- What to subtract around an upward jump of two (polyBLEP), one sample either side of it: twice the residual of Table I.
# Examples
```osprey
print "${Waves::blep (0.0, 0.1)} ${Waves::blep (0.5, 0.1)}"
```
```output
-1.0 0.0
```
-/
def blep (phase step : Float) : Float :=
  if phase < step then phase / step + phase / step - phase / step * (phase / step) - 1
  else if 1 - step < phase then (phase - 1) / step * ((phase - 1) / step) + (phase - 1) / step + (phase - 1) / step + 1
  else 0

/-- A third of a cube: one side of the corner correction.
# Examples
```osprey
print "${Waves::cubed 3.0}"
```
```output
9.0
```
-/
def cubed (x : Float) : Float := x * x * x / 3

/-- What to add around a corner whose slope rises by two a sample (polyBLAMP): twice the residual of Table 1.
# Examples
```osprey
print "${Waves::blamp (0.0, 0.1)} ${Waves::blamp (0.5, 0.1)}"
```
```output
0.3333333333333333 0.0
```
-/
def blamp (phase step : Float) : Float :=
  if phase < step then cubed (1 - phase / step)
  else if 1 - step < phase then cubed (1 + (phase - 1) / step)
  else 0

/-- One cycle of a sine per unit phase.
# Examples
```osprey
print "${Waves::sine 0.0} ${Waves::sine 0.25}"
```
```output
0.0 1.0
```
-/
def sine (phase : Float) : Float := Float.sin (6.283185307179586 * phase)

/-- A sawtooth rising from -1 to 1, corrected at its wrap.
# Examples
```osprey
print "${Waves::saw (0.25, 0.1)} ${Waves::saw (0.0, 0.1)}"
```
```output
-0.5 0.0
```
-/
def saw (phase step : Float) : Float := 2 * phase - 1 - blep phase step

/-- A pulse that is high for `width` of the cycle, corrected at both edges.
# Examples
```osprey
print "${Waves::pulse (0.25, 0.1, 0.5)} ${Waves::pulse (0.0, 0.1, 0.5)}"
```
```output
1.0 0.0
```
-/
def pulse (phase step width : Float) : Float :=
  if phase < width then 1 + blep phase step - blep (phase - width + 1) step
  else -1 + blep phase step - blep (phase - width) step

/-- A triangle from -1 up to 1 and back, corrected at both corners.
# Examples
```osprey
print "${Waves::triangle (0.25, 0.0)} ${Waves::triangle (0.5, 0.0)}"
```
```output
0.0 1.0
```
-/
def triangle (phase step : Float) : Float :=
  if phase < 0.5 then 4 * phase - 1 + 4 * step * (blamp phase step - blamp (phase + 0.5) step)
  else 3 - 4 * phase + 4 * step * (blamp phase step - blamp (phase - 0.5) step)

/-- The partial at `multiple` times the fundamental, silent from half the sample rate up.
# Examples
```osprey
print "${Waves::harmonic (0.25, 0.1, 3.0)} ${Waves::harmonic (0.25, 0.2, 3.0)}"
```
```output
-1.0 0.0
```
-/
def harmonic (phase step multiple : Float) : Float := if step * multiple < 0.5 then sine (phase * multiple) else 0

/-- A glassy timbre: the fundamental with a third harmonic that grows with `tone`.
# Examples
```osprey
print "${Waves::glass (0.25, 0.1, 1.0)}"
```
```output
0.39999999999999997
```
-/
def glass (phase step tone : Float) : Float := sine phase * (1 - tone * 0.3) + harmonic phase step 3 * tone * 0.3

/-- A bass timbre: the fundamental with a second harmonic that grows with `tone`.
# Examples
```osprey
print "${Waves::bass (0.25, 0.0, 0.0)}"
```
```output
0.65
```
-/
def bass (phase step tone : Float) : Float := sine phase * 0.65 + harmonic phase step 2 * (0.1 + tone * 0.25)

/-- A hollow timbre: the fundamental with odd harmonics that grow with `tone`.
# Examples
```osprey
print "${Waves::hollow (0.25, 0.0, 0.0)}"
```
```output
0.5
```
-/
def hollow (phase step tone : Float) : Float :=
  sine phase * 0.6 + harmonic phase step 3 * (0.1 + tone * 0.15) + harmonic phase step 5 * tone * 0.15

/-- Phase modulation by the octave above, deepening with `tone`.
# Examples
```osprey
print "${Waves::modulated (0.0, 1.0)} ${Waves::modulated (0.25, 0.0)}"
```
```output
0.0 1.0
```
-/
def modulated (phase tone : Float) : Float := sine (phase + (0.05 + tone * 0.3) * sine (phase * 2))

/-- Ring modulation: `warp` fades the dry signal into sidebands either side of seven times the fundamental.
# Examples
```osprey
print "${Waves::ring (0.5, 0.25, 0.0)} ${Waves::ring (0.5, 0.25, 1.0)}"
```
```output
0.5 -0.5
```
-/
def ring (dry phase warp : Float) : Float := dry * (1 - warp + warp * sine (phase * 7))

/-- A bipolar oscillator becomes a normalized control signal.
# Examples
```osprey
print "${Waves::unipolar (-1.0)} ${Waves::unipolar 1.0}"
```
```output
0.0 1.0
```
-/
def unipolar (sample : Float) : Float := (sample + 1) / 2

/-- A normalized cutoff signal sweeps from 1 Hz to the configured cutoff.
# Examples
```osprey
print "${Waves::controlledCutoff (1000.0, 0.0)} ${Waves::controlledCutoff (1000.0, 0.5)}"
```
```output
1.0 500.5
```
-/
def controlledCutoff (cutoff control : Float) : Float := 1 + (cutoff - 1) * control

/-- Linear note-off envelope: a full first sample and an exact zero as the last of `duration`.
# Examples
```osprey
print "${Waves::releaseGain (4.0, 4.0)} ${Waves::releaseGain (1.0, 4.0)}"
```
```output
1.0 0.0
```
-/
def releaseGain (remaining duration : Float) : Float := if remaining <= 1 then 0 else (remaining - 1) / (duration - 1)

end synth.Waves
