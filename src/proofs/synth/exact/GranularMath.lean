import Order
import Formula_granular_math
/- Exact-arithmetic theorems for src/synth/src/granular_math.lean.
   Sources:
   - Park & Miller, CACM 31(10), 1988 (uniform draws over [1, 2^31 - 2]).
   - Truax, CMJ 12(2), 1988 (spreads and gaps between onsets).
   - Harris, Proc. IEEE 66(1), eq. (27a), 1978 (four grains at 75% overlap: their Hann windows sum to 1). -/
open Field Exact Elementary
namespace Exact.synth.GranularMath
variable {R : Type} [Elementary R]

private theorem pm_span_pos : (0 : R) < 2147483646 := by
  rw [show (2147483646 : R) = 1 + 2147483645 by ring]
  exact add_pos one_pos (nat_nonneg 2147483645)

/-- [SYNTH-MODULES-GRANULARMATH] [SYNTH-MODULES-GRAINDISTRIBUTIONS] [SYNTH-MODULES-GRAINMATH]
    Park & Miller (1988): every uniform draw from a valid seed in `[1, 2147483646]` stays inside `[low, high]`,
    hits `low` at `seed = 1`, `high` at `seed = 2147483647`, the midpoint at `seed = 1073741824`, and is constant when
    `low = high`. -/
theorem uniformDrawBounded (low high seed : R)
    (hlh : low ≤ high) (hs1 : 1 ≤ seed) (hs2 : seed ≤ 2147483646) :
    low ≤ uniformDraw low high seed ∧
    uniformDraw low high seed ≤ high ∧
    uniformDraw low high (1 : R) = low ∧
    uniformDraw (0 : R) 2147483646 (1 : R) = 0 ∧
    uniformDraw low high (2147483647 : R) = high ∧
    uniformDraw low high (1073741824 : R) * 2 = low + high ∧
    uniformDraw low low seed = low := by
  have hden_ne : (2147483646 : R) ≠ 0 := ne_of_lt (pm_span_pos (R := R))
  have hi := inv_nonneg (pm_span_pos (R := R))
  have hu0 : 0 ≤ (seed - 1) / 2147483646 := by
    rw [div_eq]; exact mul_nonneg _ _ (sub_nonneg hs1) hi
  have hu1 : (seed - 1) / 2147483646 ≤ 1 := by
    have hnum : seed - 1 ≤ (2147483646 : R) := le_by (add_nonneg (sub_nonneg hs2) (zero_le_one (R := R))) (by ring)
    have hsub : 0 ≤ (2147483646 - (seed - 1)) * inv 2147483646 := mul_nonneg _ _ (sub_nonneg hnum) hi
    exact le_by hsub (by
      rw [div_eq, show (1 : R) - (seed - 1) * inv 2147483646 =
          (2147483646 * inv 2147483646) - (seed - 1) * inv 2147483646 by rw [mul_inv _ hden_ne]]; ring)
  unfold uniformDraw
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact le_by (mul_nonneg _ _ (sub_nonneg hlh) hu0) (by ring)
  · exact le_by (mul_nonneg _ _ (sub_nonneg hlh) (sub_nonneg hu1)) (by ring)
  · rw [div_eq]; ring
  · rw [div_eq]; ring
  · rw [div_eq, show ((2147483647 : R) - 1) * inv 2147483646 = 2147483646 * inv 2147483646 by ring,
      mul_inv _ hden_ne]; ring
  · rw [div_eq, show (low + (high - low) * (((1073741824 : R) - 1) * inv 2147483646)) * 2 =
        low * 2 + (high - low) * (2147483646 * inv 2147483646) by ring,
      mul_inv _ hden_ne]; ring
  · ring


/-- [SYNTH-MODULES-GRANULARMATH] [SYNTH-MODULES-GRAINSPREADS] [SYNTH-MODULES-GRAINGRAPH]
    Symmetric parameter spreads clipped to `[low, high]` stay inside `[low, high]` around `center`, hold `center`
    at zero width, and span at most `2 * width`. -/
theorem spreadClippedInDomain (center width low high : R)
    (hlc : low ≤ center) (hch : center ≤ high) (hw : 0 ≤ width) :
    low ≤ clippedLow center width low ∧
    clippedLow center width low ≤ center ∧
    center ≤ clippedHigh center width high ∧
    clippedHigh center width high ≤ high ∧
    clippedHigh center width high - clippedLow center width low ≤ 2 * width ∧
    clippedLow center 0 low = center ∧
    clippedHigh center 0 high = center ∧
    (center - width < low → clippedLow center width low = low) ∧
    (low ≤ center - width → clippedLow center width low = center - width) ∧
    (high < center + width → clippedHigh center width high = high) ∧
    (center + width ≤ high → clippedHigh center width high = center + width) := by
  unfold clippedLow clippedHigh
  have down : center - width ≤ center := le_by hw (by ring)
  have up : center ≤ center + width := le_by hw (by ring)
  exact ⟨le_max_l _ _, max_le_of hlc down, le_min_of hch up, min_le_l _ _,
    le_by (add_nonneg (sub_nonneg (le_max_r low (center - width))) (sub_nonneg (min_le_r high (center + width)))) (by ring),
    by rw [show center - 0 = center by ring, max_eq_r hlc], by rw [show center + 0 = center by ring, min_eq_r hch],
    fun h => max_eq_l (le_of_lt h), max_eq_r, fun h => min_eq_l (le_of_lt h), min_eq_r⟩

/-- [SYNTH-MODULES-GRANULARMATH] [SYNTH-MODULES-GRAINWINDOWS] [SYNTH-MODULES-GRAINGRAPH]
    An ASR grain window with positive `attack` and `release` and non-negative `asrSustain` partitions the unit
    lifetime with zero overlap and every stage strictly below `1`. -/
theorem asrPartitionValid (attack release : R)
    (ha : 0 < attack) (hr : 0 < release) (hs : 0 ≤ asrSustain attack release) :
    attack + asrSustain attack release + release = 1 ∧
    attack < 1 ∧ release < 1 ∧ asrSustain attack release < 1 ∧
    asrSustain (0.25 : R) 0.25 = 0.5 ∧
    asrSustain (0.5 : R) 0.5 = 0 := by
  unfold asrSustain at hs ⊢
  refine ⟨by ring, ?_, ?_, ?_, by ring, by ring⟩
  · exact lt_by (add_pos hr hs) (by ring)
  · exact lt_by (add_pos ha hs) (by ring)
  · exact lt_by (add_pos ha (le_of_lt hr)) (by ring)


/-- [SYNTH-MODULES-GRANULARMATH] [SYNTH-MODULES-GRAINTIMINGS] [SYNTH-MODULES-GRAINMATH]
    Truax (1988): a drawn gap between two onsets is cut to `[1, maximum]` and otherwise left as drawn, so no gap stalls the clock. -/
theorem gapsStayInRange (raw maximum : R) (hmax : 1 ≤ maximum) :
    1 ≤ capGap raw maximum ∧ capGap raw maximum ≤ maximum ∧
    (raw ≤ 1 → capGap raw maximum = 1) ∧
    (1 ≤ raw → raw ≤ maximum → capGap raw maximum = raw) ∧
    (maximum ≤ raw → capGap raw maximum = maximum) := by
  unfold capGap
  exact ⟨le_min_of hmax (le_max_l _ _), min_le_l _ _, fun h => by rw [max_eq_l h, min_eq_r hmax],
    fun one most => by rw [max_eq_r one, min_eq_r most], fun h => min_eq_l (le_trans _ _ _ h (le_max_r _ _))⟩

/-- [SYNTH-MODULES-GRANULARMATH] [SYNTH-MODULES-GRANULARDELAYS]
    Harris (1978, eq. 27a): four quarter-staggered Hann-windowed grains scaled by `0.5` form two complementary
    `sin^2`/`cos^2` pairs whose weights stay in `[0, 0.5]` and sum identically to `1` at every phase. -/
theorem fourOverlappedWindowsSumToOne (p1 p2 : R) :
    grainWindowGain p1 =
      0.5 * (Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1)) ∧
    grainComplementGain p1 =
      0.5 * (Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1)) ∧
    0 ≤ grainWindowGain p1 ∧ grainWindowGain p1 ≤ 0.5 ∧
    0 ≤ grainComplementGain p1 ∧ grainComplementGain p1 ≤ 0.5 ∧
    grainWindowGain p1 + grainComplementGain p1 + grainWindowGain p2 + grainComplementGain p2 = 1 ∧
    grainWindowGain (0 : R) = 0 ∧
    grainComplementGain (0 : R) = 0.5 := by
  have hcos2 : Exact.cos (6.283185307179586 * p1) =
      Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1) -
      Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1) := by
    have h2 : (6.283185307179586 : R) * p1 = 3.141592653589793 * p1 + 3.141592653589793 * p1 := by ring
    rw [h2, cos_add]
  have hpy := sin_sq_add_cos_sq (3.141592653589793 * p1)
  have hw : grainWindowGain p1 =
      0.5 * (Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1)) := by
    unfold grainWindowGain
    rw [hcos2]
    have hc : Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1) =
        1 - Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1) := by rw [← hpy]; ring
    rw [hc]; ring
  have hcomp : grainComplementGain p1 =
      0.5 * (Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1)) := by
    unfold grainComplementGain
    rw [hcos2]
    have hs : Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1) =
        1 - Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1) := by rw [← hpy]; ring
    rw [hs]; ring
  refine ⟨hw, hcomp, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [hw]; exact mul_nonneg _ _ half_nonneg (square_nonneg _)
  · rw [hw]
    exact le_by (mul_nonneg _ _ half_nonneg (square_nonneg (Exact.cos (3.141592653589793 * p1)))) (by
      rw [show (0.5 : R) - 0.5 * (Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1)) =
          0.5 * (1 - Exact.sin (3.141592653589793 * p1) * Exact.sin (3.141592653589793 * p1)) by ring, ← hpy]; ring)
  · rw [hcomp]; exact mul_nonneg _ _ half_nonneg (square_nonneg _)
  · rw [hcomp]
    exact le_by (mul_nonneg _ _ half_nonneg (square_nonneg (Exact.sin (3.141592653589793 * p1)))) (by
      rw [show (0.5 : R) - 0.5 * (Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1)) =
          0.5 * (1 - Exact.cos (3.141592653589793 * p1) * Exact.cos (3.141592653589793 * p1)) by ring, ← hpy]; ring)
  · unfold grainWindowGain grainComplementGain; ring
  · unfold grainWindowGain
    have hz : (6.283185307179586 : R) * (0 : R) = 0 := by ring
    rw [hz, cos_zero]; ring
  · unfold grainComplementGain
    have hz : (6.283185307179586 : R) * (0 : R) = 0 := by ring
    rw [hz, cos_zero]; ring

end Exact.synth.GranularMath
