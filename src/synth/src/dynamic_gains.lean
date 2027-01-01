/-! How far a dynamic EQ band moves [SYNTH-MODULES-DYNAMICGAINS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the
compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/DynamicGains.lean. Source: our own design. -/
namespace synth.DynamicGains

/-- The change in dB for a detector that asks for `reduction` dB (0 or less): towards `range`, and never past it.
# Examples
```osprey
print "${DynamicGains::shift ((-3.0), (-6.0))} ${DynamicGains::shift ((-9.0), (-6.0))} ${DynamicGains::shift ((-3.0), 6.0)}"
```
```output
-3.0 -6.0 3.0
```
-/
def shift (reduction range : Float) : Float :=
  if range < 0 then max range (min reduction 0) else min range (max (-reduction) 0)

end synth.DynamicGains
