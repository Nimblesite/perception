/-! The feedback matrix of a delay network [SYNTH-MODULES-REFLECTIONS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the
code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/Reflections.lean.
Source: [Smith, Householder Feedback Matrix](https://www.dsprelated.com/freebooks/pasp/Householder_Feedback_Matrix.html). -/
namespace synth.Reflections

/-- One line's row of the reflection `I - (2/N) 1 1ᵀ`, from its value, the sum of all lines and their count.
# Examples
```osprey
print "${Reflections::reflected (1.0, 4.0, 4.0)}"
```
```output
-1.0
```
-/
def reflected (value sum count : Float) : Float := value - 2 * sum / count

end synth.Reflections
