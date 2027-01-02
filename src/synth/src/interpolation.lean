/-! Linear sample interpolation and crossfade [SYNTH-MODULES-INTERPOLATION] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/Interpolation.lean.
Source: [Smith, Linear Interpolation, equation (5.1)](https://www.dsprelated.com/freebooks/pasp/Linear_Interpolation.html). -/
namespace synth.Interpolation

/-- From `a` to `b` in a straight line: `a + (b - a) * fraction`, Smith's one-multiply form. `0.0` and `1.0` give `a` and `b`
themselves, to the last bit.
# Examples
```osprey
print "${Interpolation::linear (0.25, 0.75, 0.0)} ${Interpolation::linear (0.25, 0.75, 1.0)} ${Interpolation::linear (0.25, 0.75, 0.5)}"
```
```output
0.25 0.75 0.5
```
-/
def linear (a b fraction : Float) : Float :=
  if fraction == 0 then a else if fraction == 1 then b else a + (b - a) * fraction

end synth.Interpolation
