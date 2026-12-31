/-! All-pass sections [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/AllpassStages.lean. Source: Regalia, Mitra and Vaidyanathan, "The digital all-pass
filter: a versatile signal processing building block", Proceedings of the IEEE 76(1), 1988,
https://doi.org/10.1109/5.3286. -/
namespace synth.AllpassStages

/-- The coefficient of a first-order section whose phase turns by 90° where the warped frequency is `warped`.
# Examples
```osprey
print "${AllpassStages::coefficient 1.0} ${AllpassStages::coefficient 3.0}"
```
```output
0.0 0.5
```
-/
def coefficient (warped : Float) : Float := (warped - 1) / (warped + 1)

/-- One sample through a first-order section, from the sample before it on either side.
# Examples
```osprey
print "${AllpassStages::first (0.5, 1.0, 0.0, 0.0)} ${AllpassStages::first (0.5, 1.0, 1.0, 1.0)}"
```
```output
0.5 1.0
```
-/
def first (coeff input before output : Float) : Float := coeff * input + before - coeff * output

/-- One sample through a section in steps of two samples: `coeff` is the square of its pole.
# Examples
```osprey
print "${AllpassStages::second (0.25, 1.0, 0.0, 0.0)} ${AllpassStages::second (0.25, 1.0, 1.0, 1.0)}"
```
```output
-0.25 1.0
```
-/
def second (coeff input before output : Float) : Float := coeff * (output - input) + before

end synth.AllpassStages
