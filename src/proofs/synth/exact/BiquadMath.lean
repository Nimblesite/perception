import Order
import Formula_biquad_math
/- The sections of src/synth/src/biquad_math.lean. Source: Bristow-Johnson, Audio EQ Cookbook
   (https://www.w3.org/TR/audio-eq-cookbook/): each section is its analogue prototype `H(s)` with
   `s = (1 - z⁻¹) / (tan (ω/2) (1 + z⁻¹))`. Below, `v` is `z⁻¹`, `X = cos (ω/2) (1 - v)` and `Y = sin (ω/2) (1 + v)`, so
   `s = X / Y`, and a second-order `H(s)` is a ratio of polynomials in `X` and `Y`. An identity for every `v` fixes every
   coefficient, so it also holds for the complex `v` of a real frequency. -/
open Field Elementary Exact
namespace Exact.synth.BiquadMath
variable {R : Type} [Elementary R]

def X (w v : R) : R := cos (w / 2) * (1 - v)
def Y (w v : R) : R := sin (w / 2) * (1 + v)

private theorem halves (w : R) : w / 2 + w / 2 = w := by
  rw [div_eq, show w * inv 2 + w * inv 2 = 2 * inv 2 * w by ring, mul_inv 2 (ne_of_lt two_pos)]; ring
private theorem cosine (w : R) : cos w = cos (w / 2) * cos (w / 2) - sin (w / 2) * sin (w / 2) := by
  rw [← cos_add, halves]
private theorem bandwidth (w q : R) (h : q ≠ 0) : alpha w q = sin (w / 2) * cos (w / 2) * inv q := by
  have sine : sin w = 2 * (sin (w / 2) * cos (w / 2)) := by
    rw [show 2 * (sin (w / 2) * cos (w / 2)) = sin (w / 2) * cos (w / 2) + cos (w / 2) * sin (w / 2) by ring, ← sin_add, halves]
  unfold alpha
  refine div_of (mul_ne (ne_of_lt two_pos) h) ?_
  rw [sine, show sin (w / 2) * cos (w / 2) * inv q * (2 * q) = 2 * (sin (w / 2) * cos (w / 2)) * (q * inv q) by ring, mul_inv q h]; ring
private theorem byUnit {a b s c : R} (k : R) (u : s * s + c * c = 1) (e : a = b + (1 - (s * s + c * c)) * k) : a = b := by
  rw [e, u]; ring

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] Every second-order section of the Cookbook is its prototype:
    the shared poles are `s² + s/Q + 1`, and over them stand 1 (low-pass), `s²` (high-pass), `s/Q` (band-pass),
    `s² + 1` (notch) and `s² - s/Q + 1` (all-pass). -/
theorem prototypes (w q v : R) (h : q ≠ 0) :
    outer (alpha w q) + turn w * v + inner (alpha w q) * (v * v) = X w v * X w v + X w v * Y w v / q + Y w v * Y w v ∧
    lowEdge w + lowMiddle w * v + lowEdge w * (v * v) = Y w v * Y w v ∧
    highEdge w + highMiddle w * v + highEdge w * (v * v) = X w v * X w v ∧
    alpha w q - alpha w q * (v * v) = X w v * Y w v / q ∧
    1 + turn w * v + 1 * (v * v) = X w v * X w v + Y w v * Y w v ∧
    inner (alpha w q) + turn w * v + outer (alpha w q) * (v * v) = X w v * X w v - X w v * Y w v / q + Y w v * Y w v := by
  have u := sin_sq_add_cos_sq (w / 2)
  have half (x : R) : x / 2 = 0.5 * x := div_of (ne_of_lt two_pos) (by ring)
  unfold lowEdge lowMiddle highEdge highMiddle
  rw [half (1 - cos w), half (1 + cos w)]
  unfold outer inner turn X Y
  rw [bandwidth w q h, cosine w]
  generalize sin (w / 2) = s at u ⊢
  generalize cos (w / 2) = c at u ⊢
  simp only [div_eq]
  generalize inv q = i
  exact ⟨byUnit (1 + v * v) u (by ring), byUnit (0.5 + v + 0.5 * (v * v)) u (by ring),
    byUnit (0.5 - v + 0.5 * (v * v)) u (by ring), by ring, byUnit (1 + v * v) u (by ring), byUnit (1 + v * v) u (by ring)⟩

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] The peaking bell is `(s² + s A/Q + 1) / (s² + s/(A Q) + 1)`. -/
theorem bellPrototype (w q a v : R) (h : q ≠ 0) (k : a ≠ 0) :
    outer (alpha w q * a) + turn w * v + inner (alpha w q * a) * (v * v) = X w v * X w v + a * (X w v * Y w v) / q + Y w v * Y w v ∧
    outer (alpha w q / a) + turn w * v + inner (alpha w q / a) * (v * v) = X w v * X w v + X w v * Y w v / (a * q) + Y w v * Y w v := by
  have u := sin_sq_add_cos_sq (w / 2)
  have both (x : R) : x / (a * q) = x * (inv a * inv q) := div_of (mul_ne k h) (by
    rw [show x * (inv a * inv q) * (a * q) = x * (a * inv a) * (q * inv q) by ring, mul_inv a k, mul_inv q h]; ring)
  unfold outer inner turn X Y
  rw [both, bandwidth w q h, cosine w]
  generalize sin (w / 2) = s at u ⊢
  generalize cos (w / 2) = c at u ⊢
  simp only [div_eq]
  generalize inv q = i
  generalize inv a = j
  exact ⟨byUnit (1 + v * v) u (by ring), byUnit (1 + v * v) u (by ring)⟩

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] The low shelf is `A (s² + s √A/Q + A) / (A s² + s √A/Q + 1)` and
    the high shelf `A (A s² + s √A/Q + 1) / (s² + s √A/Q + A)`, top and bottom both doubled. -/
theorem shelfPrototypes (w q a v : R) (h : q ≠ 0) :
    let r := ring a (alpha w q)
    let middle := sqrt a * (X w v * Y w v) / q
    shelfZero w a r 1 + shelfZeroTurn w a 1 * v + shelfZero w a (-r) 1 * (v * v) = 2 * (a * (X w v * X w v + middle + a * (Y w v * Y w v))) ∧
    shelfPole w a r 1 + shelfPoleTurn w a 1 * v + shelfPole w a (-r) 1 * (v * v) = 2 * (a * (X w v * X w v) + middle + Y w v * Y w v) ∧
    shelfZero w a r (-1) + shelfZeroTurn w a (-1) * v + shelfZero w a (-r) (-1) * (v * v) = 2 * (a * (a * (X w v * X w v) + middle + Y w v * Y w v)) ∧
    shelfPole w a r (-1) + shelfPoleTurn w a (-1) * v + shelfPole w a (-r) (-1) * (v * v) = 2 * (X w v * X w v + middle + a * (Y w v * Y w v)) := by
  have u := sin_sq_add_cos_sq (w / 2)
  dsimp only
  unfold ring shelfZero shelfZeroTurn shelfPole shelfPoleTurn X Y
  rw [bandwidth w q h, cosine w]
  generalize sin (w / 2) = s at u ⊢
  generalize cos (w / 2) = c at u ⊢
  simp only [div_eq]
  generalize inv q = i
  generalize sqrt a = g
  exact ⟨byUnit (a * ((a + 1) * (1 + v * v) + 2 * (a - 1) * v)) u (by ring), byUnit ((a + 1) * (1 + v * v) - 2 * (a - 1) * v) u (by ring),
    byUnit (a * ((a + 1) * (1 + v * v) - 2 * (a - 1) * v)) u (by ring), byUnit ((a + 1) * (1 + v * v) + 2 * (a - 1) * v) u (by ring)⟩

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] The same transform gives the first-order low-pass `1 / (s + 1)`, the
    high-pass `s / (s + 1)` and the tilt `(A s + 1) / (s + A)`, our own shape. -/
theorem firstOrder (w a v : R) (s : sin (w / 2) ≠ 0) (c : cos (w / 2) ≠ 0) :
    cos (w / 2) * (slope w + slope w * v) = Y w v ∧
    cos (w / 2) * (outer (slope w) + near (slope w) * v) = X w v + Y w v ∧
    sin (w / 2) * (tiltZero (tiltCorner w) a + tiltZeroTurn (tiltCorner w) a * v) = a * X w v + Y w v ∧
    sin (w / 2) * (tiltPole (tiltCorner w) a + tiltPoleTurn (tiltCorner w) a * v) = X w v + a * Y w v := by
  have t : tan (w / 2) * cos (w / 2) = sin (w / 2) := by rw [tan_eq]; exact div_mul c
  have n : tan (w / 2) ≠ 0 := fun e => s (by rw [← t, e]; ring)
  have k : 1 / tan (w / 2) * sin (w / 2) = cos (w / 2) := by
    rw [← t, show 1 / tan (w / 2) * (tan (w / 2) * cos (w / 2)) = 1 / tan (w / 2) * tan (w / 2) * cos (w / 2) by ring, div_mul n]; ring
  unfold slope tiltCorner outer near tiltZero tiltZeroTurn tiltPole tiltPoleTurn X Y
  generalize tan (w / 2) = g at t k ⊢
  generalize 1 / g = d at k ⊢
  refine ⟨by rw [← t]; ring, by rw [← t]; ring, ?_, ?_⟩
  · rw [← k]; ring
  · rw [← k]; ring

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] Butterworth's sections. At `x` times the corner and `y = x²`, one
    weakens the power by `(1 - y)² + y/Q² = 1 - 2 y cos 2θ + y²`, which is a factor of `1 + y^n` in his product on page
    537 when `θ` runs through odd multiples of `π / 2n`. The product itself is his and is not proved here. -/
theorem butterworthFactor (k n angle y : R) (h : n ≠ 0) (s : sin angle ≠ 0) :
    cascadeAngle 1 n = 3.141592653589793 / (2 * n) ∧
    cascadeAngle (k + 1) n - cascadeAngle k n = 3.141592653589793 / n ∧
    (1 - y) * (1 - y) + y / (cascadeQ angle * cascadeQ angle) = 1 - 2 * y * cos (2 * angle) + y * y := by
  have i : 2 * inv (2 * n) = inv n := by
    have m := mul_inv (2 * n) (mul_ne (ne_of_lt two_pos) h)
    rw [show 2 * inv (2 * n) = 2 * inv (2 * n) * 1 by ring, ← mul_inv n h, show 2 * inv (2 * n) * (n * inv n) = 2 * n * inv (2 * n) * inv n by ring, m]; ring
  have u := sin_sq_add_cos_sq angle
  have q : cascadeQ angle * (2 * sin angle) = 1 := by unfold cascadeQ; exact div_mul (mul_ne (ne_of_lt two_pos) s)
  generalize cascadeQ angle = g at q
  have g0 : g ≠ 0 := fun e => zero_ne_one (R := R) (by rw [← q, e]; ring)
  refine ⟨?_, ?_, ?_⟩
  · unfold cascadeAngle; rw [show (2 * 1 - 1 : R) * 3.141592653589793 = 3.141592653589793 by ring]
  · unfold cascadeAngle
    rw [div_eq, div_eq, div_eq, ← i]; ring
  · rw [show y / (g * g) = 4 * (sin angle * sin angle) * y from div_of (mul_ne g0 g0) (by
      rw [show 4 * (sin angle * sin angle) * y * (g * g) = y * (g * (2 * sin angle) * (g * (2 * sin angle))) by ring, q]; ring),
      show 2 * angle = angle + angle by ring, cos_add]
    exact byUnit (-(2 * y)) u (by ring)

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] The two state words carry out the section's difference equation
    `y₂ = b₀ x₂ + b₁ x₁ + b₂ x₀ - a₁ y₁ - a₂ y₀` for any input and any earlier state. -/
theorem differenceEquation (b0 b1 b2 a1 a2 x0 x1 x2 first second : R) :
    let y0 := output b0 x0 first
    let y1 := output b0 x1 (moved b1 a1 x0 y0 second)
    output b0 x2 (moved b1 a1 x1 y1 (last b2 a2 x0 y0)) = b0 * x2 + b1 * x1 + b2 * x0 - a1 * y1 - a2 * y0 := by
  dsimp only
  unfold output moved last; ring

/-- [SYNTH-MODULES-BIQUADMATH] [SYNTH-MODULES-EQMATH] The drawn curve is the section's own: `real` and `imaginary` are the
    parts of `c0 + c1 z + c2 z²` at `z = cos ω - j sin ω`. -/
theorem curveIsResponse (c0 c1 c2 w : R) :
    real c0 c1 c2 w = c0 + c1 * cos w + c2 * (cos w * cos w - sin w * sin w) ∧
    imaginary c1 c2 w = c1 * -sin w + c2 * (cos w * -sin w + -sin w * cos w) := by
  unfold real imaginary
  rw [show 2 * w = w + w by ring, cos_add, sin_add]
  exact ⟨rfl, by ring⟩
end Exact.synth.BiquadMath
