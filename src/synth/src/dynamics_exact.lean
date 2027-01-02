/-! Dynamics formulas: the soft-knee compressor curve and its make-up, the gain that brings a peak to the ceiling, the last clamp and the
    gate's hysteresis [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/DynamicsExact.lean.
Sources: [Giannoulis, Massberg and Reiss, JAES 60(6), 2012](https://aes.org/publications/elibrary-page/?id=16354), eq. (4) (`curve`);
[Zolzer, DAFX 2nd ed., Ch. 4, 2011](https://doi.org/10.1002/9781119991298) (`opens`).
`makeup`, `required` and `ceilinged` are our own design. -/
namespace synth.DynamicsExact

/-- Static curve: output level for input `level`, with `threshold` (dB), `ratio` (≥ 1) and `knee` width (dB). Below the
knee the level is unchanged, above it the slope is `1 / ratio`, and inside it a quadratic touches both lines.
# Examples
```osprey
print "${DynamicsExact::curve (-30.0, -20.0, 4.0, 6.0)} ${DynamicsExact::curve (-18.0, -20.0, 4.0, 6.0)} ${DynamicsExact::curve (-10.0, -20.0, 4.0, 6.0)}"
```
```output
-30.0 -19.5625 -17.5
```
-/
def curve (level threshold ratio knee : Float) : Float :=
  let over := level - threshold
  if 2 * over < -knee then level
  else if 2 * over < knee then level + (1 / ratio - 1) * (over + knee / 2) * (over + knee / 2) / (2 * knee)
  else threshold + over / ratio

/-- Make-up gain (dB) that restores the share `amount` (0 to 1) of the level a 0 dB signal lost.
# Examples
```osprey
print "${DynamicsExact::makeup (-20.0, 4.0, 0.0, 1.0)}"
```
```output
15.0
```
-/
def makeup (threshold ratio knee amount : Float) : Float := -(curve 0 threshold ratio knee) * amount

/-- Gain (≤ 1) that brings `peak` to `ceiling` (linear); a peak under the ceiling needs none.
# Examples
```osprey
print "${DynamicsExact::required (0.5, 1.0)} ${DynamicsExact::required (2.0, 1.0)}"
```
```output
1.0 0.5
```
-/
def required (peak ceiling : Float) : Float :=
  if peak ≤ ceiling then 1 else ceiling / peak

/-- The last guard: nothing leaves above the ceiling, whatever the arithmetic before it did.
# Examples
```osprey
print "${DynamicsExact::ceilinged (1.5, 0.95)} ${DynamicsExact::ceilinged (-1.5, 0.95)} ${DynamicsExact::ceilinged (0.5, 0.95)}"
```
```output
0.95 -0.95 0.5
```
-/
def ceilinged (sample ceiling : Float) : Float :=
  if sample > ceiling then ceiling else if sample < -ceiling then -ceiling else sample

/-- Whether a gate is open at `level` (dB): a shut one opens at `threshold`, an open one shuts `hysteresis` below it.
# Examples
```osprey
print "${DynamicsExact::opens (false, -23.0, -20.0, 6.0)} ${DynamicsExact::opens (true, -23.0, -20.0, 6.0)} ${DynamicsExact::opens (true, -27.0, -20.0, 6.0)}"
```
```output
false true false
```
-/
def opens (wasOpen : Bool) (level threshold hysteresis : Float) : Bool :=
  if wasOpen then level ≥ threshold - hysteresis else level ≥ threshold

end synth.DynamicsExact
