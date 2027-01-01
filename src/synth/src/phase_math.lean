/-! Phase distortion, phase modulation and wave pulse phase modulation [SYNTH-MODULES-PHASEMATH]
[SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey from it. Every phase is a ramp from
0 to 1, equation (4).
Proofs: src/proofs/synth/exact/PhaseMath.lean.
Source: [Smart, DAFx25, equations (1) and (3) to (9)](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf). The
averaged feedback in `modulated` and the sweep in `instantaneous` are not from that paper. -/
namespace synth.PhaseMath

/-- Equation (1): the inverted cosine a shaped phase drives.
# Examples
```osprey
print "${PhaseMath::carrier 0.0} ${PhaseMath::carrier 0.5}"
```
```output
-1.0 1.0
```
-/
def carrier (shaped : Float) : Float := -1 * Float.cos (6.283185307179586 * shaped)

/-- Equation (5): the window `w(t) = sin(π t)`.
# Examples
```osprey
print "${PhaseMath::window 0.0} ${PhaseMath::window 0.5}"
```
```output
0.0 1.0
```
-/
def window (t : Float) : Float := Float.sin (3.141592653589793 * t)

/-- Equation (6): phase modulation whose modulator starts and ends each cycle at zero.
# Examples
```osprey
print "${PhaseMath::windowedPhase (0.25, 0.5, 0.0)} ${PhaseMath::windowedPhase (0.0, 0.5, 2.0)}"
```
```output
0.25 0.0
```
-/
def windowedPhase (phase index ratio : Float) : Float :=
  phase + window phase * index * Float.sin (6.283185307179586 * ratio * phase)

/-- Equation (7): phase distortion. The first half of the carrier plays before the breakpoint, the second after it.
# Examples
```osprey
print "${PhaseMath::distorted (0.125, 0.25)} ${PhaseMath::distorted (0.25, 0.25)}"
```
```output
0.25 0.5
```
-/
def distorted (phase breakpoint : Float) : Float :=
  if phase < breakpoint then phase / (2 * breakpoint) else 0.5 + (phase - breakpoint) / (2 * (1 - breakpoint))

/-- Equation (8): one windowed wave pulse at `t`, from 0 to 1 through its own segment.
# Examples
```osprey
print "${PhaseMath::pulse (0.5, 0.25, 0.0, 0.25)} ${PhaseMath::pulse (0.0, 0.25, 1.0, 0.25)}"
```
```output
0.25 0.0
```
-/
def pulse (t index ratio offset : Float) : Float :=
  window t * index * Float.sin (6.283185307179586 * (ratio * t + offset))

/-- Where a phase lies in its own segment, from 0 to 1: the ramp that drives its pulse in equation (9).
# Examples
```osprey
print "${PhaseMath::segment (0.125, 0.25)} ${PhaseMath::segment (0.625, 0.25)}"
```
```output
0.5 0.5
```
-/
def segment (phase breakpoint : Float) : Float :=
  if phase < breakpoint then phase / breakpoint else (phase - breakpoint) / (1 - breakpoint)

/-- Equation (9): wave pulse phase modulation. Each segment of a distorted cycle carries its own pulse.
# Examples
```osprey
print "${PhaseMath::wavePulse (0.125, 0.25, 0.25, 0.0, 0.25, 0.0, 0.0, 0.0)} ${PhaseMath::wavePulse (0.625, 0.25, 0.25, 0.0, 0.25, 0.0, 0.0, 0.0)}"
```
```output
0.5 0.75
```
-/
def wavePulse (phase breakpoint indexOne ratioOne offsetOne indexTwo ratioTwo offsetTwo : Float) : Float :=
  if phase < breakpoint then distorted phase breakpoint + pulse (segment phase breakpoint) indexOne ratioOne offsetOne
  else distorted phase breakpoint + pulse (segment phase breakpoint) indexTwo ratioTwo offsetTwo

/-- Phase modulation from outside plus the mean of an operator's last two samples, in cycles.
# Examples
```osprey
print "${PhaseMath::modulated (0.5, 0.25, 0.5, 0.2, 0.4, 0.5)}"
```
```output
0.775
```
-/
def modulated (shaped modulation depth previous older feedback : Float) : Float :=
  shaped + depth * modulation + feedback * (previous + older) / 2

/-- Frequency under linear modulation. Below zero the phase runs backwards.
# Examples
```osprey
print "${PhaseMath::instantaneous (440.0, -1.0, 220.0)} ${PhaseMath::instantaneous (440.0, -2.0, 220.0)}"
```
```output
220.0 0.0
```
-/
def instantaneous (frequency modulation spread : Float) : Float := frequency + spread * modulation

end synth.PhaseMath
