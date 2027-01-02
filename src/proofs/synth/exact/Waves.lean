import Order
import Formula_waves
/- The shapes of src/synth/src/waves.lean. Sources: Välimäki, Pekonen and Nam, Perceptually informed synthesis of bandlimited
   classical waveforms using integrated polynomial interpolation, JASA 131(1), 2012 (its Table I corrects a jump); Esqueda,
   Välimäki and Bilbao, Aliasing reduction in soft-clipping algorithms, EUSIPCO 2015 (its Table 1 corrects a corner). Both measure
   `d`, from 0 up to 1, from the sample before. -/
open Field Elementary Exact
namespace Exact.synth.Waves
variable {R : Type} [Elementary R]

private theorem notLt {a b : R} (h : b ≤ a) : ¬ a < b := fun e => not_le_of_lt _ _ e h
private theorem notLe {a b : R} (h : b < a) : ¬ a ≤ b := not_le_of_lt _ _ h
private theorem under {s : R} (h : 0 < s) {d : R} (k : d < 1) : d * s < s := lt_by (mul_pos (sub_pos k) h) (by ring)

/-- The three places a phase can be: just after the cycle starts, just before it ends, and clear of both. -/
private theorem places (f g : R → R) (s d : R) (h : 0 < s) (k : 2 * s ≤ 1) (p : 0 ≤ d) (q : d < 1) :
    (if d * s < s then f (d * s / s) else if 1 - s < d * s then g ((d * s - 1) / s) else 0) = f d ∧
    (0 < d → (if 1 - s + d * s < s then f ((1 - s + d * s) / s) else
      if 1 - s < 1 - s + d * s then g ((1 - s + d * s - 1) / s) else 0) = g (d - 1)) := by
  have n := ne_of_lt h
  refine ⟨?_, fun r => ?_⟩
  · rw [if_pos (under h q), show d * s / s = d from div_of n rfl]
  · rw [if_neg (notLt (le_by (add_nonneg (sub_nonneg k) (mul_nonneg _ _ p (le_of_lt h))) (by ring))),
      if_pos (lt_by (mul_pos r h) (by ring)), show (1 - s + d * s - 1) / s = d - 1 from div_of n (by ring)]

private theorem clear (f g : R → R) (x s : R) (a : s ≤ x) (b : x ≤ 1 - s) :
    (if x < s then f (x / s) else if 1 - s < x then g ((x - 1) / s) else 0) = 0 := by rw [if_neg (notLt a), if_neg (notLt b)]

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-OSCILLATORS] Table I of Välimäki, Pekonen and Nam, for a jump of two: `-d²/2 + d - 1/2`
    in the sample after the jump and `d²/2` in the sample before it, each twice. Nothing else is touched, and a phase that
    stands still or runs backwards is not corrected. -/
theorem blepIsTableOne (x s d : R) (h : 0 < s) (k : 2 * s ≤ 1) (p : 0 ≤ d) (q : d < 1) :
    blep (d * s) s = 2 * (-(d * d) * 0.5 + d - 0.5) ∧ (0 < d → blep (1 - s + d * s) s = 2 * (d * d * 0.5)) ∧
    (s ≤ x → x ≤ 1 - s → blep x s = 0) ∧ (x ≤ 0 → blep d x = 0) := by
  have at' := places (fun a => a + a - a * a - 1) (fun b => b * b + b + b + 1) s d h k p q
  unfold blep
  refine ⟨at'.1.trans (by show d + d - d * d - 1 = _; ring), fun r => (at'.2 r).trans (by show (d - 1) * (d - 1) + (d - 1) + (d - 1) + 1 = _; ring), clear (fun a => a + a - a * a - 1) (fun b => b * b + b + b + 1) x s,
    fun e => by rw [if_neg (notLt (le_trans _ _ _ e p)), if_neg (notLt (le_trans _ _ _ (le_of_lt q) (le_by (sub_nonneg e) (by ring))))]⟩

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-OSCILLATORS] Table 1 of Esqueda, Välimäki and Bilbao, for a corner whose slope rises by
    two a sample: six times the residual is `-d³ + 3d² - 3d + 1` in the sample after the corner and `d³` in the sample before. -/
theorem blampIsTableOne (x s d : R) (h : 0 < s) (k : 2 * s ≤ 1) (p : 0 ≤ d) (q : d < 1) :
    3 * blamp (d * s) s = -(d * d * d) + 3 * (d * d) - 3 * d + 1 ∧ (0 < d → 3 * blamp (1 - s + d * s) s = d * d * d) ∧
    (s ≤ x → x ≤ 1 - s → blamp x s = 0) ∧ (x ≤ 0 → blamp d x = 0) := by
  have three : (3 : R) ≠ 0 := ne_of_lt (by rw [show (3 : R) = 1 + 2 by ring]; exact add_pos one_pos (le_of_lt two_pos))
  have whole (y : R) : 3 * cubed y = y * y * y := by
    unfold cubed; rw [show 3 * (y * y * y / 3) = y * y * y / 3 * 3 by ring, div_mul three]
  have at' := places (fun a => cubed (1 - a)) (fun b => cubed (1 + b)) s d h k p q
  unfold blamp
  refine ⟨?_, fun r => ?_, clear (fun a => cubed (1 - a)) (fun b => cubed (1 + b)) x s,
    fun e => by rw [if_neg (notLt (le_trans _ _ _ e p)), if_neg (notLt (le_trans _ _ _ (le_of_lt q) (le_by (sub_nonneg e) (by ring))))]⟩
  · rw [show (if d * s < s then cubed (1 - d * s / s) else if 1 - s < d * s then cubed (1 + (d * s - 1) / s) else 0) = _ from at'.1]
    show 3 * cubed (1 - d) = _
    rw [whole]; ring
  · rw [show (if 1 - s + d * s < s then cubed (1 - (1 - s + d * s) / s) else
        if 1 - s < 1 - s + d * s then cubed (1 + (1 - s + d * s - 1) / s) else 0) = _ from at'.2 r]
    show 3 * cubed (1 + (d - 1)) = _
    rw [whole]; ring

/-- A correction has died away one sample either side of its jump or corner, so it may start there or not. -/
private theorem blepTie (s : R) (h : 0 < s) :
    s / s + s / s - s / s * (s / s) - 1 = 0 ∧
    (1 - s - 1) / s * ((1 - s - 1) / s) + (1 - s - 1) / s + (1 - s - 1) / s + 1 = 0 := by
  rw [show s / s = 1 from div_of (ne_of_lt h) (by ring), show (1 - s - 1) / s = -1 from div_of (ne_of_lt h) (by ring)]
  exact ⟨by ring, by ring⟩

private theorem blampTie (s : R) (h : 0 < s) : cubed (1 - s / s) = 0 ∧ cubed (1 + (1 - s - 1) / s) = 0 := by
  have none : cubed (0 : R) = 0 := by unfold cubed; rw [div_eq]; ring
  rw [show s / s = 1 from div_of (ne_of_lt h) (by ring), show (1 - s - 1) / s = -1 from div_of (ne_of_lt h) (by ring),
    show (1 - 1 : R) = 0 by ring, show (1 + -1 : R) = 0 by ring]
  exact ⟨none, none⟩

/-- [SYNTH-MODULES-WAVES] A phase wraps into one cycle, and what it loses is the whole cycles in it. A share that rounded up to
    a whole cycle starts the next one. -/
theorem wrapStaysInTheCycle (x : R) :
    0 ≤ wrap x ∧ wrap x < 1 ∧ x = floor x + wrap x ∧ started (1 : R) = 0 ∧ (x < 1 → started x = x) := by
  have kept (y : R) (h : y < 1) : started y = y := by unfold started; rw [if_neg (notLe h)]
  have low : 0 ≤ x - floor x := sub_nonneg (floor_le x)
  have high : x - floor x < 1 := lt_by (sub_pos (lt_floor_add_one x)) (by ring)
  have same : wrap x = x - floor x := by unfold wrap; exact kept _ high
  exact ⟨same ▸ low, same ▸ high, by rw [same]; ring, by unfold started; rw [if_pos (le_refl 1)], kept x⟩

/-- A correction seen from the other end of the cycle. -/
private theorem turned (f g : R → R) (x s : R) (k : 2 * s ≤ 1) :
    (if 1 - x < s then f ((1 - x) / s) else if 1 - s < 1 - x then g ((1 - x - 1) / s) else 0) =
    (if x < s then g (-(x / s)) else if 1 - s < x then f (-((x - 1) / s)) else 0) := by
  have neg (a : R) : -a / s = -(a / s) := by rw [div_eq, div_eq]; ring
  rcases (inferInstance : Decidable (x < s)) with a | a
  · rw [if_neg (c := x < s) a, if_neg (c := 1 - s < 1 - x) (notLt (le_by (sub_nonneg (le_of_not_lt a)) (by ring)))]
    rcases (inferInstance : Decidable (1 - s < x)) with b | b
    · rw [if_neg b, if_neg (notLt (le_by (sub_nonneg (le_of_not_lt b)) (by ring)))]
    · rw [if_pos b, if_pos (lt_by (sub_pos b) (by ring)), show 1 - x = -(x - 1) by ring, neg]
  · rw [if_pos (c := x < s) a, if_pos (c := 1 - s < 1 - x) (lt_by (sub_pos a) (by ring)),
      if_neg (notLt (le_by (add_nonneg (sub_nonneg k) (le_of_lt (sub_pos a))) (by ring))), show 1 - x - 1 = -x by ring, neg]

private theorem blepTurns (x s : R) (k : 2 * s ≤ 1) : blep (1 - x) s = -blep x s := by
  have e := turned (fun a => a + a - a * a - 1) (fun b => b * b + b + b + 1) x s k
  unfold blep
  refine e.trans ?_
  split
  · show -(x / s) * -(x / s) + -(x / s) + -(x / s) + 1 = _; ring
  · split
    · show -((x - 1) / s) + -((x - 1) / s) - -((x - 1) / s) * -((x - 1) / s) - 1 = _; ring
    · ring

private theorem blampTurns (x s : R) (k : 2 * s ≤ 1) : blamp (1 - x) s = blamp x s := by
  have e := turned (fun a => cubed (1 - a)) (fun b => cubed (1 + b)) x s k
  unfold blamp
  refine e.trans ?_
  split
  · show cubed (1 + -(x / s)) = _; rw [show 1 + -(x / s) = 1 - x / s by ring]
  · split
    · show cubed (1 - -((x - 1) / s)) = _; rw [show 1 - -((x - 1) / s) = 1 + (x - 1) / s by ring]
    · rfl

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-OSCILLATORS] The sawtooth is odd about the middle of its cycle, passes through zero at
    its jump, and away from the jump is the plain ramp of Välimäki, Pekonen and Nam's modulo counter. -/
theorem sawIsAnOddRamp (x s : R) (h : 0 < s) (k : 2 * s ≤ 1) :
    saw (1 - x) s = -saw x s ∧ saw 0 s = 0 ∧ (s ≤ x → x ≤ 1 - s → saw x s = 2 * x - 1) := by
  unfold saw
  refine ⟨by rw [blepTurns x s k]; ring, ?_, fun a b => by rw [(blepIsTableOne x s 0 h k (le_refl 0) one_pos).2.2.1 a b]; ring⟩
  have e := (blepIsTableOne x s 0 h k (le_refl 0) one_pos).1
  rw [show (0 : R) * s = 0 by ring] at e
  rw [e]; ring

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-OSCILLATORS] Two sawtooths `width` apart, one taken from the other, make a pulse, and
    their offset of `2 width - 1` makes it exactly 1 high and -1 low. -/
theorem pulseIsTwoSaws (x s w : R) :
    (x < w → pulse x s w = saw (x - w + 1) s - saw x s + (2 * w - 1)) ∧
    (w ≤ x → pulse x s w = saw (x - w) s - saw x s + (2 * w - 1)) := by
  unfold pulse saw
  exact ⟨fun a => by rw [if_pos a]; ring, fun a => by rw [if_neg (notLt a)]; ring⟩

/-- At its falling edge the pulse is midway whichever half it takes. -/
private theorem pulseTie (w s : R) (h : 0 < s) (k : 2 * s ≤ 1) :
    1 + blep w s - blep (w - w + 1) s = -1 + blep w s - blep (w - w) s := by
  have e := (blepIsTableOne w s 0 h k (le_refl 0) one_pos).1
  rw [show (0 : R) * s = 0 by ring] at e
  rw [show w - w + 1 = 1 - 0 by ring, show w - w = 0 by ring, blepTurns 0 s k, e]; ring

/-- Both halves of the triangle agree where they meet. -/
private theorem triangleTie (s : R) (k : 2 * s ≤ 1) :
    4 * (0.5 : R) - 1 + 4 * s * (blamp 0.5 s - blamp (0.5 + 0.5) s) = 3 - 4 * 0.5 + 4 * s * (blamp 0.5 s - blamp (0.5 - 0.5) s) := by
  rw [show (0.5 + 0.5 : R) = 1 - 0 by ring, show (0.5 - 0.5 : R) = 0 by ring, blampTurns 0 s k]; ring

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-OSCILLATORS] Half a cycle on, the triangle is its own opposite, so it has odd harmonics
    alone. It rises from -1 in a straight line, and at its corner the correction lifts it by `4 s / 3`. -/
theorem triangleHasOddHarmonics (x s : R) (h : 0 < s) (k : 4 * s ≤ 1) :
    (0 ≤ x → x < 0.5 → triangle (x + 0.5) s = -triangle x s) ∧ (s ≤ x → x ≤ 0.5 - s → triangle x s = 4 * x - 1) ∧
    3 * (triangle 0 s + 1) = 4 * s := by
  have half : (0 : R) < 0.5 := lt_of_le_ne half_nonneg (fun e => zero_ne_one (R := R) (by
    rw [show (1 : R) = 2 * 0.5 by ring, ← e]; ring))
  have k2 : 2 * s ≤ 1 := le_by (add_nonneg (sub_nonneg k) (add_nonneg (le_of_lt h) (le_of_lt h))) (by ring)
  have quarter : s ≤ 0.5 - s := le_by (mul_nonneg _ _ half_nonneg (sub_nonneg k)) (by ring)
  have quiet (y : R) := (blampIsTableOne y s 0 h k2 (le_refl 0) one_pos).2.2.1
  unfold triangle
  refine ⟨fun a b => ?_, fun a b => ?_, ?_⟩
  · rw [if_neg (notLt (le_by a (by ring))), if_pos b, show x + 0.5 - 0.5 = x by ring]; ring
  · have near : x < 0.5 := lt_le (b := x + s) (lt_by h (by ring)) (le_by (sub_nonneg b) (by ring))
    rw [if_pos near, quiet x a (le_trans _ _ _ b (le_by half_nonneg (by ring))),
      quiet (x + 0.5) (le_trans _ _ _ a (le_by half_nonneg (by ring))) (le_by (sub_nonneg b) (by ring))]; ring
  · have e := (blampIsTableOne x s 0 h k2 (le_refl 0) one_pos).1
    rw [show (0 : R) * s = 0 by ring] at e
    rw [if_pos half, quiet (0 + 0.5) (le_trans _ _ _ quarter (le_by (le_of_lt h) (by ring)))
      (le_by (le_trans _ _ _ (le_of_lt h) quarter) (by ring))]
    rw [show 3 * (4 * 0 - 1 + 4 * s * (blamp 0 s - 0) + 1) = 4 * s * (3 * blamp 0 s) by ring, e]; ring

private theorem unit (a : R) : sine a * sine a ≤ 1 := by
  unfold sine
  generalize (6.283185307179586 : R) * a = b
  exact le_by (square_nonneg (cos b)) (by rw [← sin_sq_add_cos_sq b]; ring)

private theorem within {u : R} (h : u * u ≤ 1) : -1 ≤ u ∧ u ≤ 1 := by
  have top (v : R) (e : v * v ≤ 1) : v ≤ 1 := (le_total v 1).elim id (fun k =>
    of_sub (le_trans _ _ _ (sub_nonneg e) (le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg k) (sub_nonneg k)) (sub_nonneg k)) (by ring))))
  exact ⟨le_by (sub_nonneg (top (-u) (by rw [show -u * -u = u * u by ring]; exact h))) (by ring), top u h⟩

private theorem silentOr (p s m : R) : harmonic p s m * harmonic p s m ≤ 1 := by
  unfold harmonic
  split
  · exact unit _
  · exact le_by zero_le_one (by ring)

/-- [SYNTH-MODULES-WAVES] A sine turns as the sum of two angles does, and a partial is that sine at a whole multiple below half the
    sample rate and silence from exactly there up, so none folds back. -/
theorem partialsStopAtHalfTheRate (a b s m : R) :
    sine (a + b) = sine a * cos (6.283185307179586 * b) + cos (6.283185307179586 * a) * sine b ∧
    (s * m < 0.5 → harmonic a s m = sine (a * m)) ∧ (0.5 ≤ s * m → harmonic a s m = 0) ∧ harmonic a 0.5 1 = 0 := by
  have silent (s m : R) (h : 0.5 ≤ s * m) : harmonic a s m = 0 := by unfold harmonic; rw [if_neg (notLt h)]
  refine ⟨?_, fun h => by unfold harmonic; rw [if_pos h], silent s m, silent 0.5 1 (le_by (le_refl 0) (by ring))⟩
  unfold sine
  rw [show (6.283185307179586 : R) * (a + b) = 6.283185307179586 * a + 6.283185307179586 * b by ring, sin_add]

/-- Shares of two signals that stay within 1. -/
private theorem shared {a u : R} (h : 0 ≤ a) (k : -1 ≤ u ∧ u ≤ 1) : -a ≤ u * a ∧ u * a ≤ a :=
  ⟨le_by (mul_nonneg _ _ h (sub_nonneg k.1)) (by ring), le_by (mul_nonneg _ _ h (sub_nonneg k.2)) (by ring)⟩

private theorem summed {a b c x y z : R} (p : -a ≤ x ∧ x ≤ a) (q : -b ≤ y ∧ y ≤ b) (r : -c ≤ z ∧ z ≤ c) (l : a + b + c ≤ 1) :
    -1 ≤ x + y + z ∧ x + y + z ≤ 1 :=
  ⟨le_by (add_nonneg (add_nonneg (add_nonneg (sub_nonneg p.1) (sub_nonneg q.1)) (sub_nonneg r.1)) (sub_nonneg l)) (by ring),
   le_by (add_nonneg (add_nonneg (add_nonneg (sub_nonneg p.2) (sub_nonneg q.2)) (sub_nonneg r.2)) (sub_nonneg l)) (by ring)⟩

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-PERFORMANCE] Our own timbres. `tone` fades in a straight line from the first mix of
    partials to the second, and no setting of it makes a timbre louder than 1. -/
theorem timbresFadeAndStayInRange (p s t : R) (h : 0 ≤ t) (k : t ≤ 1) :
    glass p s t = (1 - t) * sine p + t * (0.7 * sine p + 0.3 * harmonic p s 3) ∧
    bass p s t = (1 - t) * (0.65 * sine p + 0.1 * harmonic p s 2) + t * (0.65 * sine p + 0.35 * harmonic p s 2) ∧
    hollow p s t = (1 - t) * (0.6 * sine p + 0.1 * harmonic p s 3) +
      t * (0.6 * sine p + 0.25 * harmonic p s 3 + 0.15 * harmonic p s 5) ∧
    (-1 ≤ glass p s t ∧ glass p s t ≤ 1) ∧ (-1 ≤ bass p s t ∧ bass p s t ≤ 1) ∧ (-1 ≤ hollow p s t ∧ hollow p s t ≤ 1) := by
  have base := within (unit p)
  have high (m : R) := within (silentOr p s m)
  have share (c d : Nat) : 0 ≤ t * (Ops.sci c true d : R) := mul_nonneg _ _ h (sci_nonneg c d)
  have rest := sub_nonneg k
  have none : -(0 : R) ≤ 0 ∧ (0 : R) ≤ 0 := ⟨le_by (le_refl 0) (by ring), le_refl 0⟩
  unfold glass bass hollow
  refine ⟨by ring, by ring, by ring, ?_, ?_, ?_⟩
  · have e := summed (shared (a := 1 - t * 0.3) (le_by (add_nonneg (mul_nonneg _ _ rest (sci_nonneg 3 1)) (sci_nonneg 7 1))
      (by show (1 : R) - t * 0.3 - 0 = (1 - t) * 0.3 + 0.7; ring)) base) (shared (share 3 1) (high 3)) none (le_by (le_refl 0) (by show (1 : R) - (1 - t * 0.3 + t * 0.3 + 0) = 0; ring))
    rw [show sine p * (1 - t * 0.3) + harmonic p s 3 * t * 0.3 = sine p * (1 - t * 0.3) + harmonic p s 3 * (t * 0.3) + 0 by ring]
    exact e
  · have e := summed (shared (sci_nonneg 65 2) base) (shared (add_nonneg (sci_nonneg 1 1) (share 25 2)) (high 2)) none
      (le_by (mul_nonneg _ _ rest (sci_nonneg 25 2)) (by show (1 : R) - (0.65 + (0.1 + t * 0.25) + 0) = (1 - t) * 0.25; ring))
    rw [show sine p * 0.65 + harmonic p s 2 * (0.1 + t * 0.25) = sine p * 0.65 + harmonic p s 2 * (0.1 + t * 0.25) + 0 by ring]
    exact e
  · have e := summed (shared (sci_nonneg 6 1) base) (shared (add_nonneg (sci_nonneg 1 1) (share 15 2)) (high 3)) (shared (share 15 2) (high 5))
      (le_by (mul_nonneg _ _ rest (sci_nonneg 3 1)) (by show (1 : R) - (0.6 + (0.1 + t * 0.15) + t * 0.15) = (1 - t) * 0.3; ring))
    rw [show harmonic p s 5 * t * 0.15 = harmonic p s 5 * (t * 0.15) by ring]
    exact e

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-PERFORMANCE] Our own phase modulation by the octave above: the sine turned ahead by the
    octave's own sine, 0.05 to 0.35 of a cycle deep, and never above 1. -/
theorem modulatedIsPhaseModulation (p t : R) :
    modulated p t = sine p * cos (6.283185307179586 * ((0.05 * (1 - t) + 0.35 * t) * sine (2 * p))) +
      cos (6.283185307179586 * p) * sine ((0.05 * (1 - t) + 0.35 * t) * sine (2 * p)) ∧ -1 ≤ modulated p t ∧ modulated p t ≤ 1 := by
  unfold modulated
  refine ⟨?_, within (unit _)⟩
  rw [(partialsStopAtHalfTheRate p _ 0 0).1, show p * 2 = 2 * p by ring,
    show ((0.05 : R) + t * 0.3) = 0.05 * (1 - t) + 0.35 * t by ring]

/-- [SYNTH-MODULES-WAVES] [SYNTH-MODULES-PERFORMANCE] Ring modulation by the seventh partial: a sine at `a` leaves one sideband seven
    fundamentals below it and one above, each at half the level. `warp` fades from the dry signal to them and never adds level. -/
theorem ringMakesTwoSidebands (a dry p w : R) (h : 0 ≤ w) (k : w ≤ 1) (i : -1 ≤ dry ∧ dry ≤ 1) :
    2 * ring (sine a) p 1 = cos (6.283185307179586 * (a - 7 * p)) - cos (6.283185307179586 * (a + 7 * p)) ∧
    ring dry p w = (1 - w) * dry + w * ring dry p 1 ∧ ring dry p 0 = dry ∧ -1 ≤ ring dry p w ∧ ring dry p w ≤ 1 := by
  have side := within (unit (p * 7))
  have part := shared h side
  have gain : -1 ≤ 1 - w + w * sine (p * 7) ∧ 1 - w + w * sine (p * 7) ≤ 1 :=
    ⟨le_by (add_nonneg (add_nonneg (sub_nonneg part.1) (sub_nonneg k)) (sub_nonneg k)) (by ring), le_by (sub_nonneg part.2) (by ring)⟩
  have cross := within (u := dry * (1 - w + w * sine (p * 7))) (by
    have sq {u : R} (e : -1 ≤ u ∧ u ≤ 1) : u * u ≤ 1 := le_by (mul_nonneg _ _ (sub_nonneg e.1) (sub_nonneg e.2)) (by ring)
    generalize 1 - w + w * sine (p * 7) = g at gain ⊢
    exact le_trans _ _ _ (le_by (mul_nonneg _ _ (square_nonneg dry) (sub_nonneg (sq gain))) (by ring)) (sq i))
  unfold ring
  refine ⟨?_, by ring, by ring, cross⟩
  unfold sine
  rw [show (6.283185307179586 : R) * (a - 7 * p) = 6.283185307179586 * a + -(6.283185307179586 * (p * 7)) by ring,
    show (6.283185307179586 : R) * (a + 7 * p) = 6.283185307179586 * a + 6.283185307179586 * (p * 7) by ring, cos_add, cos_add, cos_neg, sin_neg]
  ring

/-- [SYNTH-MODULES-WAVES] MIDI key 69 is A at 440 Hz, every step up multiplies the pitch by the same ratio whatever the key, and
    twelve steps double it; key 57 is the octave below. -/
theorem keysAreEqualSteps (key steps : R) :
    midiFrequency (69 : R) = 440 ∧ 440 * midiFrequency (key + steps) = midiFrequency key * midiFrequency (69 + steps) ∧
    midiFrequency (key + 12) = 2 * midiFrequency key ∧ midiFrequency (57 : R) = 220 := by
  have twelve : (12 : R) ≠ 0 := ne_of_lt (by rw [show (12 : R) = 2 + (2 + 2 + 2 + 2 + 2) by ring]; exact add_pos two_pos (le_of_lt (add_pos (add_pos (add_pos (add_pos two_pos (le_of_lt two_pos)) (le_of_lt two_pos)) (le_of_lt two_pos)) (le_of_lt two_pos))))
  have split (a b : R) : (2 : R) ^ (a + b) = 2 ^ a * 2 ^ b := by
    rw [pow_eq _ _ two_pos, pow_eq _ _ two_pos, pow_eq _ _ two_pos, show (a + b) * log 2 = a * log 2 + b * log 2 by ring, exp_add]
  have none : (2 : R) ^ (0 : R) = 1 := by rw [pow_eq _ _ two_pos, show 0 * log (2 : R) = 0 by ring, exp_zero]
  have once : (2 : R) ^ (1 : R) = 2 := by rw [pow_eq _ _ two_pos, show 1 * log (2 : R) = log 2 by ring, exp_log _ two_pos]
  have apart (a b : R) : (a + b) / 12 = a / 12 + b / 12 := by rw [div_eq, div_eq, div_eq]; ring
  unfold midiFrequency
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [show ((69 : R) - 69) / 12 = 0 from div_of twelve (by ring), none]; ring
  · rw [show key + steps - 69 = (key - 69) + steps by ring, show 69 + steps - 69 = steps by ring, apart, split]; ring
  · rw [show key + 12 - 69 = (key - 69) + 12 by ring, apart, split, show (12 : R) / 12 = 1 from div_of twelve (by ring), once]; ring
  · have back := split (-1) 1
    rw [show (-1 + 1 : R) = 0 by ring, none, once] at back
    rw [show ((57 : R) - 69) / 12 = -1 from div_of twelve (by ring), show (440 : R) * 2 ^ (-1 : R) = 220 * (2 ^ (-1 : R) * 2) by ring, ← back]; ring

/-- [SYNTH-MODULES-WAVES] Our own controls. A wave from -1 to 1 becomes a control from 0 to 1, turned over when the wave is; a
    control of 0 and 1 puts the cutoff at 1 Hz and where it was set, and it moves evenly between. -/
theorem controlsReachBothEnds (x c : R) :
    unipolar (-1 : R) = 0 ∧ unipolar (1 : R) = 1 ∧ unipolar (-x) = 1 - unipolar x ∧
    controlledCutoff c x = (1 - x) * 1 + x * c := by
  have n : (2 : R) ≠ 0 := ne_of_lt two_pos
  unfold unipolar controlledCutoff
  refine ⟨div_of n (by ring), div_of n (by ring), div_of n ?_, by ring⟩
  rw [show (1 - (x + 1) / 2) * 2 = 2 - (x + 1) / 2 * 2 by ring, div_mul n]; ring

/-- At the last sample both branches are silent. -/
private theorem releaseGainTie (d : R) : (1 - 1 : R) / (d - 1) = 0 := by rw [div_eq]; ring

/-- [SYNTH-MODULES-WAVES] Our own release: full on the first of its `d` samples, an equal step lower on each one after, and silent on the last. -/
theorem releaseFallsToSilence (r d : R) (h : 1 < d) :
    releaseGain d d = 1 ∧ (r ≤ 1 → releaseGain r d = 0) ∧ (1 ≤ r → releaseGain (r + 1) d = releaseGain r d + 1 / (d - 1)) := by
  have n := ne_of_lt (sub_pos h)
  have up (x : R) (k : 1 ≤ x) : releaseGain x d = (x - 1) / (d - 1) := by
    unfold releaseGain
    rcases (inferInstance : Decidable (x ≤ 1)) with a | a
    · rw [if_neg a]
    · rw [if_pos a, le_antisymm _ _ a k, releaseGainTie]
  refine ⟨by rw [up d (le_of_lt h)]; exact div_of n (by ring), fun k => by unfold releaseGain; rw [if_pos k], fun k => ?_⟩
  rw [up r k, up (r + 1) (le_trans _ _ _ k (le_by zero_le_one (by ring)))]
  refine div_of n ?_
  rw [show ((r - 1) / (d - 1) + 1 / (d - 1)) * (d - 1) = (r - 1) / (d - 1) * (d - 1) + 1 / (d - 1) * (d - 1) by ring, div_mul n, div_mul n]; ring
