/-! One mode of a body as a turning, shrinking vector [SYNTH-MODULES-COUPLEDMODES] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/CoupledModes.lean.
Source: [Rader and Gold, Proc. IEEE 55(5), 1967](https://doi.org/10.1109/PROC.1967.5634). -/
namespace synth.CoupledModes

/-- Cosine part of a turn by `angle` that shrinks by `radius`.
# Examples
```osprey
print "${CoupledModes::cosine (0.5, 0.0)}"
```
```output
0.5
```
-/
def cosine (radius angle : Float) : Float := radius * Float.cos angle

/-- Sine part of the same turn.
# Examples
```osprey
print "${CoupledModes::sine (0.5, 0.0)}"
```
```output
0.0
```
-/
def sine (radius angle : Float) : Float := radius * Float.sin angle

/-- Real part after one step, with `drive` added.
# Examples
```osprey
print "${CoupledModes::real (1.0, 0.0, 0.5, 0.5, 0.25)}"
```
```output
0.75
```
-/
def real (re im c s drive : Float) : Float := c * re - s * im + drive

/-- Imaginary part after one step, which is the mode's output.
# Examples
```osprey
print "${CoupledModes::imaginary (1.0, 0.0, 0.5, 0.5)}"
```
```output
0.5
```
-/
def imaginary (re im c s : Float) : Float := s * re + c * im

end synth.CoupledModes
