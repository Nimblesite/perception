/-! Feedback between two delay lines [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the
Osprey from it.
Proofs: src/proofs/synth/exact/Crossfeeds.lean. Source: Smith, Householder Feedback Matrix, for what a feedback matrix must not do: add energy. -/
namespace synth.Crossfeeds

/-- What one line is fed: `feedback` times a blend of its own output and the other line's.
# Examples
```osprey
print "${Crossfeeds::fed (1.0, 0.0, 0.5, 0.25)} ${Crossfeeds::fed (0.0, 1.0, 0.5, 0.25)}"
```
```output
0.375 0.125
```
-/
def fed (own other feedback cross : Float) : Float := feedback * ((1 - cross) * own + cross * other)

end synth.Crossfeeds
