/-! Linear sample interpolation and crossfade [SYNTH-MODULES-INTERPOLATION] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/Interpolation.lean.
Source: [Smith, Linear Interpolation, equation (5.1)](https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html). -/
namespace synth.Interpolation

/-- Two-point convex linear interpolation `(1 - fraction) * a + fraction * b`, preserving exact finite endpoints at `0.0` and `1.0`.
# Examples
```osprey
print "${Interpolation::linear (0.25, 0.75, 0.0)} ${Interpolation::linear (0.25, 0.75, 1.0)} ${Interpolation::linear (0.25, 0.75, 0.5)}"
```
```output
0.25 0.75 0.5
```
-/
def linear (a b fraction : Float) : Float :=
  (1 - fraction) * a + fraction * b

end synth.Interpolation
