import Order
import Formula_matched_math
/- The fitted sections of src/synth/src/matched_math.lean. Source: Vicanek, Matched Second Order Digital Filters, 2016
   (https://www.vicanek.de/articles/BiquadFits.pdf). Equation numbers are that paper's. -/
open Field Elementary Exact
namespace Exact.synth.MatchedMath
variable {R : Type} [Elementary R]

private theorem sqrtZero : sqrt (0 : R) = 0 :=
  Classical.byContradiction fun e => mul_ne e e (sqrt_sq 0 (le_refl 0))

private theorem gapTie : sqrt (0 : R) = 0 := sqrtZero

/-- [SYNTH-MODULES-MATCHEDMATH] [SYNTH-MODULES-EQMATH] Equation (12) for a pair that rings. With `a2 = decay²`, its poles
    are `decay (cos ± j sin)`: their sum is `-a1` and their product `a2`. -/
theorem polesRing (fade reach rings : R) (h : 0 ≤ rings) :
    poleSum fade reach rings = -(2 * (fade * cos reach)) ∧
    fade * cos reach * (fade * cos reach) + fade * sin reach * (fade * sin reach) = fade * fade := by
  constructor
  · unfold poleSum; rw [if_pos h]; ring
  · rw [show fade * cos reach * (fade * cos reach) + fade * sin reach * (fade * sin reach) =
      (sin reach * sin reach + cos reach * cos reach) * (fade * fade) by ring, sin_sq_add_cos_sq]; ring

/-- [SYNTH-MODULES-MATCHEDMATH] [SYNTH-MODULES-EQMATH] Equation (12) for a pair that does not ring: two real poles,
    `decay e^(±reach)`, with sum `-a1` and product `a2`. -/
theorem polesFade (fade reach rings : R) (h : rings < 0) :
    poleSum fade reach rings = -(fade * exp reach + fade * exp (-reach)) ∧
    fade * exp reach * (fade * exp (-reach)) = fade * fade := by
  constructor
  · unfold poleSum; rw [if_neg (not_le_of_lt _ _ h), show -1 * reach = -reach by ring]; ring
  · have e := exp_add reach (-reach)
    rw [show reach + -reach = 0 by ring, exp_zero] at e
    rw [show fade * exp reach * (fade * exp (-reach)) = exp reach * exp (-reach) * (fade * fade) by ring, ← e]; ring

/-- [SYNTH-MODULES-MATCHEDMATH] The pole's distance and angle solve the analogue `s² + s w/Q + w²` of equation (11):
    `decay` is `e^(-w/2Q)`, and `(w/2Q)² + w² ringing = w²`. -/
theorem polesSolve (w q : R) (h : q ≠ 0) :
    decay w q = exp (-(w / (2 * q))) ∧ w / (2 * q) * (w / (2 * q)) + w * w * ringing q = w * w := by
  have n : 2 * q ≠ 0 := mul_ne (ne_of_lt two_pos) h
  constructor
  · unfold decay; rw [show -1 * (w / (2 * q)) = -(w / (2 * q)) by ring]
  · unfold ringing
    rw [show 1 / (4 * q * q) = inv (2 * q) * inv (2 * q) from div_of (by rw [show 4 * q * q = 2 * q * (2 * q) by ring]; exact mul_ne n n) (by
      rw [show inv (2 * q) * inv (2 * q) * (4 * q * q) = 2 * q * inv (2 * q) * (2 * q * inv (2 * q)) by ring, mul_inv _ n]; ring), div_eq]
    ring

/-- [SYNTH-MODULES-MATCHEDMATH] Equations (24) to (27): `power` is the squared size of `c0 + c1 z⁻¹ + c2 z⁻²` at every
    frequency, `phi` being `sin² (ω/2)`. -/
theorem powerIsSize (c0 c1 c2 w : R) :
    (c0 + c1 * cos w + c2 * cos (2 * w)) * (c0 + c1 * cos w + c2 * cos (2 * w)) + (c1 * sin w + c2 * sin (2 * w)) * (c1 * sin w + c2 * sin (2 * w)) =
      power ((c0 + c1 + c2) * (c0 + c1 + c2)) ((c0 - c1 + c2) * (c0 - c1 + c2)) (c0 * c2) (sin (w / 2) * sin (w / 2)) := by
  have both : w / 2 + w / 2 = w := by
    rw [div_eq, show w * inv 2 + w * inv 2 = 2 * inv 2 * w by ring, mul_inv 2 (ne_of_lt two_pos)]; ring
  have unit := sin_sq_add_cos_sq (w / 2)
  have c : cos w = 1 - 2 * (sin (w / 2) * sin (w / 2)) := by
    have e := cos_add (w / 2) (w / 2)
    rw [both] at e
    rw [e, ← unit]; ring
  have s := sin_sq_add_cos_sq w
  rw [show 2 * w = w + w by ring, cos_add, sin_add]
  generalize sin (w / 2) * sin (w / 2) = phi at c ⊢
  have ss : sin w * sin w = 1 - cos w * cos w := by rw [← s]; ring
  rw [show (c1 * sin w + c2 * (sin w * cos w + cos w * sin w)) * (c1 * sin w + c2 * (sin w * cos w + cos w * sin w)) =
    sin w * sin w * ((c1 + 2 * c2 * cos w) * (c1 + 2 * c2 * cos w)) by ring, ss, c]
  unfold power; ring

/-- [SYNTH-MODULES-MATCHEDMATH] [SYNTH-MODULES-EQMATH] Equations (27) to (29). The three numerator terms have exactly the
    wanted power at 0 Hz, at half the rate and at the band, whenever any section does: `gap` is then a true root.
    `b2` never passes `b0`, which picks the solution whose zeros are inside the unit circle. -/
theorem fitted (wanted low high phi : R) (l : 0 ≤ low) (h : 0 ≤ high) (p : phi ≠ 0) (k : 1 - phi ≠ 0)
    (can : 0 ≤ centre low high * centre low high + middle wanted low high phi) :
    let g := gap (centre low high) (middle wanted low high phi)
    let b0 := share (centre low high) g
    let b1 := lean low high
    let b2 := share (centre low high) (-g)
    (b0 + b1 + b2) * (b0 + b1 + b2) = low ∧ (b0 - b1 + b2) * (b0 - b1 + b2) = high ∧ power low high (b0 * b2) phi = wanted ∧ b2 ≤ b0 := by
  have rl := sqrt_sq low l
  have rh := sqrt_sq high h
  have four : (4 : R) ≠ 0 := by rw [show (4 : R) = 2 * 2 by ring]; exact mul_ne (ne_of_lt two_pos) (ne_of_lt two_pos)
  have m : middle wanted low high phi * (4 * phi * (1 - phi)) = wanted - low * (1 - phi) - high * phi := by
    unfold middle; exact div_mul (mul_ne (mul_ne four p) k)
  dsimp only
  unfold gap
  rw [if_pos can]
  have root := sqrt_sq _ can
  have up := sqrt_nonneg (centre low high * centre low high + middle wanted low high phi)
  generalize middle wanted low high phi = b at m root up ⊢
  generalize sqrt (centre low high * centre low high + b) = g at root up ⊢
  refine ⟨?_, ?_, ?_, le_by up (by unfold share; ring)⟩
  · unfold share lean centre; rw [show ∀ x y : R, (0.5 * (0.5 * (x + y) + g) + 0.5 * (x - y) + 0.5 * (0.5 * (x + y) + -g)) *
      (0.5 * (0.5 * (x + y) + g) + 0.5 * (x - y) + 0.5 * (0.5 * (x + y) + -g)) = x * x from fun x y => by ring, rl]
  · unfold share lean centre; rw [show ∀ x y : R, (0.5 * (0.5 * (x + y) + g) - 0.5 * (x - y) + 0.5 * (0.5 * (x + y) + -g)) *
      (0.5 * (0.5 * (x + y) + g) - 0.5 * (x - y) + 0.5 * (0.5 * (x + y) + -g)) = y * y from fun x y => by ring, rh]
  · unfold share power
    rw [show low * (1 - phi) + high * phi - 16 * (0.5 * (centre low high + g) * (0.5 * (centre low high + -g))) * phi * (1 - phi) =
      low * (1 - phi) + high * phi + (g * g - centre low high * centre low high) * (4 * phi * (1 - phi)) by ring, root,
      show centre low high * centre low high + b - centre low high * centre low high = b by ring, m]; ring

/-- [SYNTH-MODULES-MATCHEDMATH] [SYNTH-MODULES-EQMATH] The ends that `edge` gives are the squares that `power` starts from. -/
theorem edges (a1 a2 : R) : edge a1 a2 = (1 + a1 + a2) * (1 + a1 + a2) ∧ edge (-a1) a2 = (1 - a1 + a2) * (1 - a1 + a2) := by
  unfold edge; exact ⟨rfl, by ring⟩

/-- [SYNTH-MODULES-MATCHEDMATH] [SYNTH-MODULES-EQMATH] The wanted powers are the analogue ones at `x` times the band, `s = j x`:
    the bell of equation (42) with `√G = A`, and the Cookbook's high shelf `A (A s² + s √A/Q + 1) / (s² + s √A/Q + A)`. -/
theorem prototypePowers (x a q : R) (ha : 0 < a) (hq : q ≠ 0)
    (b : (1 - x * x) * (1 - x * x) + x / (a * q) * (x / (a * q)) ≠ 0)
    (s : (a - x * x) * (a - x * x) + sqrt a * x / q * (sqrt a * x / q) ≠ 0) :
    bellPower (x * x) a q * ((1 - x * x) * (1 - x * x) + x / (a * q) * (x / (a * q))) = (1 - x * x) * (1 - x * x) + a * x / q * (a * x / q) ∧
    shelfPower (x * x) a q * ((a - x * x) * (a - x * x) + sqrt a * x / q * (sqrt a * x / q)) =
      a * a * ((1 - a * (x * x)) * (1 - a * (x * x)) + sqrt a * x / q * (sqrt a * x / q)) := by
  have an : a ≠ 0 := ne_of_lt ha
  have square {n d : R} (k : d ≠ 0) : n * n / (d * d) = n / d * (n / d) := div_of (mul_ne k k) (by
    rw [show n / d * (n / d) * (d * d) = n / d * d * (n / d * d) by ring, div_mul k])
  have e1 : x * x / (q * q) / (a * a) = x / (a * q) * (x / (a * q)) := by
    refine div_of (mul_ne an an) ?_
    rw [← square (mul_ne an hq)]
    refine (div_of (mul_ne hq hq) ?_).symm
    rw [show x * x / (a * q * (a * q)) * (a * a) * (q * q) = x * x / (a * q * (a * q)) * (a * q * (a * q)) by ring]
    exact div_mul (mul_ne (mul_ne an hq) (mul_ne an hq))
  have e2 : a * a * (x * x / (q * q)) = a * x / q * (a * x / q) := by rw [square hq, div_eq, div_eq]; ring
  have e3 : a * (x * x) / (q * q) = sqrt a * x / q * (sqrt a * x / q) := by
    rw [← square hq, show sqrt a * x * (sqrt a * x) = sqrt a * sqrt a * (x * x) by ring, sqrt_sq a (le_of_lt ha)]
  constructor
  · unfold bellPower; rw [e1, e2]; exact div_mul b
  · unfold shelfPower; rw [e3]; exact div_mul s
end Exact.synth.MatchedMath
