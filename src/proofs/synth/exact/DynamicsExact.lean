import Order
import Formula_dynamics_exact
/- Exact-arithmetic theorems for src/synth/src/dynamics_exact.lean.
   Sources:
   - Giannoulis, Massberg and Reiss, Digital Dynamic Range Compressor Design, JAES 60(6), 2012, eq. (4).
   - Zolzer, DAFX: Digital Audio Effects, 2nd ed., Ch. 4, 2011 (gate hysteresis). -/
open Field Exact
namespace Exact.synth.DynamicsExact
variable {R : Type} [Field R]

private theorem doubled (a : R) : 2 * (a / 2) = a := by
  rw [mul_comm]; exact div_mul (ne_of_lt two_pos)

private theorem inv_le_one {a : R} (h : 1 ≤ a) : inv a ≤ 1 := by
  have pos : 0 < a := lt_le one_pos h
  exact le_by (mul_nonneg _ _ (inv_nonneg pos) (sub_nonneg h)) (by
    rw [show inv a * (a - 1) = a * inv a - inv a by ring, mul_inv _ (ne_of_lt pos)])

/-- A quotient by `2 k` is never negative, and comes back when multiplied out. -/
private theorem over_twice {k a : R} (h : 0 < k) (n : 0 ≤ a) : 0 ≤ a / (2 * k) := by
  rw [div_eq]; exact mul_nonneg _ _ n (inv_nonneg (mul_pos two_pos h))

/-- The quadratic's distance below the line of slope `s` is a square as well. -/
private theorem gap {over k s : R} (h : 0 < k) :
    s * over - (over + (s - 1) * (over + k / 2) * (over + k / 2) / (2 * k)) =
      (1 - s) * ((over - k / 2) * (over - k / 2)) / (2 * k) := by
  have n : (2 : R) * k ≠ 0 := ne_of_lt (mul_pos two_pos h)
  have e : k / 2 * 2 = k := div_mul (ne_of_lt two_pos)
  have whole : (1 - s) * over * (2 * k) * inv (2 * k) = (1 - s) * over := by
    rw [mul_assoc, mul_inv _ n, mul_one]
  rw [div_eq _ (2 * k), div_eq _ (2 * k)]
  calc s * over - (over + (s - 1) * (over + k / 2) * (over + k / 2) * inv (2 * k))
      = (1 - s) * ((over + k / 2) * (over + k / 2)) * inv (2 * k) - (1 - s) * over := by ring
    _ = (1 - s) * ((over + k / 2) * (over + k / 2)) * inv (2 * k) - (1 - s) * over * (2 * k) * inv (2 * k) := by rw [whole]
    _ = (1 - s) * ((over + k / 2) * (over + k / 2)) * inv (2 * k) - (1 - s) * over * (2 * (k / 2 * 2)) * inv (2 * k) := by rw [e]
    _ = (1 - s) * ((over - k / 2) * (over - k / 2)) * inv (2 * k) := by ring

private theorem curveTie (level threshold ratio knee : R) (h : 2 * (level - threshold) = -knee) :
    level + (1 / ratio - 1) * (level - threshold + knee / 2) * (level - threshold + knee / 2) / (2 * knee) = level := by
  have z : level - threshold + knee / 2 = 0 := by
    have d : 2 * (level - threshold + knee / 2) = 0 := by rw [mul_add, h, doubled]; ring
    calc level - threshold + knee / 2 = 0.5 * (2 * (level - threshold + knee / 2)) := by ring
      _ = 0 := by rw [d]; ring
  rw [z, div_eq]; ring

/-- [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-MODULES-DYNAMICSMATH] [SYNTH-MODULES-COMPRESSORS] [SYNTH-MODULES-MULTIBANDS]
    [SYNTH-MODULES-DEESSERS] Giannoulis, Massberg and Reiss eq. (4). Up to half a knee below the threshold the level is
    unchanged, and from half a knee above it the output is on the line of slope `1 / ratio`, both ends included, so the
    curve has no jump. Inside the knee its distance to that line is `(1 - 1/ratio) (over - knee/2)² / (2 knee)`, which
    reaches 0 as a square, so there is no corner either. The output is never above the input nor above that line. -/
theorem kneeTouchesBothLines (level threshold ratio knee : R) (r : 1 ≤ ratio) (k : 0 ≤ knee) :
    (2 * (level - threshold) ≤ -knee → curve level threshold ratio knee = level) ∧
    (knee ≤ 2 * (level - threshold) → curve level threshold ratio knee = threshold + (level - threshold) / ratio) ∧
    (-knee ≤ 2 * (level - threshold) → 2 * (level - threshold) < knee →
      threshold + (level - threshold) / ratio - curve level threshold ratio knee =
        (1 - inv ratio) * ((level - threshold - knee / 2) * (level - threshold - knee / 2)) / (2 * knee)) ∧
    curve level threshold ratio knee ≤ level ∧
    curve level threshold ratio knee ≤ threshold + (level - threshold) / ratio := by
  have slope : 0 ≤ 1 - inv ratio := sub_nonneg (inv_le_one r)
  have one : (1 : R) / ratio = inv ratio := by rw [div_eq, one_mul]
  have halfOf : ∀ x : R, 0 ≤ 2 * x → 0 ≤ x := fun x h => le_by (mul_nonneg _ _ half_nonneg h) (by ring)
  have under : 2 * (level - threshold) ≤ 0 → level ≤ threshold + (level - threshold) / ratio := fun h =>
    le_by (mul_nonneg _ _ slope (halfOf (threshold - level) (le_by (sub_nonneg h) (by ring)))) (by rw [div_eq]; ring)
  have above : 0 ≤ 2 * (level - threshold) → threshold + (level - threshold) / ratio ≤ level := fun h =>
    le_by (mul_nonneg _ _ slope (halfOf _ h)) (by rw [div_eq]; ring)
  have neg : -knee ≤ 0 := le_by k (by ring)
  unfold curve; dsimp only
  by_cases low : 2 * (level - threshold) < -knee
  · rw [if_pos low]
    have no : ¬ -knee ≤ 2 * (level - threshold) := not_le_of_lt _ _ low
    exact ⟨fun _ => rfl, fun h => absurd (le_trans _ _ _ (le_trans _ _ _ neg k) h) no, fun h => absurd h no,
      le_refl _, under (le_trans _ _ _ (le_of_lt low) neg)⟩
  · rw [if_neg low]
    by_cases high : 2 * (level - threshold) < knee
    · rw [if_pos high]
      have pos : 0 < knee := lt_of_not_le _ _ fun h =>
        not_le_of_lt _ _ high (le_trans _ _ _ (le_trans _ _ _ h (le_by (sub_nonneg h) (by ring))) (le_of_not_lt low))
      have line : threshold + (level - threshold) / ratio -
          (level + (1 / ratio - 1) * (level - threshold + knee / 2) * (level - threshold + knee / 2) / (2 * knee)) =
          (1 - inv ratio) * ((level - threshold - knee / 2) * (level - threshold - knee / 2)) / (2 * knee) := by
        rw [← gap pos, one, div_eq (level - threshold) ratio]; ring
      refine ⟨fun h => curveTie _ _ _ _ (le_antisymm _ _ h (le_of_not_lt low)),
        fun h => absurd h (not_le_of_lt _ _ high), fun _ _ => line, ?_, ?_⟩
      · exact le_by (over_twice pos (mul_nonneg _ _ slope (square_nonneg (level - threshold + knee / 2)))) (by
          rw [one, div_eq _ (2 * knee), div_eq _ (2 * knee)]; ring)
      · exact of_sub (line ▸ over_twice pos (mul_nonneg _ _ slope (square_nonneg _)))
    · rw [if_neg high]
      have up := le_of_not_lt high
      refine ⟨fun h => ?_, fun _ => rfl, fun _ h => absurd h high, above (le_trans _ _ _ k up), le_refl _⟩
      have z : 2 * (level - threshold) = 0 :=
        le_antisymm _ _ (le_trans _ _ _ h neg) (le_trans _ _ _ k up)
      have e : level - threshold = 0 := by
        calc level - threshold = 0.5 * (2 * (level - threshold)) := by ring
          _ = 0 := by rw [z]; ring
      calc threshold + (level - threshold) / ratio = threshold + (level - threshold) := by rw [e, div_eq]; ring
        _ = level := by ring

/-- [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-MODULES-COMPRESSORS] Make-up gives back exactly the share it is asked for: a 0 dB
    signal ends `1 - amount` of its loss below 0 dB. So full make-up brings it back to 0 dB, and none ever lifts it above. -/
theorem makeupRestoresShare (threshold ratio knee amount : R) (r : 1 ≤ ratio) (k : 0 ≤ knee) (a : amount ≤ 1) :
    curve 0 threshold ratio knee + makeup threshold ratio knee amount = (1 - amount) * curve 0 threshold ratio knee ∧
    curve 0 threshold ratio knee + makeup threshold ratio knee amount ≤ 0 := by
  have share : curve 0 threshold ratio knee + makeup threshold ratio knee amount =
      (1 - amount) * curve 0 threshold ratio knee := by unfold makeup; ring
  exact ⟨share, le_by (mul_nonneg _ _ (sub_nonneg a) (sub_nonneg (kneeTouchesBothLines 0 threshold ratio knee r k).2.2.2.1))
    (by rw [share]; ring)⟩

private theorem requiredTie (ceiling : R) (c : 0 < ceiling) : ceiling / ceiling = 1 := by
  rw [div_eq]; exact mul_inv _ (ne_of_lt c)

/-- [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-MODULES-LIMITERS] A lookahead limiter's gain is right as long as it is no more
    than each peak needs. Any gain from 0 to `required`, such as a minimum or an average of the needs around it, keeps
    every sample of that peak inside the ceiling. The need itself brings a louder peak to the ceiling exactly, and is 1
    for a peak that is already inside it. A limiter refuses a ceiling that is not above 0. -/
theorem neededGainHolds (sample peak ceiling gain : R) (c : 0 < ceiling) (s : Exact.abs sample ≤ peak)
    (g : 0 ≤ gain) (need : gain ≤ required peak ceiling) :
    Exact.abs (sample * gain) ≤ ceiling ∧
    (peak ≤ ceiling → required peak ceiling = 1) ∧
    (ceiling ≤ peak → 0 < peak → peak * required peak ceiling = ceiling) ∧
    required peak ceiling ≤ 1 := by
  have p : 0 ≤ peak := le_trans _ _ _ (abs_nonneg sample) s
  have reach : peak * required peak ceiling ≤ ceiling ∧ (peak ≤ ceiling → required peak ceiling = 1) ∧
      (ceiling ≤ peak → 0 < peak → peak * required peak ceiling = ceiling) ∧ required peak ceiling ≤ 1 := by
    unfold required
    by_cases h : peak ≤ ceiling
    · rw [if_pos h, mul_one]; exact ⟨h, fun _ => rfl, fun k _ => le_antisymm _ _ h k, le_refl _⟩
    · rw [if_neg h]
      have over := lt_of_not_le _ _ h
      have pos : 0 < peak := le_lt (le_of_lt c) over
      have e : peak * (ceiling / peak) = ceiling := by rw [mul_comm]; exact div_mul (ne_of_lt pos)
      refine ⟨by rw [e]; exact le_refl _, fun k => absurd k h, fun _ _ => e, ?_⟩
      exact le_by (mul_nonneg _ _ (inv_nonneg pos) (sub_nonneg (le_of_lt over))) (by
        rw [div_eq, show inv peak * (peak - ceiling) = peak * inv peak - ceiling * inv peak by ring,
          mul_inv _ (ne_of_lt pos)])
  refine ⟨?_, reach.2⟩
  rw [mul_comm, abs_mul_nonneg g]
  refine le_trans _ _ _ (le_by (mul_nonneg _ _ g (sub_nonneg s)) (by ring)) (le_trans (gain * peak) _ _ ?_ reach.1)
  exact le_by (mul_nonneg _ _ p (sub_nonneg need)) (by ring)

private theorem ceilingedTie (ceiling : R) (c : 0 ≤ ceiling) :
    (if ceiling < -ceiling then -ceiling else ceiling) = ceiling :=
  if_neg fun h => not_le_of_lt _ _ h (le_trans _ _ _ (le_by c (by ring)) c)

/-- [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-MODULES-LIMITERS] [SYNTH-MODULES-MASTERINGCHAINS] Nothing leaves the limiter
    above the ceiling in either direction. A sample inside it is untouched, and one outside it lands on the nearer
    ceiling. -/
theorem neverAboveCeiling (sample ceiling : R) (c : 0 ≤ ceiling) :
    Exact.abs (ceilinged sample ceiling) ≤ ceiling ∧
    (Exact.abs sample ≤ ceiling → ceilinged sample ceiling = sample) ∧
    (ceiling ≤ sample → ceilinged sample ceiling = ceiling) ∧
    (sample ≤ -ceiling → ceilinged sample ceiling = -ceiling) := by
  have neg : -ceiling ≤ ceiling := le_trans _ _ _ (le_by c (by ring)) c
  have inside : ∀ x : R, -ceiling ≤ x → x ≤ ceiling → Exact.abs x ≤ ceiling := fun x low high =>
    (le_total 0 x).elim (fun h => by rw [abs_nonneg_eq _ h]; exact high)
      (fun h => by rw [abs_neg_eq _ h]; exact le_by (sub_nonneg low) (by ring))
  have outside : Exact.abs sample ≤ ceiling → -ceiling ≤ sample ∧ sample ≤ ceiling := fun h =>
    (le_total 0 sample).elim
      (fun k => by rw [abs_nonneg_eq _ k] at h; exact ⟨le_trans _ _ _ (le_by c (by ring)) k, h⟩)
      (fun k => by rw [abs_neg_eq _ k] at h; exact ⟨le_by (sub_nonneg h) (by ring), le_trans _ _ _ k c⟩)
  unfold ceilinged
  by_cases high : sample > ceiling
  · rw [if_pos high]
    exact ⟨inside _ neg (le_refl _), fun h => absurd (outside h).2 (not_le_of_lt _ _ high), fun _ => rfl,
      fun h => absurd (le_trans _ _ _ h neg) (not_le_of_lt _ _ high)⟩
  · rw [if_neg high]
    have top := le_of_not_lt high
    by_cases low : sample < -ceiling
    · rw [if_pos low]
      exact ⟨inside _ (le_refl _) neg, fun h => absurd (outside h).1 (not_le_of_lt _ _ low),
        fun h => absurd (le_trans _ _ _ neg h) (not_le_of_lt _ _ low), fun _ => rfl⟩
    · rw [if_neg low]
      exact ⟨inside _ (le_of_not_lt low) top, fun _ => rfl, fun h => le_antisymm _ _ top h,
        fun h => le_antisymm _ _ h (le_of_not_lt low)⟩

/-- [SYNTH-MODULES-DYNAMICSEXACT] [SYNTH-MODULES-GATES] Zolzer's gate hysteresis. From the threshold up the gate is open
    and below `threshold - hysteresis` it is shut, whatever it was; an open one stays open down to exactly there. A gate that a level has just opened shuts only once
    the level falls by more than the hysteresis, and one that has just shut opens only once the level rises by more than
    it, so a level that wavers by less never makes it chatter. -/
theorem wavesDoNotChatter (wasOpen : Bool) (before after threshold hysteresis : R) (h : 0 ≤ hysteresis) :
    (threshold ≤ after → opens wasOpen after threshold hysteresis = true) ∧
    opens true (threshold - hysteresis) threshold hysteresis = true ∧
    (after < threshold - hysteresis → opens wasOpen after threshold hysteresis = false) ∧
    (opens false before threshold hysteresis = true → before - hysteresis ≤ after →
      opens true after threshold hysteresis = true) ∧
    (opens true before threshold hysteresis = false → after ≤ before + hysteresis →
      opens false after threshold hysteresis = false) := by
  have less : threshold - hysteresis ≤ threshold := le_by h (by ring)
  have shut : ∀ x : R, opens true x threshold hysteresis = decide (threshold - hysteresis ≤ x) := fun _ => rfl
  have open' : ∀ x : R, opens false x threshold hysteresis = decide (threshold ≤ x) := fun _ => rfl
  refine ⟨fun k => ?_, by rw [shut]; exact decide_eq_true (le_refl _), fun k => ?_, fun k j => ?_, fun k j => ?_⟩
  · cases wasOpen
    · rw [open']; exact decide_eq_true k
    · rw [shut]; exact decide_eq_true (le_trans _ _ _ less k)
  · cases wasOpen
    · rw [open']; exact decide_eq_false (not_le_of_lt _ _ (lt_le k less))
    · rw [shut]; exact decide_eq_false (not_le_of_lt _ _ k)
  · rw [open'] at k; rw [shut]
    exact decide_eq_true (le_trans _ _ _ (le_by (sub_nonneg (of_decide_eq_true k)) (by ring)) j)
  · rw [shut] at k; rw [open']
    have low := lt_of_not_le _ _ (of_decide_eq_false k)
    exact decide_eq_false (not_le_of_lt _ _ (le_lt j (lt_by (sub_pos low) (by ring))))

end Exact.synth.DynamicsExact
