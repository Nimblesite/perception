/-! Second-order sections fitted to an analogue curve all the way up to half the sample rate
[SYNTH-MODULES-MATCHEDMATH] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey from it.
Poles come from the analogue filter; the zeros are then chosen so that the level is right at 0 Hz, at the band and at half
the rate. Matching those three points is our own choice; the paper matches others.
Proofs: src/proofs/synth/exact/MatchedMath.lean.
Source: [Vicanek, Matched Second Order Digital Filters, 2016](https://www.vicanek.de/articles/BiquadFits.pdf). -/
namespace synth.MatchedMath

/-- How far a pole pair at `w` radians per sample with quality `q` fades in one sample.
# Examples
```osprey
print "${MatchedMath::decay (0.0, 1.0)}"
```
```output
1.0
```
-/
def decay (w q : Float) : Float := Float.exp (-1 * (w / (2 * q)))

/-- Below 0 the pole pair does not ring: `1 - 1 / 4Q²`.
# Examples
```osprey
print "${MatchedMath::ringing 0.5} ${MatchedMath::ringing 1.0}"
```
```output
0.0 0.75
```
-/
def ringing (q : Float) : Float := 1 - 1 / (4 * q * q)

/-- Minus the sum of the two poles, equation (12): `a1`.
# Examples
```osprey
print "${MatchedMath::poleSum (0.5, 0.0, 0.75)} ${MatchedMath::poleSum (0.5, 0.0, (-0.75))}"
```
```output
-1.0 -1.0
```
-/
def poleSum (fade w rings : Float) : Float :=
  if 0 ≤ rings then -2 * fade * Float.cos (w * Float.sqrt rings)
  else -1 * fade * (Float.exp (w * Float.sqrt (-rings)) + Float.exp (-1 * (w * Float.sqrt (-rings))))

/-- The power of `1 + c1 z⁻¹ + c2 z⁻²` at 0 Hz; with `c1` negated, at half the rate. Equation (27).
# Examples
```osprey
print "${MatchedMath::edge (0.5, 0.5)}"
```
```output
4.0
```
-/
def edge (c1 c2 : Float) : Float := (1 + c1 + c2) * (1 + c1 + c2)

/-- The power of `c0 + c1 z⁻¹ + c2 z⁻²` where `sin² (ω/2)` is `phi`, from its power at both ends and `c0 c2`. Equation (25).
# Examples
```osprey
print "${MatchedMath::power (4.0, 1.0, 0.25, 0.5)}"
```
```output
1.5
```
-/
def power (low high product phi : Float) : Float := low * (1 - phi) + high * phi - 16 * product * phi * (1 - phi)

/-- `-4 b0 b2`, so that the numerator has the power `wanted` at `phi` and `low` and `high` at the ends.
# Examples
```osprey
print "${MatchedMath::middle (2.0, 1.0, 1.0, 0.5)}"
```
```output
1.0
```
-/
def middle (wanted low high phi : Float) : Float := (wanted - low * (1 - phi) - high * phi) / (4 * phi * (1 - phi))

/-- Half the sum of two roots: `W` of equation (29).
# Examples
```osprey
print "${MatchedMath::centre (4.0, 16.0)}"
```
```output
3.0
```
-/
def centre (low high : Float) : Float := 0.5 * (Float.sqrt low + Float.sqrt high)

/-- `b1`, half the difference of the same roots, equation (29).
# Examples
```osprey
print "${MatchedMath::lean (4.0, 16.0)}"
```
```output
-1.0
```
-/
def lean (low high : Float) : Float := 0.5 * (Float.sqrt low - Float.sqrt high)

/-- `b0 - b2`, from `W` and `-4 b0 b2`. Below 0 no section has the wanted power, and the nearest one is taken.
# Examples
```osprey
print "${MatchedMath::gap (3.0, 7.0)} ${MatchedMath::gap (3.0, (-10.0))}"
```
```output
4.0 0.0
```
-/
def gap (half between : Float) : Float :=
  if 0 ≤ half * half + between then Float.sqrt (half * half + between) else 0

/-- Half of a sum: `b0`, and with the gap negated `b2`.
# Examples
```osprey
print "${MatchedMath::share (3.0, 4.0)} ${MatchedMath::share (3.0, (-4.0))}"
```
```output
3.5 -0.5
```
-/
def share (half apart : Float) : Float := 0.5 * (half + apart)

/-- The analogue bell's power at `y`, the square of the frequency over the band's. Equation (42).
# Examples
```osprey
print "${MatchedMath::bellPower (1.0, 2.0, 1.0)} ${MatchedMath::bellPower (0.0, 2.0, 1.0)}"
```
```output
16.0 1.0
```
-/
def bellPower (y a q : Float) : Float :=
  ((1 - y) * (1 - y) + a * a * (y / (q * q))) / ((1 - y) * (1 - y) + y / (q * q) / (a * a))

/-- The analogue high shelf's power at `y`, from the Audio EQ Cookbook's prototype.
# Examples
```osprey
print "${MatchedMath::shelfPower (1.0, 2.0, 1.0)} ${MatchedMath::shelfPower (0.0, 2.0, 1.0)}"
```
```output
4.0 1.0
```
-/
def shelfPower (y a q : Float) : Float :=
  a * a * ((1 - a * y) * (1 - a * y) + a * y / (q * q)) / ((a - y) * (a - y) + a * y / (q * q))

end synth.MatchedMath
