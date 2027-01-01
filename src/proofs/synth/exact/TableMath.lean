import Order
import Formula_table_math
/- The formulas of src/synth/src/table_math.lean. Sources: Fletcher, Blackham and Stratton, Quality of piano tones, JASA 34(6), 1962;
   Puckette, Theory and Technique of Electronic Music, §1.7 and §10.3. -/
open Field Elementary Exact
namespace Exact.synth.TableMath
variable {R : Type} [Elementary R]

private theorem notLt {a b : R} (h : b ≤ a) : ¬ a < b := fun e => not_le_of_lt _ _ e h
private theorem notLe {a b : R} (h : b < a) : ¬ a ≤ b := not_le_of_lt _ _ h
private theorem one_ne : (1 : R) ≠ 0 := fun e => zero_ne_one e.symm
private theorem powAdd (a b c : R) (h : 0 < a) : a ^ (b + c) = a ^ b * a ^ c := by
  rw [pow_eq _ _ h, pow_eq _ _ h, pow_eq _ _ h, show (b + c) * log a = b * log a + c * log a by ring, exp_add]
private theorem powOne (a : R) (h : 0 < a) : a ^ (1 : R) = a := by rw [pow_eq _ _ h, show 1 * log a = log a by ring, exp_log _ h]
private theorem powZero (a : R) (h : 0 < a) : a ^ (0 : R) = 1 := by rw [pow_eq _ _ h, show 0 * log a = 0 by ring, exp_zero]
private theorem logOne : log (1 : R) = 0 := by rw [← exp_zero (R := R), log_exp]

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-WAVETABLES] One term of Puckette's Fourier series: `phase` turns a harmonic by that
    share of a cycle, and its level is never above its amplitude. -/
theorem harmonicIsAFourierTerm (a n phase x : R) :
    harmonic a n phase x = a * (sin (6.283185307179586 * (n * x)) * cos (6.283185307179586 * phase) +
      cos (6.283185307179586 * (n * x)) * sin (6.283185307179586 * phase)) ∧
    harmonic a n phase x * harmonic a n phase x ≤ a * a := by
  unfold harmonic
  rw [show (6.283185307179586 : R) * (n * x + phase) = 6.283185307179586 * (n * x) + 6.283185307179586 * phase by ring, sin_add]
  refine ⟨rfl, ?_⟩
  rw [← sin_add]
  generalize (6.283185307179586 : R) * (n * x) + 6.283185307179586 * phase = b
  exact le_by (mul_nonneg _ _ (square_nonneg a) (square_nonneg (cos b))) (by
    rw [show a * a - a * sin b * (a * sin b) = a * a * (1 - sin b * sin b) by ring, ← sin_sq_add_cos_sq b]; ring)

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-WAVETABLES] The limit is the last whole harmonic up to 0.45 of the rate: every table
    level with no more harmonics than that stays there, and one harmonic more would not. A pitch of 0 allows every level. -/
theorem levelsStayBelowTheLimit (f rate h : R) (k : 0 < Exact.abs f) :
    (h ≤ harmonicLimit f rate → h * Exact.abs f ≤ 0.45 * rate) ∧ 0.45 * rate < (harmonicLimit f rate + 1) * Exact.abs f ∧
    harmonicLimit (0 : R) rate = 1048576 := by
  have n := ne_of_lt k
  have whole : 0.45 * rate = 0.45 * rate / Exact.abs f * Exact.abs f := (div_mul n).symm
  unfold harmonicLimit
  rw [if_neg (fun e => ne_of_lt k (by rw [(beq_iff _ _).1 e]; exact abs_nonneg_eq _ (le_refl 0))), if_pos ((beq_iff _ _).2 rfl)]
  refine ⟨fun e => ?_, ?_, rfl⟩
  · rw [whole]
    exact le_by (mul_nonneg _ _ (sub_nonneg (le_trans _ _ _ e (floor_le _))) (le_of_lt k)) (by ring)
  · exact lt_by (mul_pos (sub_pos (lt_floor_add_one (0.45 * rate / Exact.abs f))) k)
      (by rw [show ∀ q : R, (floor q + 1 - q) * Exact.abs f = (floor q + 1) * Exact.abs f - q * Exact.abs f from fun q => by ring, ← whole])

/-- Each end of the fade is reached from both sides. -/
private theorem nyquistFadeTie : (0.45 - 0.45 : R) / 0.05 = 0 ∧ (0.45 - 0.4 : R) / 0.05 = 1 := by
  have n : (0.05 : R) ≠ 0 := fun e => one_ne (by rw [show (1 : R) = 20 * 0.05 by ring, e]; ring)
  exact ⟨by rw [div_eq]; ring, div_of n (by ring)⟩

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] No partial from 0.45 of the rate up sounds, so none folds back. One up
    to 0.4 is untouched, and between them the gain falls in a straight line. -/
theorem nothingSoundsAboveTheFade (f rate : R) (h : 0 < rate) :
    (0.45 * rate ≤ Exact.abs f → nyquistFade f rate = 0) ∧ (Exact.abs f ≤ 0.4 * rate → nyquistFade f rate = 1) ∧
    (0.4 * rate ≤ Exact.abs f → Exact.abs f ≤ 0.45 * rate → 0.05 * rate * nyquistFade f rate = 0.45 * rate - Exact.abs f) := by
  have n := ne_of_lt h
  have back : Exact.abs f / rate * rate = Exact.abs f := div_mul n
  have up {x : R} (e : x * rate ≤ Exact.abs f) : x ≤ Exact.abs f / rate :=
    (le_total x (Exact.abs f / rate)).elim id (fun k => by
      have same : x * rate = Exact.abs f := le_antisymm _ _ e (by rw [← back]; exact le_by (mul_nonneg _ _ (sub_nonneg k) (le_of_lt h)) (by ring))
      rw [← same, show x * rate / rate = x from div_of n rfl]; exact le_refl x)
  have down {x : R} (e : Exact.abs f ≤ x * rate) : Exact.abs f / rate ≤ x :=
    (le_total (Exact.abs f / rate) x).elim id (fun k => by
      have same : x * rate = Exact.abs f := le_antisymm _ _ (by rw [← back]; exact le_by (mul_nonneg _ _ (sub_nonneg k) (le_of_lt h)) (by ring)) e
      rw [← same, show x * rate / rate = x from div_of n rfl]; exact le_refl x)
  have small : (0.4 : R) < 0.45 := lt_of_le_ne (le_by (sci_nonneg 5 2) (by show (0.45 : R) - 0.4 = 0.05; ring)) (fun e => one_ne (by
    rw [show (1 : R) = 20 * (0.45 - 0.4) by ring, ← e]; ring))
  unfold nyquistFade
  refine ⟨fun e => by rw [if_pos (up e)], fun e => ?_, fun a b => ?_⟩
  · rw [if_neg (notLe (le_lt (down e) small)), if_pos (down e)]
  · have low := up a
    have high := down b
    have five : (0.05 : R) ≠ 0 := fun e => one_ne (by rw [show (1 : R) = 20 * 0.05 by ring, e]; ring)
    have line : 0.05 * rate * ((0.45 - Exact.abs f / rate) / 0.05) = 0.45 * rate - Exact.abs f := by
      rw [show 0.05 * rate * ((0.45 - Exact.abs f / rate) / 0.05) = (0.45 - Exact.abs f / rate) / 0.05 * 0.05 * rate by ring, div_mul five,
        show (0.45 - Exact.abs f / rate) * rate = 0.45 * rate - Exact.abs f / rate * rate by ring, back]
    split
    · next e => rw [← line, le_antisymm _ _ high e, nyquistFadeTie.1]
    · split
      · next e => rw [← line, le_antisymm _ _ e low, nyquistFadeTie.2]
      · exact line

/-- A partial whose share has just reached all or nothing gets the same gain from both sides. -/
private theorem countGainTie (c : R) : c - (c - 1) = 1 ∧ c - c = 0 := ⟨by ring, by ring⟩

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] A count of partials that is no whole number: those inside it sound
    whole, the one it ends in sounds by the share it covers, and those past it are silent. -/
theorem countFadesItsLastPartial (c i : R) :
    (i + 1 ≤ c → countGain c i = 1) ∧ (i ≤ c → c ≤ i + 1 → countGain c i = c - i) ∧ (c ≤ i → countGain c i = 0) := by
  have none : ¬ (1 : R) ≤ 0 := notLe one_pos
  unfold countGain
  refine ⟨fun h => by rw [if_pos (le_by (sub_nonneg h) (by ring))], fun h k => ?_, fun h => ?_⟩
  · split
    · next e => exact le_antisymm _ _ e (le_by (sub_nonneg k) (by ring))
    · split
      · next e => exact le_antisymm _ _ (sub_nonneg h) e
      · rfl
  · have z : c - i ≤ 0 := le_by (sub_nonneg h) (by ring)
    rw [if_neg (fun e => none (le_trans _ _ _ e z)), if_pos z]

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] Equation (1) of Fletcher, Blackham and Stratton, squared:
    `(f / f0)² = n² (1 + B n²)`. Our own stretch multiplies the partial's number by itself that many times and leaves the first alone. -/
theorem stiffRatioIsEquationOne (n b s t : R) (h : 0 < n) (k : 0 ≤ b) :
    stiffRatio n b 1 * stiffRatio n b 1 = n * n * (1 + b * (n * n)) ∧ 0 ≤ stiffRatio n b 1 ∧
    stiffRatio n b (s + t) = n ^ s * stiffRatio n b t ∧ stiffRatio 1 b s = stiffRatio 1 b t := by
  have pos : 0 ≤ 1 + b * n * n := add_nonneg zero_le_one (le_by (mul_nonneg _ _ k (square_nonneg n)) (by ring))
  have ones (x : R) : (1 : R) ^ x = 1 := by rw [pow_eq _ _ one_pos, logOne, show x * 0 = 0 by ring, exp_zero]
  unfold stiffRatio
  refine ⟨?_, ?_, by rw [powAdd _ _ _ h]; ring, by rw [ones, ones]⟩
  · rw [powOne n h, show n * sqrt (1 + b * n * n) * (n * sqrt (1 + b * n * n)) = n * n * (sqrt (1 + b * n * n) * sqrt (1 + b * n * n)) by ring,
      sqrt_sq _ pos]; ring
  · rw [powOne n h]; exact mul_nonneg _ _ (le_of_lt h) (sqrt_nonneg _)

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] Our own tilt: 0 is flat, 1 is a sawtooth's fall of one over the number,
    and two slopes one after the other are their sum. -/
theorem tiltIsAPowerLaw (n a b : R) (h : 0 < n) :
    tilt n 0 = 1 ∧ tilt n 1 * n = 1 ∧ tilt n (a + b) = tilt n a * tilt n b := by
  unfold tilt
  refine ⟨by rw [show (-1 : R) * 0 = 0 by ring, powZero n h], ?_, by rw [show -1 * (a + b) = -1 * a + -1 * b by ring, powAdd _ _ _ h]⟩
  have e := powAdd n (-1) 1 h
  rw [show (-1 : R) + 1 = 0 by ring, powZero n h, powOne n h] at e
  rw [show (-1 : R) * 1 = -1 by ring, ← e]

/-- At 0 both halves leave the partial alone. -/
private theorem parityTie (e : R) : 1 - 0 * e = 1 + 0 * (1 - e) := by ring

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] Our own balance of odd and even. At its two ends a partial keeps the
    squared sine and the squared cosine of a quarter turn for each step of its number: all of an odd one or all of an even one,
    and both together are the whole. Between, it moves in a straight line from leaving every partial alone. -/
theorem parityParts (n b : R) :
    parity n 1 = sin (1.5707963267948965 * n) * sin (1.5707963267948965 * n) ∧
    parity n (-1) = cos (1.5707963267948965 * n) * cos (1.5707963267948965 * n) ∧
    (0 ≤ b → parity n b = 1 - b * parity n (-1)) ∧ (b ≤ 0 → parity n b = 1 + b * parity n 1) := by
  have even : 0.5 + 0.5 * cos (3.141592653589793 * n) = cos (1.5707963267948965 * n) * cos (1.5707963267948965 * n) := by
    rw [show (3.141592653589793 : R) * n = 1.5707963267948965 * n + 1.5707963267948965 * n by ring, cos_add]
    generalize (1.5707963267948965 : R) * n = a
    rw [show 0.5 + 0.5 * (cos a * cos a - sin a * sin a) = 0.5 * (1 + cos a * cos a - sin a * sin a) by ring, ← sin_sq_add_cos_sq a]; ring
  have odd : 1 - cos (1.5707963267948965 * n) * cos (1.5707963267948965 * n) = sin (1.5707963267948965 * n) * sin (1.5707963267948965 * n) := by
    rw [← sin_sq_add_cos_sq (1.5707963267948965 * n)]; ring
  have below : ¬ (0 : R) ≤ -1 := notLe (lt_by one_pos (by ring))
  have one : parity n 1 = sin (1.5707963267948965 * n) * sin (1.5707963267948965 * n) := by
    unfold parity; rw [if_pos zero_le_one, even, ← odd]; ring
  have other : parity n (-1) = cos (1.5707963267948965 * n) * cos (1.5707963267948965 * n) := by
    unfold parity; rw [if_neg below, even]; ring
  refine ⟨one, other, fun h => ?_, fun h => ?_⟩
  · rw [other]; unfold parity; rw [if_pos h, even]
  · rw [one]; unfold parity
    rw [even, odd]
    split
    · next e => rw [le_antisymm _ _ h e]; ring
    · rfl

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] Our own decay: the first partial is a thousandth of its level, -60 dB,
    after `decay` seconds. Time after time multiplies, and damping makes partial `n` live `1 + damping (n - 1)` times as fast. -/
theorem decayReachesMinusSixty (a b d damping n rate : R) (h : 0 < d) (k : 0 < rate) :
    1000 * partialDecay (d * rate) d 0 n rate = 1 ∧
    partialDecay (a + b) d damping n rate = partialDecay a d damping n rate * partialDecay b d damping n rate ∧
    partialDecay a d damping n rate = partialDecay (a * (1 + damping * (n - 1))) d damping 1 rate := by
  have ten : (0 : R) < 10 := by rw [show (10 : R) = 2 + (2 + 2 + 2 + 2) by ring]; exact add_pos two_pos (le_of_lt (add_pos (add_pos (add_pos two_pos (le_of_lt two_pos)) (le_of_lt two_pos)) (le_of_lt two_pos)))
  have m : d * rate ≠ 0 := ne_of_lt (mul_pos h k)
  unfold partialDecay
  refine ⟨?_, ?_, by rw [show -3 * (a * (1 + damping * (n - 1))) * (1 + damping * (1 - 1)) = -3 * a * (1 + damping * (n - 1)) by ring]⟩
  · rw [show -3 * (d * rate) * (1 + 0 * (n - 1)) / (d * rate) = -3 from div_of m (by ring)]
    have e := powAdd (10 : R) (-3) (1 + 1 + 1) ten
    rw [show (-3 : R) + (1 + 1 + 1) = 0 by ring, powZero _ ten, powAdd _ _ _ ten, powAdd _ _ _ ten, powOne _ ten] at e
    rw [e]; ring
  · rw [← powAdd _ _ _ ten]
    refine congrArg (fun x => (10 : R) ^ x) ?_
    rw [div_eq, div_eq, div_eq]; ring

/-- At a total of 1 dividing by it changes nothing. -/
private theorem normalisedTie (a s : R) : a * s / 1 = a * s := div_of one_ne (by ring)

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-PARTIALBANKS] Our own normalising: a sum whose gains total 1 or less is only scaled, a
    greater one is divided by its total, and either way the result is never louder than `amplitude`. -/
theorem normalisedNeverExceedsAmplitude (s g a : R) (h : 0 ≤ a) (k : s ≤ g) (l : -g ≤ s) :
    (g ≤ 1 → normalised s g a = a * s) ∧ (1 ≤ g → normalised s g a * g = a * s) ∧ normalised s g a ≤ a ∧ -a ≤ normalised s g a := by
  have low (e : g ≤ 1) : normalised s g a = a * s := by unfold normalised; rw [if_pos e]
  have high (e : 1 ≤ g) : normalised s g a * g = a * s := by
    unfold normalised
    split
    · next f => rw [le_antisymm _ _ f e]; ring
    · exact div_mul (ne_of_lt (lt_le one_pos e))
  refine ⟨low, high, ?_, ?_⟩
  · rcases le_total g 1 with e | e
    · rw [low e]; exact le_by (mul_nonneg _ _ h (sub_nonneg (le_trans _ _ _ k e))) (by ring)
    · have pos := lt_le one_pos e
      refine (le_total _ _).elim id (fun f => ?_)
      have same : normalised s g a * g = a * g := le_antisymm _ _ (by rw [high e]; exact le_by (mul_nonneg _ _ h (sub_nonneg k)) (by ring))
        (le_by (mul_nonneg _ _ (sub_nonneg f) (le_of_lt pos)) (by ring))
      rw [← div_of (ne_of_lt pos) same, show a * g / g = a from div_of (ne_of_lt pos) rfl]; exact le_refl a
  · rcases le_total g 1 with e | e
    · rw [low e]; exact le_by (mul_nonneg _ _ h (add_nonneg (sub_nonneg l) (sub_nonneg e))) (by ring)
    · have pos := lt_le one_pos e
      refine (le_total _ _).elim id (fun f => ?_)
      have same : normalised s g a * g = -a * g := le_antisymm _ _ (le_by (mul_nonneg _ _ (sub_nonneg f) (le_of_lt pos)) (by ring))
        (by rw [high e]; exact le_by (mul_nonneg _ _ h (sub_nonneg l)) (by ring))
      rw [← div_of (ne_of_lt pos) same, show -a * g / g = -a from div_of (ne_of_lt pos) rfl]; exact le_refl _

/-- [SYNTH-MODULES-TABLEMATH] [SYNTH-MODULES-WAVETABLES] Puckette's series at twice the height. A sawtooth's harmonics are `2 / (π n)`.
    A square wave is that sawtooth less itself half a cycle on, which turns harmonic `n` by `n` half turns. A triangle's are
    `8 / (π² n²)`, each a quarter turn on from the last. A sine is its first harmonic alone. -/
theorem classicSpectra (n : R) (h : 0 < n) :
    sawAmplitude n * n = 0.6366197723675814 ∧
    squareAmplitude n = sawAmplitude n - sawAmplitude n * cos (3.141592653589793 * n) ∧
    triangleAmplitude n * (n * n) = 0.8105694691387022 * cos (1.5707963267948966 * (n - 1)) ∧
    sineAmplitude (1 : R) = 1 ∧ (1 < n → sineAmplitude n = 0) := by
  have m := ne_of_lt h
  unfold sawAmplitude squareAmplitude triangleAmplitude sineAmplitude
  refine ⟨div_mul m, ?_, div_mul (mul_ne m m), by rw [if_pos ((beq_iff _ _).2 rfl)], fun k => by
    rw [if_neg (fun e => ne_of_lt k ((beq_iff _ _).1 e))]⟩
  rw [div_eq, div_eq]; ring

/-- Equal inputs are both the larger. -/
private theorem largerTie (x : R) : (if x < x then x else x) = x := by split <;> rfl

/-- [SYNTH-MODULES-TABLEMATH] The larger of two is one of them and below neither. -/
theorem largerIsTheMaximum (x y : R) :
    x ≤ larger x y ∧ y ≤ larger x y ∧ (larger x y = x ∨ larger x y = y) := by
  unfold larger
  split
  · next e => exact ⟨le_refl x, le_of_lt e, Or.inl rfl⟩
  · next e => exact ⟨le_of_not_lt e, le_refl y, Or.inr rfl⟩

/-- [SYNTH-MODULES-TABLEMATH] Our own octave control: its middle leaves the pitch alone, its top is `octaves` up, and turning it
    the other way undoes it. -/
theorem octavesMirror (c octaves : R) :
    octaveScale (0.5 : R) octaves = 1 ∧ octaveScale (1 : R) 1 = 2 ∧ octaveScale c octaves * octaveScale (1 - c) octaves = 1 ∧
    octaveScale c (octaves + 1) = octaveScale c octaves * octaveScale c 1 := by
  unfold octaveScale
  refine ⟨by rw [show octaves * (2 * 0.5 - 1) = 0 by ring, powZero _ two_pos], by rw [show (1 : R) * (2 * 1 - 1) = 1 by ring, powOne _ two_pos], ?_, ?_⟩
  · rw [← powAdd _ _ _ two_pos, show octaves * (2 * c - 1) + octaves * (2 * (1 - c) - 1) = 0 by ring, powZero _ two_pos]
  · rw [← powAdd _ _ _ two_pos, show octaves * (2 * c - 1) + 1 * (2 * c - 1) = (octaves + 1) * (2 * c - 1) by ring]

end Exact.synth.TableMath
