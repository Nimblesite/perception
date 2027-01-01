import Order
import Formula_modulator_math
/- Exact properties of src/synth/src/modulator_math.lean [SYNTH-MODULES-MODULATORMATH].
   Sources: Puckette, Continuous and discontinuous control changes; Smith, One-Pole; Toussaint 2005;
   MIDI 1.0; Beyer and Schwefel 2002. -/
open Field Elementary Exact
namespace Exact.synth.ModulatorMath
variable {R : Type} [Elementary R]

private theorem le_max_l (a b : R) : a ≤ max a b := by
  change a ≤ if a ≤ b then b else a
  split
  · assumption
  · exact le_refl a

private theorem le_max_r (a b : R) : b ≤ max a b := by
  change b ≤ if a ≤ b then b else a
  split
  · exact le_refl b
  · exact le_of_lt (lt_of_not_le a b ‹¬ a ≤ b›)

private theorem min_le_l (a b : R) : min a b ≤ a := by
  change (if a ≤ b then a else b) ≤ a
  split
  · exact le_refl a
  · exact le_of_lt (lt_of_not_le a b ‹¬ a ≤ b›)

private theorem min_le_r (a b : R) : min a b ≤ b := by
  change (if a ≤ b then a else b) ≤ b
  split
  · assumption
  · exact le_refl b

private theorem le_min_of {a b c : R} (ha : c ≤ a) (hb : c ≤ b) : c ≤ min a b := by
  change c ≤ if a ≤ b then a else b
  split
  · exact ha
  · exact hb

private theorem max_le_of {a b c : R} (ha : a ≤ c) (hb : b ≤ c) : max a b ≤ c := by
  change (if a ≤ b then b else a) ≤ c
  split
  · exact hb
  · exact ha

private theorem max_eq_r {a b : R} (h : a ≤ b) : max a b = b := by
  change (if a ≤ b then b else a) = b; rw [if_pos h]

private theorem max_eq_l {a b : R} (h : b ≤ a) : max a b = a := by
  change (if a ≤ b then b else a) = a
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm b a h k
  · rw [if_neg k]

private theorem min_eq_l {a b : R} (h : a ≤ b) : min a b = a := by
  change (if a ≤ b then a else b) = a; rw [if_pos h]

private theorem min_eq_r {a b : R} (h : b ≤ a) : min a b = b := by
  change (if a ≤ b then a else b) = b
  by_cases k : a ≤ b
  · rw [if_pos k]; exact le_antisymm a b k h
  · rw [if_neg k]

private theorem three_pos : (0 : R) < 3 := by
  rw [show (3 : R) = 1 + 2 by ring]; exact add_pos one_pos (le_of_lt two_pos)

private theorem nine_pos : (0 : R) < 9 := by
  rw [show (9 : R) = 3 * 3 by ring]; exact mul_pos three_pos three_pos

private theorem twentyfour_pos : (0 : R) < 24 := by
  rw [show (24 : R) = 2 * (2 * (2 * 3)) by ring]
  exact mul_pos two_pos (mul_pos two_pos (mul_pos two_pos three_pos))

private theorem sixty_pos : (0 : R) < 60 := by
  rw [show (60 : R) = 2 * (2 * (3 * (2 + 3))) by ring]
  exact mul_pos two_pos (mul_pos two_pos (mul_pos three_pos (add_pos two_pos (le_of_lt three_pos))))

/-- [SYNTH-MODULES-ENVELOPES] [SYNTH-MODULES-MODULATORMATH] Every linear ADSR stage stays within `[0, 1]` and moves
    by at most one sample step (`step`), clamping cleanly at `1`, `sustain` and `0`, so the level never jumps. -/
theorem envelopeNeverJumps (level sustain step : R)
    (l0 : 0 ≤ level) (l1 : level ≤ 1) (sl : sustain ≤ level) (hs : 0 ≤ step) :
    attackLevel level 0 = level ∧
    attackLevel (0 : R) (0.5 : R) = 0.5 ∧
    level ≤ attackLevel level step ∧ attackLevel level step ≤ 1 ∧
    attackLevel level step - level ≤ step ∧
    attackLevel 1 step = 1 ∧
    decayLevel level sustain 0 = level ∧
    decayLevel (1 : R) (0 : R) (0.5 : R) = 0.5 ∧
    sustain ≤ decayLevel level sustain step ∧ decayLevel level sustain step ≤ level ∧
    level - decayLevel level sustain step ≤ step ∧
    decayLevel sustain sustain step = sustain ∧
    0 ≤ releaseLevel level step ∧ releaseLevel level step ≤ level ∧
    level - releaseLevel level step ≤ step ∧ releaseLevel 0 step = 0 ∧
    releaseLevel (1 : R) (0.5 : R) = 0.5 := by
  have aUp : min 1 (level + step) ≤ level + step := min_le_r _ _
  have dDn : level - step ≤ max sustain (level - step) := le_max_r _ _
  have rDn : level - step ≤ max 0 (level - step) := le_max_r _ _
  have zRel : (0 : R) - step ≤ 0 := le_by hs (by ring)
  have sDec : sustain - step ≤ sustain := le_by hs (by ring)
  have oAtk : (1 : R) ≤ 1 + step := le_by hs (by ring)
  have halfLe1 : (0.5 : R) ≤ 1 := le_by half_nonneg (by ring)
  unfold attackLevel decayLevel releaseLevel
  refine ⟨by rw [show level + 0 = level by ring, min_eq_r l1],
    by rw [show (0 : R) + 0.5 = 0.5 by ring, min_eq_r halfLe1],
    le_min_of l1 (le_by hs (by ring)), min_le_l _ _,
    le_by (sub_nonneg aUp) (by ring), min_eq_l oAtk,
    by rw [show level - 0 = level by ring, max_eq_r sl],
    by rw [show (1 : R) - 0.5 = 0.5 by ring, max_eq_r half_nonneg],
    le_max_l _ _, max_le_of sl (le_by hs (by ring)),
    le_by (sub_nonneg dDn) (by ring), max_eq_l sDec,
    le_max_l _ _, max_le_of l0 (le_by hs (by ring)),
    le_by (sub_nonneg rDn) (by ring), max_eq_l zRel,
    by rw [show (1 : R) - 0.5 = 0.5 by ring, max_eq_r half_nonneg]⟩

/-- [SYNTH-MODULES-ENVELOPEMODULES] [SYNTH-MODULES-MODULATORMATH] Velocity weighting stays inside `[1 - amount, 1]`
    (subset of `[0, 1]`), passes unity at `amount = 0`, and equals `velocity` at `amount = 1`. -/
theorem velocityWeightUnit (amount velocity : R) (a0 : 0 ≤ amount) (a1 : amount ≤ 1)
    (v0 : 0 ≤ velocity) (v1 : velocity ≤ 1) :
    1 - amount ≤ velocityWeight amount velocity ∧ velocityWeight amount velocity ≤ 1 ∧
    0 ≤ velocityWeight amount velocity ∧
    velocityWeight 0 velocity = 1 ∧ velocityWeight 1 velocity = velocity := by
  unfold velocityWeight
  refine ⟨le_by (mul_nonneg _ _ a0 v0) (by ring),
    le_by (mul_nonneg _ _ a0 (sub_nonneg v1)) (by ring),
    le_trans _ _ _ (sub_nonneg a1) (le_by (mul_nonneg _ _ a0 v0) (by ring)), by ring, by ring⟩

/-- [SYNTH-MODULES-MULTIENVELOPES] [SYNTH-MODULES-MACROS] [SYNTH-MODULES-MODULATORMATH] For every positive exponent
    and `t ∈ (0, 1]`, `curvePower` stays inside `[0, 1]` (equalling `1` at `t = 1` and `t` at exponent `1`), and
    `curveBlend` keeps every curved segment inside `[low, high]`. -/
theorem multiEnvelopeCurveUnit (fromLevel target low high t exponent : R)
    (fl : low ≤ fromLevel) (fh : fromLevel ≤ high) (tl : low ≤ target) (th : target ≤ high)
    (t0 : 0 < t) (t1 : t ≤ 1) (hp : 0 < exponent) :
    curvePower 1 exponent = 1 ∧
    0 ≤ curvePower t exponent ∧ curvePower t exponent ≤ 1 ∧
    curvePower t 1 = t ∧
    curvePower 2 exponent = 1 ∧
    curveBlend fromLevel target 0 = fromLevel ∧ curveBlend fromLevel target 1 = target ∧
    low ≤ curveBlend fromLevel target (curvePower t exponent) ∧
    curveBlend fromLevel target (curvePower t exponent) ≤ high := by
  have log1 : log (1 : R) = 0 := by rw [← exp_zero, log_exp]
  have logLe0 : log t ≤ 0 := by
    by_cases h : log t ≤ 0
    · exact h
    · have gt0 : 0 < log t := lt_of_not_le _ _ h
      have eLe : exp (log t) ≤ exp 0 := by rw [exp_log t t0, exp_zero]; exact t1
      have eGt : exp 0 ≤ exp (log t) := exp_mono _ _ (le_of_lt gt0)
      have eEq : exp (log t) = exp 0 := le_antisymm _ _ eLe eGt
      have zEq : log t = 0 := by rw [← log_exp (log t), eEq, log_exp]
      exact absurd zEq (ne_of_lt gt0)
  have prodLe0 : exponent * log t ≤ 0 := by
    have nLog : 0 ≤ -log t := le_by (sub_nonneg logLe0) (by ring)
    exact le_by (mul_nonneg _ _ (le_of_lt hp) nLog) (by ring)
  have p0 : 0 ≤ curvePower t exponent := by
    unfold curvePower; rw [min_eq_r t1]; exact le_of_lt (exp_pos _)
  have p1 : curvePower t exponent ≤ 1 := by
    unfold curvePower; rw [min_eq_r t1, ← exp_zero]; exact exp_mono _ _ prodLe0
  have oneLe2 : (1 : R) ≤ 2 := le_by zero_le_one (by ring)
  refine ⟨by unfold curvePower; rw [min_eq_l (le_refl 1), log1, show exponent * 0 = 0 by ring, exp_zero],
    p0, p1,
    by unfold curvePower; rw [min_eq_r t1, one_mul, exp_log t t0],
    by unfold curvePower; rw [min_eq_l oneLe2, log1, show exponent * 0 = 0 by ring, exp_zero],
    by unfold curveBlend; ring, by unfold curveBlend; ring, ?_, ?_⟩
  · unfold curveBlend
    exact le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg p1) (sub_nonneg fl)) (mul_nonneg _ _ p0 (sub_nonneg tl))) (by ring)
  · unfold curveBlend
    exact le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg p1) (sub_nonneg fh)) (mul_nonneg _ _ p0 (sub_nonneg th))) (by ring)

/-- [SYNTH-MODULES-ENVELOPEFOLLOWERS] [SYNTH-MODULES-MODULATORMATH] Envelope-follower output stays within `[0, 1]`,
    passes in-range values unchanged, and clamps out-of-range inputs to `0` and `1`. -/
theorem followerUnitBounded (x lo hi : R) (x0 : 0 ≤ x) (x1 : x ≤ 1) (hLo : lo ≤ 0) (hHi : 1 ≤ hi) :
    0 ≤ unitClip x ∧ unitClip x ≤ 1 ∧ unitClip x = x ∧ unitClip lo = 0 ∧ unitClip hi = 1 := by
  unfold unitClip
  refine ⟨le_min_of zero_le_one (le_max_l _ _), min_le_l _ _,
    by rw [max_eq_r x0, min_eq_r x1],
    by rw [max_eq_l hLo, min_eq_r zero_le_one],
    by rw [max_eq_r (le_trans _ _ _ zero_le_one hHi), min_eq_l hHi]⟩

/-- [SYNTH-MODULES-LFOSHAPES] [SYNTH-MODULES-MODULATORMATH] Every unipolar LFO shape (sine, triangle, downward ramp,
    square and smoothed random drift) stays within `[0, 1]` and matches its boundary values. -/
theorem lfoShapesUnit (w width a b : R) (w0 : 0 ≤ w) (w1 : w ≤ 1) (wdPos : 0 < width)
    (a0 : 0 ≤ a) (a1 : a ≤ 1) (b0 : 0 ≤ b) (b1 : b ≤ 1) :
    0 ≤ lfoSine w ∧ lfoSine w ≤ 1 ∧ lfoSine (0 : R) = 0.5 ∧
    lfoSine (2 * w) - 0.5 = sin (6.283185307179586 * w) * cos (6.283185307179586 * w) ∧
    0 ≤ lfoTriangle w ∧ lfoTriangle w ≤ 1 ∧ lfoTriangle (0 : R) = 0 ∧ lfoTriangle (0.5 : R) = 1 ∧ lfoTriangle (1 : R) = 0 ∧
    0 ≤ lfoRampDown w ∧ lfoRampDown w ≤ 1 ∧ lfoRampDown (0 : R) = 1 ∧ lfoRampDown (1 : R) = 0 ∧
    0 ≤ lfoSquare w width ∧ lfoSquare w width ≤ 1 ∧ lfoSquare 0 width = 1 ∧ lfoSquare width width = 0 ∧
    0 ≤ lfoDrift a b w ∧ lfoDrift a b w ≤ 1 ∧ lfoDrift a b 0 = a ∧ lfoDrift a b 1 = b := by
  have sSq : sin (6.283185307179586 * w) * sin (6.283185307179586 * w) ≤ 1 :=
    le_by (square_nonneg (cos (6.283185307179586 * w))) (by rw [← sin_sq_add_cos_sq]; ring)
  have sLe1 : sin (6.283185307179586 * w) ≤ 1 := by
    by_cases h : sin (6.283185307179586 * w) ≤ 1
    · exact h
    · have gt1 : 1 < sin (6.283185307179586 * w) := lt_of_not_le _ _ h
      have p1 : 0 < sin (6.283185307179586 * w) + 1 := add_pos (lt_le one_pos (le_of_lt gt1)) zero_le_one
      have bad : 0 < sin (6.283185307179586 * w) * sin (6.283185307179586 * w) - 1 := lt_by (mul_pos (sub_pos gt1) p1) (by ring)
      exact absurd (sub_nonneg sSq) (not_le_of_lt _ _ (lt_by bad (by ring)))
  have sGeN1 : -1 ≤ sin (6.283185307179586 * w) := by
    by_cases h : -1 ≤ sin (6.283185307179586 * w)
    · exact h
    · have ltN1 : sin (6.283185307179586 * w) < -1 := lt_of_not_le _ _ h
      have p1 : 0 < -1 - sin (6.283185307179586 * w) := sub_pos ltN1
      have p2 : 0 < 1 - sin (6.283185307179586 * w) := lt_by (add_pos p1 (le_of_lt two_pos)) (by ring)
      have bad : 0 < sin (6.283185307179586 * w) * sin (6.283185307179586 * w) - 1 := lt_by (mul_pos p1 p2) (by ring)
      exact absurd (sub_nonneg sSq) (not_le_of_lt _ _ (lt_by bad (by ring)))
  have sPlus1 : 0 ≤ sin (6.283185307179586 * w) + 1 := le_by (sub_nonneg sGeN1) (by ring)
  have absLe1 : abs (2 * w - 1) ≤ 1 := by
    rcases le_total 0 (2 * w - 1) with hp | hn
    · rw [abs_nonneg_eq _ hp]; exact le_by (add_nonneg (sub_nonneg w1) (sub_nonneg w1)) (by ring)
    · rw [abs_neg_eq _ hn]; exact le_by (add_nonneg w0 w0) (by ring)
  have absGe0 : 0 ≤ abs (2 * w - 1) := by
    rcases le_total 0 (2 * w - 1) with hp | hn
    · rw [abs_nonneg_eq _ hp]; exact hp
    · rw [abs_neg_eq _ hn]; exact le_by (sub_nonneg hn) (by ring)
  have notSelf : ¬ width < width := fun k => not_le_of_lt _ _ k (le_refl _)
  have neg1Le0 : (-1 : R) ≤ 0 := le_by zero_le_one (by ring)
  unfold lfoSine lfoTriangle lfoRampDown lfoSquare lfoDrift
  refine ⟨le_by (mul_nonneg _ _ half_nonneg sPlus1) (by ring),
    le_by (mul_nonneg _ _ half_nonneg (sub_nonneg sLe1)) (by ring),
    by rw [show (6.283185307179586 : R) * (0 : R) = 0 by ring, sin_zero]; ring,
    by rw [show (6.283185307179586 : R) * (2 * w) = 6.283185307179586 * w + 6.283185307179586 * w by ring, sin_add]; ring,
    sub_nonneg absLe1, le_by absGe0 (by ring),
    by rw [show (2 : R) * (0 : R) - 1 = -1 by ring, abs_neg_eq _ neg1Le0]; ring,
    by rw [show (2 : R) * (0.5 : R) - 1 = 0 by ring, abs_nonneg_eq _ (le_refl 0)]; ring,
    by rw [show (2 : R) * (1 : R) - 1 = 1 by ring, abs_nonneg_eq _ zero_le_one]; ring,
    sub_nonneg w1, le_by w0 (by ring), by ring, by ring,
    ?_, ?_, if_pos wdPos, if_neg notSelf,
    le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg w1) a0) (mul_nonneg _ _ w0 b0)) (by ring),
    le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg w1) (sub_nonneg a1)) (mul_nonneg _ _ w0 (sub_nonneg b1))) (by ring),
    by ring, by ring⟩
  · split
    · exact zero_le_one
    · exact le_refl 0
  · split
    · exact le_refl 1
    · exact zero_le_one

/-- [SYNTH-MODULES-SMOOTHERS] [SYNTH-MODULES-MODULATORMATH] Smith, One-Pole: each smoother step multiplies the
    remaining distance to `target` by exact `exp(-1 / (time * rate)) ∈ [0, 1]`, so after `N = time * rate` samples
    the residual is `exp(-1)` (`1 - e⁻¹ ≈ 63.2%` of the step completed), and the level stays inside `[low, high]`. -/
theorem smootherDecayRate (held target low high time rate : R)
    (hl : low ≤ held) (hh : held ≤ high) (tl : low ≤ target) (th : target ≤ high)
    (ht : 0 < time) (hr : 0 < rate) :
    onePoleStep held target time rate - target = exp (-1 / (time * rate)) * (held - target) ∧
    onePoleStep held target 1 1 - target = exp (-1) * (held - target) ∧
    0 ≤ exp (-1 / (time * rate)) ∧ exp (-1 / (time * rate)) ≤ 1 ∧
    low ≤ onePoleStep held target time rate ∧ onePoleStep held target time rate ≤ high := by
  have kPos : 0 < exp (-1 / (time * rate)) := exp_pos _
  have invP : 0 < inv (time * rate) := inv_pos (mul_pos ht hr)
  have negLe0 : -1 / (time * rate) ≤ 0 := by
    rw [div_eq]; exact le_by (le_of_lt invP) (by ring)
  have kLe1 : exp (-1 / (time * rate)) ≤ 1 := by
    have e := exp_mono (-1 / (time * rate)) 0 negLe0
    rw [exp_zero] at e; exact e
  have k0 : 0 ≤ exp (-1 / (time * rate)) := le_of_lt kPos
  have div1 : (-1 : R) / (1 * 1) = -1 := div_of (fun e => zero_ne_one (by rw [show (1 : R) = 1 * 1 by ring, e])) (by ring)
  unfold onePoleStep
  refine ⟨by ring, by rw [div1]; ring, k0, kLe1,
    le_by (add_nonneg (mul_nonneg _ _ k0 (sub_nonneg hl)) (mul_nonneg _ _ (sub_nonneg kLe1) (sub_nonneg tl))) (by ring),
    le_by (add_nonneg (mul_nonneg _ _ k0 (sub_nonneg hh)) (mul_nonneg _ _ (sub_nonneg kLe1) (sub_nonneg th))) (by ring)⟩

/-- [SYNTH-MODULES-STEPSEQUENCERS] [SYNTH-MODULES-MODULATORMATH] Rational step position advances linearly with
    absolute frame count (zero cumulative drift across arbitrary block splits) and advances by exact `1` step after
    `60 * rate * count / (tempo * divisor)` samples. -/
theorem stepSequencerZeroDrift (startSec a b rate tempo divisor count : R)
    (hr : 0 < rate) (ht : 0 < tempo) (hd : 0 < divisor) (hc : 0 < count) :
    stepPosition 0 0 rate tempo divisor count = 0 ∧
    stepPosition (startSec + 1) 0 rate tempo divisor count - stepPosition startSec 0 rate tempo divisor count =
      (tempo * divisor) / (60 * count) ∧
    stepPosition startSec (a + b) rate tempo divisor count - stepPosition startSec a rate tempo divisor count =
      (b * tempo * divisor) / (60 * rate * count) ∧
    stepPosition startSec ((60 * rate * count) / (tempo * divisor)) rate tempo divisor count =
      stepPosition startSec 0 rate tempo divisor count + 1 := by
  have p60 : (0 : R) < 60 := sixty_pos
  have c60 : (60 : R) * count ≠ 0 := mul_ne (ne_of_lt p60) (ne_of_lt hc)
  have den : (60 : R) * rate * count ≠ 0 := mul_ne (mul_ne (ne_of_lt p60) (ne_of_lt hr)) (ne_of_lt hc)
  have td : tempo * divisor ≠ 0 := mul_ne (ne_of_lt ht) (ne_of_lt hd)
  unfold stepPosition
  refine ⟨div_of den (by ring), ?_, ?_, ?_⟩
  · refine (div_of c60 ?_).symm
    have d1 : (((startSec + 1) * rate + 0) * tempo * divisor) / (60 * rate * count) -
      ((startSec * rate + 0) * tempo * divisor) / (60 * rate * count) = (rate * tempo * divisor) / (60 * rate * count) := by
      rw [div_eq, div_eq, div_eq]; ring
    rw [d1]
    have eq2 : (rate * tempo * divisor) / (60 * rate * count) * (60 * rate * count) = rate * tempo * divisor := div_mul den
    have eq3 : (rate * tempo * divisor) / (60 * rate * count) * (60 * count) * rate = (tempo * divisor) * rate := by
      rw [show (rate * tempo * divisor) / (60 * rate * count) * (60 * count) * rate =
        (rate * tempo * divisor) / (60 * rate * count) * (60 * rate * count) by ring, eq2]; ring
    have cancelR : ∀ x y : R, x * rate = y * rate → x = y := fun x y h => by
      have k2 : x * rate * inv rate = y * rate * inv rate := congrArg (· * inv rate) h
      rw [mul_assoc, mul_assoc, mul_inv _ (ne_of_lt hr), mul_comm x 1, mul_comm y 1, one_mul, one_mul] at k2; exact k2
    exact cancelR _ _ eq3
  · rw [div_eq, div_eq, div_eq]; ring
  · have stepMul : (60 * rate * count) / (tempo * divisor) * (tempo * divisor) = 60 * rate * count := div_mul td
    have key : ((startSec * rate + 60 * rate * count / (tempo * divisor)) * tempo * divisor) =
      (startSec * rate + 0) * tempo * divisor + 60 * rate * count := by
      rw [show ((startSec * rate + 60 * rate * count / (tempo * divisor)) * tempo * divisor) =
        startSec * rate * tempo * divisor + 60 * rate * count / (tempo * divisor) * (tempo * divisor) by ring, stepMul]; ring
    rw [key, div_eq, div_eq, mul_comm ((startSec * rate + 0) * tempo * divisor + 60 * rate * count),
      mul_add, mul_comm (inv (60 * rate * count)), mul_comm (inv (60 * rate * count)), mul_inv _ den]

/-- [SYNTH-MODULES-ARPEGGIATORS] [SYNTH-MODULES-MODULATORMATH] Even arpeggiator steps land on exact `stepIndex * stepLen`
    with zero cumulative drift, and swing offsets an odd step by exact `swing * stepLen`. -/
theorem arpZeroDrift (k stepLen swing : R) :
    arpPosition k stepLen 0 = k * stepLen ∧
    arpPosition (k + 1) stepLen 0 - arpPosition k stepLen 0 = stepLen ∧
    arpPosition k stepLen swing - arpPosition k stepLen 0 = swing * stepLen := by
  unfold arpPosition; exact ⟨by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-MIDICLOCKS] [SYNTH-MODULES-MODULATORMATH] MIDI 1.0: 24 clock ticks span exactly one beat
    (`60 * rate / bpm` samples) for every clock index `k`, with zero cumulative drift. -/
theorem midiClock24PpqnZeroDrift (k bpm rate : R) (hb : 0 < bpm) :
    clockTickPosition 0 bpm rate = 0 ∧
    clockTickPosition (k + 24) bpm rate - clockTickPosition k bpm rate = (60 * rate) / bpm := by
  have p24 : (0 : R) < 24 := twentyfour_pos
  have den : (24 : R) * bpm ≠ 0 := mul_ne (ne_of_lt p24) (ne_of_lt hb)
  unfold clockTickPosition
  refine ⟨div_of den (by ring), ?_⟩
  refine (div_of (ne_of_lt hb) ?_).symm
  have eq1 : ((k + 24) * 60 * rate) / (24 * bpm) - (k * 60 * rate) / (24 * bpm) = (24 * 60 * rate) / (24 * bpm) := by
    rw [div_eq, div_eq, div_eq]; ring
  rw [eq1]
  have eq2 : (24 * 60 * rate) / (24 * bpm) * (24 * bpm) = 24 * 60 * rate := div_mul den
  have eq3 : (24 * 60 * rate) / (24 * bpm) * bpm * 24 = (60 * rate) * 24 := by
    rw [show (24 * 60 * rate) / (24 * bpm) * bpm * 24 = (24 * 60 * rate) / (24 * bpm) * (24 * bpm) by ring, eq2]; ring
  have cancel24 : ∀ x y : R, x * 24 = y * 24 → x = y := fun x y h => by
    have k2 : x * 24 * inv (24 : R) = y * 24 * inv (24 : R) := congrArg (· * inv (24 : R)) h
    rw [mul_assoc, mul_assoc, mul_inv _ (ne_of_lt p24), mul_comm x 1, mul_comm y 1, one_mul, one_mul] at k2; exact k2
  exact cancel24 _ _ eq3

/-- [SYNTH-MODULES-MODULATIONS] [SYNTH-MODULES-MODULATORMATH] Every modulated parameter value is clamped inside its
    declared `[low, high]` bounds, leaves an in-range base value unchanged at zero offset, and hits both rails. -/
theorem modulationClamped (base offset low high : R) (lh : low ≤ high) (bl : low ≤ base) (bh : base ≤ high) :
    low ≤ clampedMod base offset low high ∧ clampedMod base offset low high ≤ high ∧
    clampedMod base 0 low high = base ∧
    clampedMod low (high - low) low high = high ∧
    clampedMod low (-1) low high = low ∧ clampedMod high 1 low high = high := by
  have n1 : low + -1 ≤ low := le_by zero_le_one (by ring)
  have p1 : high ≤ high + 1 := le_by zero_le_one (by ring)
  unfold clampedMod
  refine ⟨le_min_of lh (le_max_l _ _), min_le_l _ _,
    by rw [show base + 0 = base by ring, max_eq_r bl, min_eq_r bh],
    by rw [show low + (high - low) = high by ring, max_eq_r lh, min_eq_l (le_refl high)],
    by rw [max_eq_l n1, min_eq_r lh],
    by rw [max_eq_r (le_trans _ _ _ lh p1), min_eq_l p1]⟩

/-- [SYNTH-MODULES-CHORDENGINES] [SYNTH-MODULES-FITTING] [SYNTH-MODULES-MODULATORMATH] Selecting the lower cost never
    increases voice-leading motion or best-fit loss, and returns the smaller of the two candidates. -/
theorem minimumMotionAndMonotoneFit (prev cand : R) :
    lesserCost prev cand ≤ prev ∧ lesserCost prev cand ≤ cand ∧
    (cand ≤ prev → lesserCost prev cand = cand) ∧ (prev ≤ cand → lesserCost prev cand = prev) := by
  unfold lesserCost
  exact ⟨min_le_l _ _, min_le_r _ _, fun h => min_eq_r h, fun h => min_eq_l h⟩

/-- [SYNTH-MODULES-FORMULAS] [SYNTH-MODULES-MODULATORMATH] Floored remainder stays in `[0, b)` for every positive
    divisor `b`, stays in `(b, 0]` for every negative divisor `b`, and differs from `a` by the exact integer multiple
    `b * floor (a / b)` (so octave folding with `b = 12` lands in `[0, 12)` or `(115, 127]`, inside `[0, 127]`). -/
theorem flooredModInRange (a b : R) :
    flooredMod a b + b * floor (a / b) = a ∧
    (0 < b → 0 ≤ flooredMod a b ∧ flooredMod a b < b) ∧
    (b < 0 → b < flooredMod a b ∧ flooredMod a b ≤ 0) := by
  unfold flooredMod
  refine ⟨by ring, fun hb => ?_, fun hb => ?_⟩
  · have hLe : floor (a / b) ≤ a / b := floor_le (a / b)
    have hLt : a / b < floor (a / b) + 1 := lt_floor_add_one (a / b)
    have bNe : b ≠ 0 := ne_of_lt hb
    have m1 : 0 ≤ b * (a / b - floor (a / b)) := mul_nonneg _ _ (le_of_lt hb) (sub_nonneg hLe)
    have m2 : 0 < b * (floor (a / b) + 1 - a / b) := mul_pos hb (sub_pos hLt)
    have bMul : b * (a / b) = a := by rw [mul_comm, div_mul bNe]
    exact ⟨le_by m1 (by rw [show b * (a / b - floor (a / b)) = b * (a / b) - b * floor (a / b) by ring, bMul]; ring),
      lt_by m2 (by rw [show b * (floor (a / b) + 1 - a / b) = b * floor (a / b) + b - b * (a / b) by ring, bMul]; ring)⟩
  · have hLe : floor (a / b) ≤ a / b := floor_le (a / b)
    have hLt : a / b < floor (a / b) + 1 := lt_floor_add_one (a / b)
    have nbPos : 0 < -b := lt_by (sub_pos hb) (by ring)
    have bNe : b ≠ 0 := fun e => not_le_of_lt _ _ hb (by rw [e]; exact le_refl 0)
    have m1 : 0 < (-b) * (floor (a / b) + 1 - a / b) := mul_pos nbPos (sub_pos hLt)
    have m2 : 0 ≤ (-b) * (a / b - floor (a / b)) := mul_nonneg _ _ (le_of_lt nbPos) (sub_nonneg hLe)
    have bMul : b * (a / b) = a := by rw [mul_comm, div_mul bNe]
    exact ⟨lt_by m1 (by rw [show (-b) * (floor (a / b) + 1 - a / b) = -(b * floor (a / b) + b - b * (a / b)) by ring, bMul]; ring),
      le_by m2 (by rw [show (-b) * (a / b - floor (a / b)) = -(b * (a / b) - b * floor (a / b)) by ring, bMul]; ring)⟩

/-- [SYNTH-MODULES-FITMATH] [SYNTH-MODULES-MODULATORMATH] Evolution-strategy step adaptation strictly grows a positive
    step on improvement (`* 1.5`), strictly shrinks it on failure or zero (`* 0.82`), and stays positive. -/
theorem evolutionStepAdapt (step improved : R) (hs : 0 < step) :
    (0 < improved → step < esStepAdapt step improved ∧ esStepAdapt step improved = step * 1.5) ∧
    (improved ≤ 0 → 0 < esStepAdapt step improved ∧ esStepAdapt step improved < step ∧ esStepAdapt step improved = step * 0.82) ∧
    esStepAdapt step 0 = step * 0.82 := by
  have p05 : (0 : R) < 0.5 := by
    have ne5 : (0.5 : R) ≠ 0 := fun e => zero_ne_one (by rw [show (1 : R) = 2 * 0.5 by ring, e]; ring)
    exact lt_of_le_ne half_nonneg ne5.symm
  have ne01 : (0.1 : R) ≠ 0 := fun e => zero_ne_one (by rw [show (1 : R) = 10 * 0.1 by ring, e]; ring)
  have ne3 : (0.3 : R) ≠ 0 := by
    rw [show (0.3 : R) = 3 * 0.1 by ring]
    exact mul_ne (ne_of_lt three_pos) ne01
  have p018 : (0 : R) < 0.18 := by
    have s : (0 : R) < 0.3 * 0.3 := lt_of_le_ne (square_nonneg _) (fun e => mul_ne ne3 ne3 e.symm)
    rw [show (0.18 : R) = 0.3 * 0.3 + 0.3 * 0.3 by ring]; exact add_pos s (le_of_lt s)
  have ne9 : (0.9 : R) ≠ 0 := by
    rw [show (0.9 : R) = 9 * 0.1 by ring]
    exact mul_ne (ne_of_lt nine_pos) ne01
  have p082 : (0 : R) < 0.82 := by
    have s : (0 : R) < 0.9 * 0.9 := lt_of_le_ne (square_nonneg _) (fun e => mul_ne ne9 ne9 e.symm)
    rw [show (0.82 : R) = 0.9 * 0.9 + 0.1 * 0.1 by ring]; exact add_pos s (square_nonneg _)
  have notZeroGt : ¬ (0 : R) > 0 := fun k => not_le_of_lt _ _ k (le_refl 0)
  unfold esStepAdapt
  refine ⟨fun h => ⟨by rw [if_pos h]; exact lt_by (mul_pos hs p05) (by ring), if_pos h⟩,
    fun h => by
      have nh : ¬ improved > 0 := fun k => not_le_of_lt _ _ k h
      rw [if_neg nh]
      exact ⟨mul_pos hs p082, lt_by (mul_pos hs p018) (by ring), rfl⟩,
    if_neg notZeroGt⟩

/-- [SYNTH-MODULES-EUCLIDEANRHYTHMS] [SYNTH-MODULES-MODULATORMATH] Groove step spacing multiplies by `stepsPerBeat`
    to exact one beat `60 * rate / bpm` with zero cumulative drift, stays strictly positive for positive rate/BPM/subdivision,
    and halves whenever tempo doubles. -/
theorem grooveStepSpacingZeroDrift (rate bpm stepsPerBeat : R)
    (hr : 0 < rate) (hb : 0 < bpm) (hs : 0 < stepsPerBeat) :
    grooveStepSamples rate bpm stepsPerBeat * stepsPerBeat = (60 * rate) / bpm ∧
    0 < grooveStepSamples rate bpm stepsPerBeat ∧
    grooveStepSamples rate (2 * bpm) stepsPerBeat * 2 = grooveStepSamples rate bpm stepsPerBeat := by
  have p60 : (0 : R) < 60 := by
    have p6 : (0 : R) < 6 := lt_by (mul_pos two_pos three_pos) (by ring)
    have p10 : (0 : R) < 10 := lt_by (add_pos nine_pos (le_of_lt one_pos)) (by ring)
    exact lt_by (mul_pos p6 p10) (by ring)
  have denPos : 0 < bpm * stepsPerBeat := mul_pos hb hs
  have den : bpm * stepsPerBeat ≠ 0 := ne_of_lt denPos
  have den2 : (2 * bpm) * stepsPerBeat ≠ 0 := mul_ne (ne_of_lt (mul_pos two_pos hb)) (ne_of_lt hs)
  unfold grooveStepSamples
  refine ⟨?_, ?_, ?_⟩
  · refine (div_of (ne_of_lt hb) ?_).symm
    rw [show (60 * rate) / (bpm * stepsPerBeat) * stepsPerBeat * bpm = (60 * rate) / (bpm * stepsPerBeat) * (bpm * stepsPerBeat) by ring, div_mul den]
  · rw [div_eq]; exact mul_pos (mul_pos p60 hr) (inv_pos denPos)
  · refine (div_of den ?_).symm
    rw [show (60 * rate) / (2 * bpm * stepsPerBeat) * 2 * (bpm * stepsPerBeat) = (60 * rate) / (2 * bpm * stepsPerBeat) * ((2 * bpm) * stepsPerBeat) by ring, div_mul den2]

end Exact.synth.ModulatorMath
