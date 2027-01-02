/-! Coefficients of the second-order sections in the Audio EQ Cookbook [SYNTH-MODULES-BIQUADMATH]
[SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey from it. Each is taken before the
division by `a0`; `EqMath` puts them together. `w` is radians per sample, `a` the amplitude `A` and `al` the bandwidth `α`.
Proofs: src/proofs/synth/exact/BiquadMath.lean.
Sources: [Bristow-Johnson, Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), and for the order of the
Butterworth cascade [Butterworth 1930](https://www.changpuak.ch/electronics/downloads/On_the_Theory_of_Filter_Amplifiers.pdf). -/
namespace synth.BiquadMath

/-- The cookbook's bandwidth term `sin ω / 2Q`.
# Examples
```osprey
print "${BiquadMath::alpha (1.5707963267948966, 0.5)}"
```
```output
1.0
```
-/
def alpha (w q : Float) : Float := Float.sin w / (2 * q)

/-- The cookbook's `A = 10^(dB/40)`, the square root of the linear gain.
# Examples
```osprey
print "${BiquadMath::amplitude 0.0} ${BiquadMath::amplitude 40.0}"
```
```output
1.0 10.0
```
-/
def amplitude (gain : Float) : Float := 10 ^ (gain / 40)

/-- The outermost term `1 + α`: `a0` of most sections, and `b0` of a bell.
# Examples
```osprey
print "${BiquadMath::outer 0.5}"
```
```output
1.5
```
-/
def outer (al : Float) : Float := 1 + al

/-- The term two samples back, `1 - α`.
# Examples
```osprey
print "${BiquadMath::inner 0.5}"
```
```output
0.5
```
-/
def inner (al : Float) : Float := 1 - al

/-- The term one sample back, `-2 cos ω`.
# Examples
```osprey
print "${BiquadMath::turn 0.0}"
```
```output
-2.0
```
-/
def turn (w : Float) : Float := -2 * Float.cos w

/-- The low-pass's outer terms, `(1 - cos ω) / 2`.
# Examples
```osprey
print "${BiquadMath::lowEdge 3.141592653589793}"
```
```output
1.0
```
-/
def lowEdge (w : Float) : Float := (1 - Float.cos w) / 2

/-- The low-pass's middle term, `1 - cos ω`.
# Examples
```osprey
print "${BiquadMath::lowMiddle 3.141592653589793}"
```
```output
2.0
```
-/
def lowMiddle (w : Float) : Float := 1 - Float.cos w

/-- The high-pass's outer terms, `(1 + cos ω) / 2`.
# Examples
```osprey
print "${BiquadMath::highEdge 0.0}"
```
```output
1.0
```
-/
def highEdge (w : Float) : Float := (1 + Float.cos w) / 2

/-- The high-pass's middle term, `-(1 + cos ω)`.
# Examples
```osprey
print "${BiquadMath::highMiddle 0.0}"
```
```output
-2.0
```
-/
def highMiddle (w : Float) : Float := -1 * (1 + Float.cos w)

/-- How far the outer terms of a shelf stand apart, `2 √A α`.
# Examples
```osprey
print "${BiquadMath::ring (4.0, 0.5)}"
```
```output
2.0
```
-/
def ring (a al : Float) : Float := 2 * Float.sqrt a * al

/-- An outer numerator term of a shelf: `side` is 1 for the low shelf and -1 for the high one, `r` plus or minus `ring`.
# Examples
```osprey
print "${BiquadMath::shelfZero (0.0, 2.0, 0.5, 1.0)}"
```
```output
5.0
```
-/
def shelfZero (w a r side : Float) : Float := a * (a + 1 - side * (a - 1) * Float.cos w + r)

/-- The middle numerator term of a shelf.
# Examples
```osprey
print "${BiquadMath::shelfZeroTurn (0.0, 2.0, 1.0)}"
```
```output
-8.0
```
-/
def shelfZeroTurn (w a side : Float) : Float := 2 * a * (side * (a - 1) - (a + 1) * Float.cos w)

/-- An outer denominator term of a shelf.
# Examples
```osprey
print "${BiquadMath::shelfPole (0.0, 2.0, 0.5, 1.0)}"
```
```output
4.5
```
-/
def shelfPole (w a r side : Float) : Float := a + 1 + side * (a - 1) * Float.cos w + r

/-- The middle denominator term of a shelf.
# Examples
```osprey
print "${BiquadMath::shelfPoleTurn (0.0, 2.0, 1.0)}"
```
```output
-8.0
```
-/
def shelfPoleTurn (w a side : Float) : Float := -2 * (side * (a - 1) + (a + 1) * Float.cos w)

/-- The prewarped gain `tan (ω / 2)` of the first-order sections.
# Examples
```osprey
print "${BiquadMath::slope 0.0}"
```
```output
0.0
```
-/
def slope (w : Float) : Float := Float.tan (w / 2)

/-- The first-order sections' term one sample back.
# Examples
```osprey
print "${BiquadMath::near 0.5}"
```
```output
-0.5
```
-/
def near (k : Float) : Float := k - 1

/-- Where the tilt turns, `1 / tan (ω / 2)`.
# Examples
```osprey
print "${BiquadMath::tiltCorner 1.5707963267948966}"
```
```output
1.0000000000000002
```
-/
def tiltCorner (w : Float) : Float := 1 / Float.tan (w / 2)

/-- The tilt's `b0`.
# Examples
```osprey
print "${BiquadMath::tiltZero (0.5, 2.0)}"
```
```output
2.0
```
-/
def tiltZero (k a : Float) : Float := a * k + 1

/-- The tilt's `b1`.
# Examples
```osprey
print "${BiquadMath::tiltZeroTurn (0.5, 2.0)}"
```
```output
0.0
```
-/
def tiltZeroTurn (k a : Float) : Float := 1 - a * k

/-- The tilt's `a0`.
# Examples
```osprey
print "${BiquadMath::tiltPole (0.5, 2.0)}"
```
```output
2.5
```
-/
def tiltPole (k a : Float) : Float := k + a

/-- The tilt's `a1`.
# Examples
```osprey
print "${BiquadMath::tiltPoleTurn (0.5, 2.0)}"
```
```output
1.5
```
-/
def tiltPoleTurn (k a : Float) : Float := a - k

/-- The angle of pole pair `k` (from 1) of a Butterworth filter of order `n`.
# Examples
```osprey
print "${BiquadMath::cascadeAngle (1.0, 1.0)}"
```
```output
1.5707963267948966
```
-/
def cascadeAngle (k n : Float) : Float := (2 * k - 1) * 3.141592653589793 / (2 * n)

/-- The Q of a Butterworth section whose poles stand `angle` from the imaginary axis.
# Examples
```osprey
print "${BiquadMath::cascadeQ 1.5707963267948966}"
```
```output
0.5
```
-/
def cascadeQ (angle : Float) : Float := 1 / (2 * Float.sin angle)

/-- The Q of a second-order section whose power at its own frequency is `power`: ½ is Butterworth's.
# Examples
```osprey
print "${BiquadMath::meetingQ 0.5}"
```
```output
0.7071067811865476
```
-/
def meetingQ (power : Float) : Float := Float.sqrt power

/-- A section's output: its `b0`, the input and the first state word.
# Examples
```osprey
print "${BiquadMath::output (0.5, 2.0, 0.25)}"
```
```output
1.25
```
-/
def output (b x first : Float) : Float := b * x + first

/-- The first state word after an output `y` for input `x`.
# Examples
```osprey
print "${BiquadMath::moved (0.5, 0.25, 2.0, 1.0, 0.5)}"
```
```output
1.25
```
-/
def moved (b a x y second : Float) : Float := b * x - a * y + second

/-- The second state word.
# Examples
```osprey
print "${BiquadMath::last (0.5, 0.25, 2.0, 1.0)}"
```
```output
0.75
```
-/
def last (b a x y : Float) : Float := b * x - a * y

/-- Real part of `c0 + c1 z⁻¹ + c2 z⁻²` at `w`.
# Examples
```osprey
print "${BiquadMath::real (1.0, 2.0, 3.0, 0.0)}"
```
```output
6.0
```
-/
def real (c0 c1 c2 w : Float) : Float := c0 + c1 * Float.cos w + c2 * Float.cos (2 * w)

/-- Imaginary part of `c0 + c1 z⁻¹ + c2 z⁻²` at `w`; `c0` adds none.
# Examples
```osprey
print "${BiquadMath::imaginary (2.0, 3.0, 0.0)}"
```
```output
-0.0
```
-/
def imaginary (c1 c2 w : Float) : Float := -1 * (c1 * Float.sin w + c2 * Float.sin (2 * w))

end synth.BiquadMath
