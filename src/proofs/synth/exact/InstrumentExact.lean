import Order
import Formula_instrument_exact
/- Exact-arithmetic theorems for src/synth/src/instrument_exact.lean.
   Sources:
   - Välimäki, Pekonen & Nam, JASA 131(1), 2012 & Zavalishin, rev. 2.1.2, 2020 (acid sweep & resonance bounds).
   - Werner, Abel & Smith, DAFx-14, 2014 (monotonic exponential kick pitch drop & decay).
   - Chowning, JAES 21(7), 1973 (bounded 2-sample averaged FM operator self-feedback and phase modulation).
   - MIDI 1.0 Detailed Specification (pitch-bend span).
   - Scala .scl format & Mathews et al., JASA 84(4), 1988 (equal divisions multiply to the octave/tritave period). -/
open Field Exact Elementary
namespace Exact.synth.InstrumentExact
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-MODULES-ACIDSYNTHS]
    For every valid audio sample rate (`8000 ≤ sampleRate`), the swept TB-303 cutoff stays inside
    `[25, 0.42 * sampleRate]`, holds `cutoffHz` when `fEnv = 0` and `cutoffHz` is in range, and accented resonance
    stays inside `[0, 3.95]` while monotonically boosting unclipped resonance. -/
theorem acidSweepAndAccentInRange (cutoffHz envMod accentBoost fEnv sampleRate resonance : R) :
    acidCutoff cutoffHz envMod accentBoost fEnv sampleRate ≤ sampleRate * 0.42 ∧
    (25 ≤ sampleRate * 0.42 → 25 ≤ acidCutoff cutoffHz envMod accentBoost fEnv sampleRate) ∧
    (25 ≤ cutoffHz → cutoffHz ≤ sampleRate * 0.42 →
      acidCutoff cutoffHz envMod accentBoost 0 sampleRate = cutoffHz) ∧
    acidCutoff (100 : R) 0.25 0 1 48000 = 200 ∧
    acidCutoff (100 : R) 0.5 0 0.5 48000 = 200 ∧
    acidCutoff (100 : R) 0 0.4 1 48000 = 200 ∧
    acidCutoff (10 : R) 0 0 0 48000 = 25 ∧
    acidCutoff (40000 : R) 0 0 0 48000 = 20160 ∧
    0 ≤ acidResonance resonance accentBoost ∧
    acidResonance resonance accentBoost ≤ 3.95 ∧
    acidResonance (2.8 : R) 0.5 = 3.1 ∧
    acidResonance (-1 : R) 0 = 0 ∧
    acidResonance (3.8 : R) 1 = 3.95 := by
  have h0_le_395 : (0 : R) ≤ 3.95 := sci_nonneg 395 2
  have h25_200 : (25 : R) ≤ 200 := le_by (show (0 : R) ≤ 175 from nat_nonneg 175) (by ring)
  have h200_hi : (200 : R) ≤ 48000 * 0.42 := le_by (show (0 : R) ≤ 19960 from nat_nonneg 19960) (by ring)
  have octave : ∀ e : R, e = 1 → min (48000 * 0.42) (max 25 (100 * (2 : R) ^ e)) = 200 := by
    intro e h; rw [h, pow_one _ two_pos, show (100 : R) * 2 = 200 by ring, max_eq_r h25_200, min_eq_r h200_hi]
  unfold acidCutoff acidResonance
  refine ⟨min_le_l _ _, fun h => le_min_of h (le_max_l _ _), fun lo hi => ?_, octave _ (by ring), octave _ (by ring), octave _ (by ring),
    ?_, ?_, le_min_of h0_le_395 (le_max_l _ _), min_le_l _ _, ?_, ?_, ?_⟩
  · rw [show (envMod * 4 + accentBoost * 2.5) * (0 : R) = 0 by ring, pow_zero _ two_pos, show cutoffHz * 1 = cutoffHz by ring, max_eq_r lo, min_eq_r hi]
  · rw [show ((0 : R) * 4 + 0 * 2.5) * 0 = 0 by ring, pow_zero _ two_pos, max_eq_l (le_by (show (0 : R) ≤ 15 from nat_nonneg 15) (by ring)),
      min_eq_r (le_trans _ _ _ h25_200 h200_hi)]
  · rw [show ((0 : R) * 4 + 0 * 2.5) * 0 = 0 by ring, pow_zero _ two_pos, max_eq_r (le_by (show (0 : R) ≤ 39975 from nat_nonneg 39975) (by ring)),
      min_eq_l (le_by (show (0 : R) ≤ 19840 from nat_nonneg 19840) (by ring))]; ring
  · rw [show (2.8 : R) + 0.5 * 0.6 = 3.1 by ring, max_eq_r (show (0 : R) ≤ 3.1 from sci_nonneg 31 1), min_eq_r (le_by (show (0 : R) ≤ 0.85 from sci_nonneg 85 2) (by ring))]
  · rw [show (-1 : R) + 0 * 0.6 = -1 by ring, max_eq_l (le_by zero_le_one (by ring)), min_eq_r h0_le_395]
  · rw [show (3.8 : R) + 1 * 0.6 = 4.4 by ring, max_eq_r (show (0 : R) ≤ 4.4 from sci_nonneg 44 1), min_eq_l (le_by (show (0 : R) ≤ 0.45 from sci_nonneg 45 2) (by ring))]

/-- [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-MODULES-DRUMSYNTHS]
    Werner, Abel & Smith (2014): the exponential drum decay starts at `1`, stays in `[0, 1]`, and drops
    monotonically with time, so the kick drum pitch starts at `pitchStartHz`, drops monotonically toward `baseHz`,
    and stays inside `[baseHz, pitchStartHz]` for every non-negative time. -/
theorem kickPitchDropsMonotonically (baseHz pitchStartHz t1 t2 tau : R)
    (hb : baseHz ≤ pitchStartHz) (ht1 : 0 ≤ t1) (ht12 : t1 ≤ t2) (htau : 0 < tau) :
    0 ≤ drumDecay t1 tau ∧
    drumDecay t1 tau ≤ 1 ∧
    drumDecay 0 tau = 1 ∧
    drumDecay (1 : R) 2 = Exact.exp (-0.5) ∧
    drumDecay t2 tau ≤ drumDecay t1 tau ∧
    kickPitch baseHz pitchStartHz 0 tau = pitchStartHz ∧
    kickPitch (50 : R) 180 1 2 = 50 + 130 * Exact.exp (-0.5) ∧
    baseHz ≤ kickPitch baseHz pitchStartHz t1 tau ∧
    kickPitch baseHz pitchStartHz t1 tau ≤ pitchStartHz ∧
    kickPitch baseHz pitchStartHz t2 tau ≤ kickPitch baseHz pitchStartHz t1 tau := by
  have hinv : 0 ≤ inv tau := inv_nonneg htau
  have hle0 : -t1 / tau ≤ 0 := by rw [div_eq]; exact le_by (mul_nonneg _ _ ht1 hinv) (by ring)
  have hle12 : -t2 / tau ≤ -t1 / tau := by rw [div_eq, div_eq]; exact le_by (mul_nonneg _ _ (sub_nonneg ht12) hinv) (by ring)
  have hd0 : 0 ≤ drumDecay t1 tau := le_of_lt (exp_pos _)
  have hd1 : drumDecay t1 tau ≤ 1 := by unfold drumDecay; rw [← exp_zero (R := R)]; exact exp_mono _ _ hle0
  have hd_zero : drumDecay 0 tau = 1 := by unfold drumDecay; rw [div_eq, show -(0 : R) * inv tau = 0 by ring, exp_zero]
  have hd_half : drumDecay (1 : R) 2 = Exact.exp (-0.5) := by
    unfold drumDecay; congr 1; exact div_of (ne_of_lt two_pos) (by ring)
  have hd_mono : drumDecay t2 tau ≤ drumDecay t1 tau := by unfold drumDecay; exact exp_mono _ _ hle12
  refine ⟨hd0, hd1, hd_zero, hd_half, hd_mono, ?_, ?_, ?_, ?_, ?_⟩
  · unfold kickPitch; rw [hd_zero]; ring
  · unfold kickPitch; rw [hd_half]; ring
  · unfold kickPitch; exact le_by (mul_nonneg _ _ (sub_nonneg hb) hd0) (by ring)
  · unfold kickPitch; exact le_by (mul_nonneg _ _ (sub_nonneg hb) (sub_nonneg hd1)) (by ring)
  · unfold kickPitch; exact le_by (mul_nonneg _ _ (sub_nonneg hb) (sub_nonneg hd_mono)) (by ring)

/-- [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-MODULES-FMSYNTHS]
    Chowning (1973): for every feedback level in `[0, 1]` and unit-bounded previous operator samples `prev, prev2` in
    `[-1, 1]`, the two-sample averaged FM self-feedback phase stays within `[-pi * feedback, pi * feedback]` (at most
    `±pi`), cancels opposite-phase Nyquist oscillations to `0`, and every FM operator output stays in `[-1, 1]`. -/
theorem fmFeedbackBounded (feedback prev prev2 phase modRad : R)
    (hf0 : 0 ≤ feedback) (hf1 : feedback ≤ 1)
    (hp1l : -1 ≤ prev) (hp1h : prev ≤ 1) (hp2l : -1 ≤ prev2) (hp2h : prev2 ≤ 1) :
    -(feedback * 3.141592653589793) ≤ fmFeedbackPhase feedback prev prev2 ∧
    fmFeedbackPhase feedback prev prev2 ≤ feedback * 3.141592653589793 ∧
    -3.141592653589793 ≤ fmFeedbackPhase feedback prev prev2 ∧
    fmFeedbackPhase feedback prev prev2 ≤ 3.141592653589793 ∧
    fmFeedbackPhase 0 prev prev2 = 0 ∧
    fmFeedbackPhase feedback prev (-prev) = 0 ∧
    fmFeedbackPhase (1 : R) 1 1 = 3.141592653589793 ∧
    -1 ≤ fmOperatorOut phase modRad ∧
    fmOperatorOut phase modRad ≤ 1 ∧
    fmOperatorOut (0 : R) 0 = 0 ∧
    fmOperatorOut (0 : R) 1 = Exact.sin 1 ∧
    fmOperatorOut (0.25 : R) 0 = Exact.sin (0.25 * 6.283185307179586) := by
  have hpi : (0 : R) ≤ 3.141592653589793 := sci_nonneg 3141592653589793 15
  have hfpi : 0 ≤ feedback * 3.141592653589793 := mul_nonneg _ _ hf0 hpi
  have hsumL : (-2 : R) ≤ prev + prev2 := le_by (add_nonneg (sub_nonneg hp1l) (sub_nonneg hp2l)) (by ring)
  have hsumH : prev + prev2 ≤ 2 := le_by (add_nonneg (sub_nonneg hp1h) (sub_nonneg hp2h)) (by ring)
  have hlo : -(feedback * 3.141592653589793) ≤ fmFeedbackPhase feedback prev prev2 := by
    unfold fmFeedbackPhase
    exact le_by (mul_nonneg _ _ (mul_nonneg _ _ hfpi half_nonneg) (sub_nonneg hsumL)) (by ring)
  have hhi : fmFeedbackPhase feedback prev prev2 ≤ feedback * 3.141592653589793 := by
    unfold fmFeedbackPhase
    exact le_by (mul_nonneg _ _ (mul_nonneg _ _ hfpi half_nonneg) (sub_nonneg hsumH)) (by ring)
  have hfp_le_pi : feedback * 3.141592653589793 ≤ 3.141592653589793 :=
    le_by (mul_nonneg _ _ (sub_nonneg hf1) hpi) (by ring)
  have hsinB : -1 ≤ fmOperatorOut phase modRad ∧ fmOperatorOut phase modRad ≤ 1 := by
    unfold fmOperatorOut
    have hsq := sin_sq_add_cos_sq (6.283185307179586 * phase + modRad)
    have hle1 : Exact.sin (6.283185307179586 * phase + modRad) * Exact.sin (6.283185307179586 * phase + modRad) ≤ 1 :=
      le_by (square_nonneg (Exact.cos (6.283185307179586 * phase + modRad))) (by rw [← hsq]; ring)
    constructor
    · exact le_of_not_lt fun hlt' => by
        have p1 : 0 < -1 - Exact.sin (6.283185307179586 * phase + modRad) := sub_pos hlt'
        have p2 : 0 < 1 - Exact.sin (6.283185307179586 * phase + modRad) := lt_by (add_pos two_pos (le_of_lt p1)) (by ring)
        exact not_le_of_lt _ _ (lt_by (mul_pos p1 p2) (by ring)) hle1
    · exact le_of_not_lt fun hgt' => by
        have p1 : 0 < Exact.sin (6.283185307179586 * phase + modRad) - 1 := sub_pos hgt'
        have p2 : 0 < Exact.sin (6.283185307179586 * phase + modRad) + 1 := lt_by (add_pos two_pos (le_of_lt p1)) (by ring)
        exact not_le_of_lt _ _ (lt_by (mul_pos p1 p2) (by ring)) hle1
  refine ⟨hlo, hhi, le_trans _ _ _ (le_by (mul_nonneg _ _ (sub_nonneg hf1) hpi) (by ring)) hlo,
    le_trans _ _ _ hhi hfp_le_pi, by unfold fmFeedbackPhase; ring, by unfold fmFeedbackPhase; ring,
    by unfold fmFeedbackPhase; ring, hsinB.1, hsinB.2, ?_, ?_, ?_⟩
  · unfold fmOperatorOut; rw [show 6.283185307179586 * (0 : R) + 0 = 0 by ring, sin_zero]
  · unfold fmOperatorOut; congr 1; ring
  · unfold fmOperatorOut; congr 1; ring

/-- [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-MODULES-POLYVOICES]
    MIDI pitch bend stays strictly within `[currentNote - bendRange, currentNote + bendRange]` for every wheel
    position in `[-1, 1]`, hits both endpoints at `±1`, and leaves pitch untouched at centre wheel `0`. -/
theorem polyBentNoteBounded (currentNote pitchBend bendRange : R)
    (hbL : -1 ≤ pitchBend) (hbH : pitchBend ≤ 1) (hr : 0 ≤ bendRange) :
    currentNote - bendRange ≤ polyBentNote currentNote pitchBend bendRange ∧
    polyBentNote currentNote pitchBend bendRange ≤ currentNote + bendRange ∧
    polyBentNote currentNote 0 bendRange = currentNote ∧
    polyBentNote currentNote 1 bendRange = currentNote + bendRange ∧
    polyBentNote currentNote (-1) bendRange = currentNote - bendRange ∧
    polyBentNote (69 : R) 0.5 2 = 70 := by
  unfold polyBentNote
  exact ⟨le_by (mul_nonneg _ _ (sub_nonneg hbL) hr) (by ring),
    le_by (mul_nonneg _ _ (sub_nonneg hbH) hr) (by ring),
    by ring, by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-MODULES-MICROTONALTUNINGS] [SYNTH-MODULES-SUPEROSCILLATORS]
    Scala format & Mathews et al. (1988): `steps` equal divisions add up to the whole period, and cents multiply frequencies: 1200 double
    one, `1200 log 3 / log 2` (the Bohlen–Pierce tritave) triple it, intervals add, as many cents up as down meet in the root,
    and a fraction of a cent stays within the octave. -/
theorem equalDivisionMultipliesToPeriod (rootHz periodCents steps c1 c2 : R) (hs : 0 < steps) :
    edoDegreeCents steps periodCents steps = periodCents ∧
    edoDegreeCents 0 periodCents steps = 0 ∧
    edoDegreeCents (3 : R) 1200 12 = 300 ∧
    centsFrequency rootHz 0 = rootHz ∧
    centsFrequency rootHz 1200 = 2 * rootHz ∧
    centsFrequency (1 : R) 0.03 ≤ 2 ∧
    centsFrequency rootHz (c1 + c2) = centsFrequency rootHz c1 * centsFrequency 1 c2 ∧
    centsFrequency rootHz c1 * centsFrequency rootHz (-c1) = rootHz * rootHz ∧
    centsFrequency rootHz (1200 * (Exact.log (3 : R) / Exact.log (2 : R))) = 3 * rootHz := by
  have h1200 : (1200 : R) ≠ 0 := ne_of_lt (by rw [show (1200 : R) = 1 + 1199 by ring]; exact add_pos one_pos (nat_nonneg 1199))
  have h12 : (12 : R) ≠ 0 := ne_of_lt (by rw [show (12 : R) = 1 + 11 by ring]; exact add_pos one_pos (nat_nonneg 11))
  have hlog2ne : Exact.log (2 : R) ≠ 0 := fun none => by
    have two := exp_log (2 : R) two_pos
    rw [none, exp_zero] at two
    exact ne_of_lt (lt_by one_pos (by ring) : (1 : R) < 2) two.symm
  have zeroCents : (0 : R) / 1200 = 0 := by rw [div_eq]; ring
  have log2_nonneg : 0 ≤ Exact.log (2 : R) := le_of_not_lt fun under => by
    have below := exp_mono _ _ (le_of_lt under)
    rw [exp_log _ two_pos, exp_zero] at below
    exact not_le_of_lt _ _ (lt_by one_pos (by ring) : (1 : R) < 2) below
  refine ⟨?_, by unfold edoDegreeCents; ring, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold edoDegreeCents edoStepCents
    rw [div_eq, show steps * (periodCents * inv steps) = periodCents * (steps * inv steps) by ring, mul_inv _ (ne_of_lt hs)]; ring
  · unfold edoDegreeCents edoStepCents
    rw [show (1200 : R) / 12 = 100 by exact div_of h12 (by ring)]; ring
  · unfold centsFrequency; rw [zeroCents, pow_zero _ two_pos]; ring
  · unfold centsFrequency; rw [show (1200 : R) / 1200 = 1 by exact div_of h1200 (by ring), pow_one _ two_pos]; ring
  · unfold centsFrequency
    have within := exp_mono (0.000025 * Exact.log (2 : R)) (Exact.log 2)
      (le_by (mul_nonneg _ _ log2_nonneg (show (0 : R) ≤ 0.999975 from sci_nonneg 999975 6)) (by ring))
    rw [exp_log _ two_pos] at within
    rw [show (0.03 : R) / 1200 = 0.000025 by exact div_of h1200 (by ring), pow_eq _ _ two_pos]
    exact le_by (sub_nonneg within) (by ring)
  · unfold centsFrequency
    rw [show (c1 + c2) / 1200 = c1 / 1200 + c2 / 1200 by rw [div_eq, div_eq, div_eq]; ring, pow_add _ _ _ two_pos]; ring
  · unfold centsFrequency
    rw [show rootHz * (2 : R) ^ (c1 / 1200) * (rootHz * (2 : R) ^ (-c1 / 1200)) = rootHz * rootHz * ((2 : R) ^ (c1 / 1200) * (2 : R) ^ (-c1 / 1200)) by ring,
      ← pow_add _ _ _ two_pos, show c1 / 1200 + -c1 / 1200 = 0 by rw [div_eq, div_eq]; ring, pow_zero _ two_pos]; ring
  · unfold centsFrequency
    rw [pow_eq _ _ two_pos, show 1200 * (Exact.log (3 : R) / Exact.log 2) / 1200 * Exact.log 2 = Exact.log 3 by
      rw [div_eq, div_eq, show 1200 * (Exact.log (3 : R) * inv (Exact.log 2)) * inv 1200 * Exact.log 2 =
          Exact.log 3 * (1200 * inv 1200) * (Exact.log 2 * inv (Exact.log 2)) by ring, mul_inv _ h1200, mul_inv _ hlog2ne]; ring,
      exp_log _ three_pos]; ring

end Exact.synth.InstrumentExact
