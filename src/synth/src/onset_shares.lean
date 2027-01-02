/-! How much one envelope leads another [SYNTH-MODULES-ONSETSHARES] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code:
the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/OnsetShares.lean. Source: none, our own design; normalized differential envelope lead. -/
namespace synth.OnsetShares

/-- The share of `one` by which it exceeds `other`: 0 when it does not, and always below 1.
# Examples
```osprey
print "${OnsetShares::lead (0.0, 1.0)} ${OnsetShares::lead (1.0, 1.0)}"
```
```output
0.0 0.0
```
-/
def lead (one other : Float) : Float :=
  max 0 ((one - other) / (one + 0.000001))

end synth.OnsetShares
