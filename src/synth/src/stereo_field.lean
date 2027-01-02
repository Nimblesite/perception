/-! Mid/Side stereo [SYNTH-MODULES-STEREOFIELD] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler
generates the Osprey from it.
Proofs: src/proofs/synth/exact/StereoField.lean.
Source: [Blumlein, British patent 394325, 1933](https://patents.google.com/patent/GB394325A/en). -/
namespace synth.StereoField

/-- What both channels share: half their sum.
# Examples
```osprey
print "${StereoField::mid (1.0, 0.5)}"
```
```output
0.75
```
-/
def mid (left right : Float) : Float := 0.5 * (left + right)

/-- What sets the channels apart: half their difference.
# Examples
```osprey
print "${StereoField::side (1.0, 0.5)}"
```
```output
0.25
```
-/
def side (left right : Float) : Float := 0.5 * (left - right)

/-- The left channel of a pair whose side is scaled by `width`: 0 is mono, 1 is the pair as it was.
# Examples
```osprey
print "${StereoField::left (0.75, 0.25, 1.0)} ${StereoField::left (0.75, 0.25, 0.0)}"
```
```output
1.0 0.75
```
-/
def left (middle apart width : Float) : Float := middle + width * apart

/-- The right channel of a pair whose side is scaled by `width`.
# Examples
```osprey
print "${StereoField::right (0.75, 0.25, 1.0)} ${StereoField::right (0.75, 0.25, 0.0)}"
```
```output
0.5 0.75
```
-/
def right (middle apart width : Float) : Float := middle - width * apart

end synth.StereoField
