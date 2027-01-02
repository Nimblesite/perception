import Order
import Formula_spectral_exact
/- Exact-arithmetic theorems for src/synth/src/spectral_exact.lean.
   Sources:
   - Cooley & Tukey, Math. Comp. 19(90), 1965 (real-FFT half-size split/join exact inverse).
   - Allen & Rabiner, Proc. IEEE 65(11), 1977 & Harris, Proc. IEEE 66(1), eq. (27a), 1978 (WOLA squared-Hann sum).
   - Laroche & Dolson, WASPAA 1999 (identity phase locking and shifted peak neighbourhoods).
   - Serra & Smith, CMJ 14(4), 1990 & Tellman, Haken & Holloway, JAES 43(9), 1995 (partial morph endpoints).
   - de Cheveigne & Kawahara, JASA 111(4), eq. (8), 2002 (YIN cumulative mean normalized difference).
   - Ellis, JNMR 36(1), 2007 (tempo autocorrelation lag and 120 BPM log-Gaussian prior).
   - Bello et al., IEEE TSAP 13(5), 2005 (percussive onset detection energy).
   - Welch, IEEE TAE 15(2), 1967 (contiguous octave-band spectral partition).
   - ITU-R BS.1770 & EBU Tech 3341 (-70 LUFS absolute and -10 LU relative loudness gates). -/
open Field Exact Elementary
namespace Exact.synth.SpectralExact
variable {R : Type} [Elementary R]

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-FFTS]
    Cooley & Tukey (1965): repacking the real-FFT split bins `(X_k, conj X_{N/2 - k})` via `realFftJoin` with inverse
    twiddle `(cos theta, sin theta)` recovers the exact half-size complex FFT bin `(aRe, aIm)` for every bin and
    angle, proving the forward/inverse real-FFT split-join pair is an exact inverse. -/
theorem realFftRoundtrip (aRe aIm bRe bIm theta : R) :
    let c := Exact.cos theta
    let s := Exact.sin theta
    let xRe := realFftSplitRe aRe aIm bRe (-bIm) c (-s)
    let xIm := realFftSplitIm aRe aIm bRe (-bIm) c (-s)
    let yRe := realFftSplitRe bRe bIm aRe (-aIm) (-c) (-s)
    let yIm := -realFftSplitIm bRe bIm aRe (-aIm) (-c) (-s)
    realFftJoinRe xRe xIm yRe yIm c s = aRe ∧
    realFftJoinIm xRe xIm yRe yIm c s = aIm ∧
    realFftSplitRe (2 : R) 0 2 0 1 0 = 2 ∧
    realFftSplitIm (2 : R) 4 0 2 0 1 = 4 ∧
    realFftJoinRe (2 : R) 4 0 2 0 1 = 0 ∧
    realFftJoinIm (2 : R) 4 0 2 1 0 = 4 := by
  dsimp only
  unfold realFftSplitRe realFftSplitIm realFftJoinRe realFftJoinIm
  dsimp only
  have hpy := sin_sq_add_cos_sq theta
  refine ⟨?_, ?_, by ring, by ring, by ring, by ring⟩
  · have hstep : 0.5 * (0.5 * (aRe + bRe) + (0.5 * (aIm - -bIm) * Exact.cos theta - -0.5 * (aRe - bRe) * -Exact.sin theta) +
        (0.5 * (bRe + aRe) + (0.5 * (bIm - -aIm) * -Exact.cos theta - -0.5 * (bRe - aRe) * -Exact.sin theta))) -
        (0.5 * (0.5 * (aRe + bRe) + (0.5 * (aIm - -bIm) * Exact.cos theta - -0.5 * (aRe - bRe) * -Exact.sin theta) -
        (0.5 * (bRe + aRe) + (0.5 * (bIm - -aIm) * -Exact.cos theta - -0.5 * (bRe - aRe) * -Exact.sin theta))) * Exact.sin theta +
        0.5 * (0.5 * (aIm + -bIm) + (0.5 * (aIm - -bIm) * -Exact.sin theta + -0.5 * (aRe - bRe) * Exact.cos theta) -
        -(0.5 * (bIm + -aIm) + (0.5 * (bIm - -aIm) * -Exact.sin theta + -0.5 * (bRe - aRe) * -Exact.cos theta))) * Exact.cos theta) =
        0.5 * (aRe + bRe) + 0.5 * (aRe - bRe) * (Exact.sin theta * Exact.sin theta + Exact.cos theta * Exact.cos theta) := by ring
    rw [hstep, hpy]; ring
  · have hstep : 0.5 * (0.5 * (aIm + -bIm) + (0.5 * (aIm - -bIm) * -Exact.sin theta + -0.5 * (aRe - bRe) * Exact.cos theta) +
        -(0.5 * (bIm + -aIm) + (0.5 * (bIm - -aIm) * -Exact.sin theta + -0.5 * (bRe - aRe) * -Exact.cos theta))) +
        (0.5 * (0.5 * (aRe + bRe) + (0.5 * (aIm - -bIm) * Exact.cos theta - -0.5 * (aRe - bRe) * -Exact.sin theta) -
        (0.5 * (bRe + aRe) + (0.5 * (bIm - -aIm) * -Exact.cos theta - -0.5 * (bRe - aRe) * -Exact.sin theta))) * Exact.cos theta -
        0.5 * (0.5 * (aIm + -bIm) + (0.5 * (aIm - -bIm) * -Exact.sin theta + -0.5 * (aRe - bRe) * Exact.cos theta) -
        -(0.5 * (bIm + -aIm) + (0.5 * (bIm - -aIm) * -Exact.sin theta + -0.5 * (bRe - aRe) * -Exact.cos theta))) * Exact.sin theta) =
        0.5 * (aIm - bIm) + 0.5 * (aIm + bIm) * (Exact.sin theta * Exact.sin theta + Exact.cos theta * Exact.cos theta) := by ring
    rw [hstep, hpy]; ring

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRALMATH]
    Equal-tempered pitch ratio: `0` semitones gives `1`, `+12` semitones or `+1200` cents doubles frequency, `-12`
    semitones halves frequency, and shifts compose multiplicatively. -/
theorem semitoneRatioExact (s1 s2 c1 c2 : R) :
    pitchShiftRatio (0 : R) 0 = 1 ∧
    pitchShiftRatio (12 : R) 0 = 2 ∧
    pitchShiftRatio (-12 : R) 0 * 2 = 1 ∧
    pitchShiftRatio (0 : R) 1200 = 2 ∧
    pitchShiftRatio (0 : R) 3 = pitchShiftRatio (0.03 : R) 0 ∧
    pitchShiftRatio (s1 + s2) (c1 + c2) = pitchShiftRatio s1 c1 * pitchShiftRatio s2 c2 := by
  have h100 : (100 : R) ≠ 0 := ne_of_lt (by rw [show (100 : R) = 1 + 99 by ring]; exact add_pos one_pos (nat_nonneg 99))
  have h12 : (12 : R) ≠ 0 := ne_of_lt (by rw [show (12 : R) = 1 + 11 by ring]; exact add_pos one_pos (nat_nonneg 11))
  have none : (0 : R) / 100 = 0 := by rw [div_eq]; ring
  have up : ((12 : R) + 0 / 100) / 12 = 1 := by rw [none]; exact div_of h12 (by ring)
  have down : ((-12 : R) + 0 / 100) / 12 = -1 := by rw [none]; exact div_of h12 (by ring)
  unfold pitchShiftRatio
  refine ⟨?_, by rw [up, pow_one _ two_pos], ?_, ?_, ?_, ?_⟩
  · rw [none, show ((0 : R) + 0) / 12 = 0 by rw [div_eq]; ring, pow_zero _ two_pos]
  · have whole := pow_add (2 : R) (-1) 1 two_pos
    rw [pow_one _ two_pos, show (-1 : R) + 1 = 0 by ring, pow_zero _ two_pos] at whole
    rw [down]; exact whole.symm
  · rw [show (1200 : R) / 100 = 12 by exact div_of h100 (by ring), show ((0 : R) + 12) / 12 = 1 by exact div_of h12 (by ring), pow_one _ two_pos]
  · rw [none, show (3 : R) / 100 = 0.03 by exact div_of h100 (by ring), show (0 : R) + 0.03 = 0.03 + 0 by ring]
  · rw [show (s1 + s2 + (c1 + c2) / 100) / 12 = (s1 + c1 / 100) / 12 + (s2 + c2 / 100) / 12 by
      rw [div_eq, div_eq, div_eq, div_eq, div_eq, div_eq]; ring, pow_add _ _ _ two_pos]

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRALSTREAMS]
    Allen & Rabiner (1977) and Harris (1978, eq. 27a): summing four quarter-hop-staggered squared Hann windows gives
    identically `1.5` at every sample (edges included), and multiplying by `wolaScale size (size / 4)` yields exact
    unity reconstruction `1` (and likewise `3 * wolaScale size (size / 8) = 1` for 8× overlap). -/
theorem wolaHannSquaredReconstructs (size theta : R) (hs : 0 < size) :
    let pair1 := (0.5 - 0.5 * Exact.cos theta) * (0.5 - 0.5 * Exact.cos theta) +
      (0.5 + 0.5 * Exact.cos theta) * (0.5 + 0.5 * Exact.cos theta)
    let pair2 := (0.5 - 0.5 * Exact.sin theta) * (0.5 - 0.5 * Exact.sin theta) +
      (0.5 + 0.5 * Exact.sin theta) * (0.5 + 0.5 * Exact.sin theta)
    pair1 + pair2 = 1.5 ∧
    (pair1 + pair2) * wolaScale size (size / 4) = 1 ∧
    3 * wolaScale size (size / 8) = 1 ∧
    wolaScale (8 : R) 3 = 1 := by
  have h3s : 3 * size ≠ 0 := mul_ne (ne_of_lt (by rw [show (3 : R) = 1 + 2 by ring]; exact add_pos one_pos (nat_nonneg 2))) (ne_of_lt hs)
  have h4ne : (4 : R) ≠ 0 := ne_of_lt (by rw [show (4 : R) = 1 + 3 by ring]; exact add_pos one_pos (nat_nonneg 3))
  have h8ne : (8 : R) ≠ 0 := ne_of_lt (by rw [show (8 : R) = 1 + 7 by ring]; exact add_pos one_pos (nat_nonneg 7))
  have h24ne : (3 : R) * 8 ≠ 0 := mul_ne (ne_of_lt (by rw [show (3 : R) = 1 + 2 by ring]; exact add_pos one_pos (nat_nonneg 2))) h8ne
  have hpy := sin_sq_add_cos_sq theta
  dsimp only
  have hsum : ((0.5 - 0.5 * Exact.cos theta) * (0.5 - 0.5 * Exact.cos theta) +
      (0.5 + 0.5 * Exact.cos theta) * (0.5 + 0.5 * Exact.cos theta)) +
      ((0.5 - 0.5 * Exact.sin theta) * (0.5 - 0.5 * Exact.sin theta) +
       (0.5 + 0.5 * Exact.sin theta) * (0.5 + 0.5 * Exact.sin theta)) = 1.5 := by
    rw [show (0.5 - 0.5 * Exact.cos theta) * (0.5 - 0.5 * Exact.cos theta) +
          (0.5 + 0.5 * Exact.cos theta) * (0.5 + 0.5 * Exact.cos theta) +
          ((0.5 - 0.5 * Exact.sin theta) * (0.5 - 0.5 * Exact.sin theta) +
           (0.5 + 0.5 * Exact.sin theta) * (0.5 + 0.5 * Exact.sin theta)) =
        1 + 0.5 * (Exact.sin theta * Exact.sin theta + Exact.cos theta * Exact.cos theta) by ring, hpy]; ring
  refine ⟨hsum, ?_, ?_, ?_⟩
  · rw [hsum]; unfold wolaScale
    have h4 : 8 * (size / 4) = 2 * size := by
      rw [div_eq, show (8 : R) * (size * inv 4) = 2 * size * (4 * inv 4) by ring, mul_inv _ h4ne]; ring
    rw [h4, div_eq, show (1.5 : R) * (2 * size * inv (3 * size)) = (3 * size) * inv (3 * size) by ring, mul_inv _ h3s]
  · unfold wolaScale
    have h8 : 8 * (size / 8) = size := by
      rw [div_eq, show (8 : R) * (size * inv 8) = size * (8 * inv 8) by ring, mul_inv _ h8ne]; ring
    rw [h8, div_eq, show (3 : R) * (size * inv (3 * size)) = (3 * size) * inv (3 * size) by ring, mul_inv _ h3s]
  · unfold wolaScale; exact div_of h24ne (by ring)

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRALFRAMES]
    Temporal magnitude smear stays non-negative and within `[0, bound]` for every `amount` in `[0, 1]`, holds
    `current` at `amount = 0`, holds `held` at `amount = 1`, and preserves steady magnitudes. -/
theorem smearLevelBounded (current held amount bound : R)
    (hc0 : 0 ≤ current) (hcB : current ≤ bound) (hh0 : 0 ≤ held) (hhB : held ≤ bound)
    (ha0 : 0 ≤ amount) (ha1 : amount ≤ 1) :
    0 ≤ smearLevel current held amount ∧
    smearLevel current held amount ≤ bound ∧
    smearLevel current held 0 = current ∧
    smearLevel current held 1 = held ∧
    smearLevel current current amount = current ∧
    smearLevel (0 : R) 2 0.5 = 1 := by
  have h1a : 0 ≤ 1 - amount := sub_nonneg ha1
  unfold smearLevel
  refine ⟨le_by (add_nonneg (mul_nonneg _ _ hc0 h1a) (mul_nonneg _ _ hh0 ha0)) (by ring),
    le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg hcB) h1a) (mul_nonneg _ _ (sub_nonneg hhB) ha0)) (by ring),
    by ring, by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRALPEAKS]
    Laroche & Dolson (1999): under identity phase locking, every neighbour in a shifted peak region preserves its
    exact phase difference `neighborAnal - peakAnal` relative to the peak's synthesis phase `peakSynth`, and the peak
    itself maps identically to `peakSynth`. -/
theorem peakRegionMovesUnchanged (peakSynth neighborAnal peakAnal : R) :
    lockedNeighborPhase peakSynth neighborAnal peakAnal - peakSynth = neighborAnal - peakAnal ∧
    lockedNeighborPhase peakSynth peakAnal peakAnal = peakSynth ∧
    lockedNeighborPhase (1 : R) 0.5 0.25 = 1.25 := by
  unfold lockedNeighborPhase
  exact ⟨by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRALPARTIALS] [SYNTH-MODULES-SPECTRALFRAMES]
    Serra & Smith (1990) and Tellman, Haken & Holloway (1995): at `amount = 0` a partial morph reproduces the main
    spectrum with side partials faded to `0`, at `amount = 1` it reproduces the side spectrum with main partials
    faded to `0`, and identical inputs stay fixed for every `amount`. -/
theorem partialMorphEndpoints (main side amount : R) (hm : 0 ≤ main) (hs : 0 ≤ side) :
    partialMorph main side (0 : R) = main ∧
    partialMorph main side (1 : R) = side ∧
    partialMorph main main amount = main ∧
    1000000 * partialMorph (0.000000002 : R) 0.000000002 0 = 1000000 * 0.000000002 ∧
    1000000 * partialMorph (0.000000002 : R) 0.000000002 1 = 1000000 * 0.000000002 ∧
    fadeOutWeight main 0 = main ∧ fadeOutWeight main 1 = 0 ∧ fadeOutWeight (2 : R) 0.25 = 1.5 ∧
    fadeInWeight side 0 = 0 ∧ fadeInWeight side 1 = side ∧ fadeInWeight (2 : R) 0.25 = 0.5 := by
  have heps : (0 : R) < 0.000000001 := lt_of_le_ne (sci_nonneg 1 9) fun e => zero_ne_one (R := R) (by
    rw [show (1 : R) = 1000000000 * 0.000000001 by ring, ← e]; ring)
  have hmPos : 0 < main + 0.000000001 := lt_by (add_pos heps hm) (by ring)
  have hsPos : 0 < side + 0.000000001 := lt_by (add_pos heps hs) (by ring)
  have h2nonneg : (0 : R) ≤ 0.000000002 := sci_nonneg 2 9
  have h2Pos : (0 : R) < 0.000000002 + 0.000000001 := lt_by (add_pos heps h2nonneg) (by ring)
  unfold partialMorph fadeOutWeight fadeInWeight
  refine ⟨?_, ?_, ?_, ?_, ?_, by ring, by ring, by ring, by ring, by ring, by ring⟩
  · rw [show (1 - (0 : R)) * Exact.log (main + 0.000000001) + 0 * Exact.log (side + 0.000000001) =
        Exact.log (main + 0.000000001) by ring, exp_log _ hmPos]; ring
  · rw [show (1 - (1 : R)) * Exact.log (main + 0.000000001) + 1 * Exact.log (side + 0.000000001) =
        Exact.log (side + 0.000000001) by ring, exp_log _ hsPos]; ring
  · rw [show (1 - amount) * Exact.log (main + 0.000000001) + amount * Exact.log (main + 0.000000001) =
        Exact.log (main + 0.000000001) by ring, exp_log _ hmPos]; ring
  · rw [show (1 - (0 : R)) * Exact.log (0.000000002 + 0.000000001) + 0 * Exact.log (0.000000002 + 0.000000001) =
        Exact.log (0.000000002 + 0.000000001) by ring, exp_log _ h2Pos]; ring
  · rw [show (1 - (1 : R)) * Exact.log (0.000000002 + 0.000000001) + 1 * Exact.log (0.000000002 + 0.000000001) =
        Exact.log (0.000000002 + 0.000000001) by ring, exp_log _ h2Pos]; ring

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-PITCHTRACKERS]
    de Cheveigne & Kawahara (YIN, 2002, eq. 8): for every positive cumulative sum `0 < runSum`, the cumulative mean
    normalized difference function is non-negative for non-negative differences, hits exact `0` at a zero-difference
    period, equals `1` when the difference equals the running mean, and satisfies `cmndf * runSum = diff * tau`. -/
theorem yinNormalizedDifference (diff tau runSum : R) (hd : 0 ≤ diff) (ht : 0 < tau) (hr : 0 < runSum) :
    0 ≤ yinCmndf diff tau runSum ∧
    yinCmndf diff tau runSum * runSum = diff * tau ∧
    yinCmndf 0 tau runSum = 0 ∧
    (0 < diff → yinCmndf diff tau (diff * tau) = 1) ∧
    yinCmndf (2 : R) 3 4 = 1.5 := by
  have h4ne : (4 : R) ≠ 0 := ne_of_lt (by rw [show (4 : R) = 1 + 3 by ring]; exact add_pos one_pos (nat_nonneg 3))
  unfold yinCmndf
  refine ⟨by rw [div_eq]; exact mul_nonneg _ _ (mul_nonneg _ _ hd (le_of_lt ht)) (inv_nonneg hr),
    div_mul (ne_of_lt hr), by rw [div_eq]; ring, ?_, div_of h4ne (by ring)⟩
  intro hdpos
  exact div_of (ne_of_lt (mul_pos hdpos ht)) (by ring)

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-AUTOTUNE] [SYNTH-MODULES-PITCHTRACKERS]
    Applying `autotuneShift` at full strength `1` lands a detected pitch identically on the target scale note
    `targetMidi`, leaves it untouched at `strength = 0`, and stays monotonically between `detectedMidi` and
    `targetMidi` for every `strength` in `[0, 1]`. -/
theorem autotuneLandsOnScale (detected target strength : R) (hs0 : 0 ≤ strength) (hs1 : strength ≤ 1) :
    detected + autotuneShift detected target 1 = target ∧
    detected + autotuneShift detected target 0 = detected ∧
    (detected ≤ target →
      detected ≤ detected + autotuneShift detected target strength ∧
      detected + autotuneShift detected target strength ≤ target) ∧
    (target ≤ detected →
      target ≤ detected + autotuneShift detected target strength ∧
      detected + autotuneShift detected target strength ≤ detected) ∧
    autotuneShift (60 : R) 62 0.5 = 1 := by
  unfold autotuneShift
  refine ⟨by ring, by ring, ?_, ?_, by ring⟩
  · intro hle
    exact ⟨le_by (mul_nonneg _ _ (sub_nonneg hle) hs0) (by ring),
      le_by (mul_nonneg _ _ (sub_nonneg hle) (sub_nonneg hs1)) (by ring)⟩
  · intro hge
    exact ⟨le_by (mul_nonneg _ _ (sub_nonneg hge) (sub_nonneg hs1)) (by ring),
      le_by (mul_nonneg _ _ (sub_nonneg hge) hs0) (by ring)⟩

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-TEMPOKEY]
    Ellis (2007): `tempoFromLag` satisfies `bpm * lag = 60 * fps` (halving when lag doubles), and the log-Gaussian
    tempo prior peaks at exactly `1.08` at `120 BPM` while staying inside `[1, 1.08]`. -/
theorem tempoLagAndPrior (fps lag bpm : R) (hl : 0 < lag) (hb : 0 < bpm) :
    tempoFromLag fps lag * lag = 60 * fps ∧
    tempoFromLag (2 : R) 60 = 2 ∧
    tempoFromLag fps (lag * 2) * 2 = tempoFromLag fps lag ∧
    1 ≤ tempoPriorGain bpm ∧
    tempoPriorGain bpm ≤ 1.08 ∧
    tempoPriorGain (120 : R) = 1.08 ∧
    tempoPriorGain (120 * Exact.exp (2 : R)) = 1 + 0.08 * Exact.exp (-8) := by
  have h60ne : (60 : R) ≠ 0 := ne_of_lt (by rw [show (60 : R) = 1 + 59 by ring]; exact add_pos one_pos (nat_nonneg 59))
  have h120ne : (120 : R) ≠ 0 := ne_of_lt (by rw [show (120 : R) = 1 + 119 by ring]; exact add_pos one_pos (nat_nonneg 119))
  have h05ne : (0.5 : R) ≠ 0 := ne_of_lt (lt_of_le_ne half_nonneg fun e => zero_ne_one (R := R) (by
    rw [show (1 : R) = 0.5 * 2 by ring, ← e]; ring))
  have h2lne : lag * 2 ≠ 0 := mul_ne (ne_of_lt hl) (ne_of_lt two_pos)
  have h08 : (0 : R) ≤ 0.08 := sci_nonneg 8 2
  have _ := hb
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold tempoFromLag; exact div_mul (ne_of_lt hl)
  · unfold tempoFromLag; exact div_of h60ne (by ring)
  · unfold tempoFromLag
    rw [div_eq, div_eq, show 60 * fps * inv (lag * 2) * 2 = 60 * fps * (2 * inv (lag * 2)) by ring]
    have hinv : (2 : R) * inv (lag * 2) = inv lag := by
      have h1 : (2 * inv (lag * 2)) * lag = 1 := by
        rw [show 2 * inv (lag * 2) * lag = (lag * 2) * inv (lag * 2) by ring, mul_inv _ h2lne]
      rw [← mul_one (inv lag), ← h1, show inv lag * (2 * inv (lag * 2) * lag) =
          (2 * inv (lag * 2)) * (lag * inv lag) by ring, mul_inv _ (ne_of_lt hl)]; ring
    rw [hinv]
  · unfold tempoPriorGain; dsimp only
    exact le_by (mul_nonneg _ _ h08 (le_of_lt (exp_pos _))) (by ring)
  · unfold tempoPriorGain; dsimp only
    have hsq : 0 ≤ (Exact.log (bpm / 120) / 0.5) * (Exact.log (bpm / 120) / 0.5) := square_nonneg _
    have hneg : -0.5 * (Exact.log (bpm / 120) / 0.5) * (Exact.log (bpm / 120) / 0.5) ≤ 0 :=
      le_by (mul_nonneg _ _ half_nonneg hsq) (by ring)
    have hexp : Exact.exp (-0.5 * (Exact.log (bpm / 120) / 0.5) * (Exact.log (bpm / 120) / 0.5)) ≤ 1 := by
      rw [← exp_zero (R := R)]; exact exp_mono _ _ hneg
    exact le_by (mul_nonneg _ _ h08 (sub_nonneg hexp)) (by ring)
  · unfold tempoPriorGain; dsimp only
    have h120 : (120 : R) / 120 = 1 := div_of h120ne (by ring)
    have hlog1 : Exact.log (1 : R) = 0 := by rw [← exp_zero (R := R), log_exp]
    rw [h120, hlog1, div_eq, show -0.5 * (0 * inv (0.5 : R)) * (0 * inv (0.5 : R)) = 0 by ring, exp_zero]; ring
  · unfold tempoPriorGain; dsimp only
    have hdiv : (120 * Exact.exp (2 : R)) / 120 = Exact.exp 2 := div_of h120ne (by ring)
    have h2div : (2 : R) / 0.5 = 4 := div_of h05ne (by ring)
    rw [hdiv, log_exp, h2div, show (-0.5 : R) * 4 * 4 = -8 by ring]

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-BEATSLICERS]
    Bello et al. (2005): the combined amplitude and first-difference onset energy term is always non-negative,
    vanishes at silence, equals `0.5 x^2` on steady signals, and amplifies sharp sign-reversing transients by `5x`
    (`2.5 x^2`). -/
theorem onsetEnergyNonneg (x prev : R) :
    0 ≤ onsetEnergyTerm x prev ∧
    onsetEnergyTerm (0 : R) 0 = 0 ∧
    onsetEnergyTerm x x = 0.5 * (x * x) ∧
    onsetEnergyTerm x (-x) = 2.5 * (x * x) ∧
    onsetEnergyTerm (1 : R) 0 = 1 := by
  unfold onsetEnergyTerm
  refine ⟨?_, by ring, by ring, by ring, by ring⟩
  have h1 : 0 ≤ 0.5 * (x * x) := mul_nonneg _ _ half_nonneg (square_nonneg x)
  have h2 : 0 ≤ 0.5 * ((x - prev) * (x - prev)) := mul_nonneg _ _ half_nonneg (square_nonneg (x - prev))
  exact le_by (add_nonneg h1 h2) (by ring)

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-SPECTRA]
    Welch (1967): adjacent octave bands `[c / sqrt 2, c * sqrt 2)` meet edge-to-edge with zero gap and zero overlap
    (`octaveUpper c = octaveLower (2 * c)`) and span an exact `2:1` octave ratio. -/
theorem octaveBandsPartitionSpectrum (centre : R) (hc : 0 < centre) :
    octaveUpper centre = octaveLower (2 * centre) ∧
    octaveLower centre < centre ∧
    centre < octaveUpper centre ∧
    octaveUpper centre / octaveLower centre = 2 := by
  have hsq2 : Exact.sqrt (2 : R) * Exact.sqrt (2 : R) = 2 := sqrt_sq (2 : R) (le_of_lt two_pos)
  have hsq2_pos : (0 : R) < Exact.sqrt (2 : R) := lt_of_le_ne (sqrt_nonneg (2 : R)) fun e =>
    ne_of_lt two_pos (by rw [← hsq2, ← e]; ring)
  have hsq2_ne : Exact.sqrt (2 : R) ≠ 0 := ne_of_lt hsq2_pos
  have h1_lt_sq2 : (1 : R) < Exact.sqrt (2 : R) := lt_of_not_le _ _ fun hle => by
    have hle2 : Exact.sqrt (2 : R) * Exact.sqrt (2 : R) ≤ 1 := by
      have h1 : 0 ≤ (1 - Exact.sqrt (2 : R)) * (1 + Exact.sqrt (2 : R)) :=
        mul_nonneg _ _ (sub_nonneg hle) (add_nonneg zero_le_one (sqrt_nonneg _))
      exact le_by h1 (by ring)
    rw [hsq2] at hle2
    exact not_le_of_lt _ _ (lt_by one_pos (by ring) : (1 : R) < 2) hle2
  have hlow_ne : octaveLower centre ≠ 0 := by
    unfold octaveLower; rw [div_eq]; exact mul_ne (ne_of_lt hc) (ne_of_lt (inv_pos hsq2_pos))
  refine ⟨?_, ?_, ?_, ?_⟩
  · unfold octaveUpper octaveLower
    exact (div_of hsq2_ne (by rw [mul_assoc, hsq2]; ring)).symm
  · unfold octaveLower
    have hpos : 0 < centre * (Exact.sqrt (2 : R) - 1) * inv (Exact.sqrt (2 : R)) :=
      mul_pos (mul_pos hc (sub_pos h1_lt_sq2)) (inv_pos hsq2_pos)
    exact lt_by hpos (by
      rw [div_eq, show centre - centre * inv (Exact.sqrt (2 : R)) =
          centre * (Exact.sqrt (2 : R) * inv (Exact.sqrt (2 : R))) - centre * inv (Exact.sqrt (2 : R)) by
        rw [mul_inv _ hsq2_ne, mul_one]]; ring)
  · unfold octaveUpper
    exact lt_by (mul_pos hc (sub_pos h1_lt_sq2)) (by ring)
  · unfold octaveUpper octaveLower
    exact div_of hlow_ne (by
      rw [div_eq, show (2 : R) * (centre * inv (Exact.sqrt (2 : R))) =
          centre * ((Exact.sqrt (2 : R) * Exact.sqrt (2 : R)) * inv (Exact.sqrt (2 : R))) by rw [hsq2]; ring,
        show Exact.sqrt (2 : R) * Exact.sqrt (2 : R) * inv (Exact.sqrt (2 : R)) =
          Exact.sqrt (2 : R) * (Exact.sqrt (2 : R) * inv (Exact.sqrt (2 : R))) by ring, mul_inv _ hsq2_ne]; ring)

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-LOUDNESS]
    ITU-R BS.1770 and EBU Tech 3341: the absolute gate passes a block iff its loudness strictly exceeds `-70 LUFS`,
    and the relative gate passes a block iff its loudness strictly exceeds `meanLufs - 10 LU`. -/
theorem loudnessGatingRules (lufs meanLufs : R) :
    (lufs ≤ -70 → absGatePass lufs = 0) ∧
    (-70 < lufs → absGatePass lufs = 1) ∧
    absGatePass (-70 : R) = 0 ∧
    relGateThreshold meanLufs = meanLufs - 10 ∧
    relGateThreshold meanLufs < meanLufs ∧
    (lufs ≤ meanLufs - 10 → relGatePass lufs meanLufs = 0) ∧
    (meanLufs - 10 < lufs → relGatePass lufs meanLufs = 1) ∧
    relGatePass (meanLufs - 10) meanLufs = 0 := by
  have h10 : (0 : R) < 10 := by rw [show (10 : R) = 1 + 9 by ring]; exact add_pos one_pos (nat_nonneg 9)
  refine ⟨?_, ?_, ?_, rfl, ?_, ?_, ?_, ?_⟩
  · intro hle; unfold absGatePass; rw [if_neg (not_le_of_lt_symm hle)]
  · intro hgt; unfold absGatePass; rw [if_pos hgt]
  · unfold absGatePass; rw [if_neg (fun h => not_le_of_lt _ _ h (le_refl _))]
  · unfold relGateThreshold; exact lt_by h10 (by ring)
  · intro hle; unfold relGatePass relGateThreshold; rw [if_neg (not_le_of_lt_symm hle)]
  · intro hgt; unfold relGatePass relGateThreshold; rw [if_pos hgt]
  · unfold relGatePass relGateThreshold; rw [if_neg (fun h => not_le_of_lt _ _ h (le_refl _))]
where
  not_le_of_lt_symm {a b : R} (h : a ≤ b) : ¬ (a > b) := fun hgt => not_le_of_lt _ _ hgt h

/-- [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-MODULES-MIXANALYSIS]
    Mix-advice EQ corrections stay bounded within `[-6, 6] dB`, vanish when the band matches its target offset,
    recommend cuts for excess energy and boosts for deficient energy, and apply half-step `-0.5 * error` inside the
    clamped range. -/
theorem mixAdviceBoundedAndCorrective (actual refDb wantOffset : R) :
    -6 ≤ mixEqDelta actual refDb wantOffset ∧
    mixEqDelta actual refDb wantOffset ≤ 6 ∧
    mixEqDelta (refDb + wantOffset) refDb wantOffset = 0 ∧
    (refDb + wantOffset < actual → mixEqDelta actual refDb wantOffset < 0) ∧
    (actual < refDb + wantOffset → 0 < mixEqDelta actual refDb wantOffset) ∧
    mixEqDelta (refDb + wantOffset + 4) refDb wantOffset = -2 ∧
    mixEqDelta (refDb + wantOffset + 20) refDb wantOffset = -6 ∧
    mixEqDelta (refDb + wantOffset - 20) refDb wantOffset = 6 := by
  have h6 : (0 : R) < 6 := by rw [show (6 : R) = 1 + 5 by ring]; exact add_pos one_pos (nat_nonneg 5)
  have low : (-6 : R) < 0 := lt_by h6 (by ring)
  have span : (-6 : R) ≤ 6 := le_of_lt (lt_le low (le_of_lt h6))
  have within : ∀ r : R, -6 ≤ r → r ≤ 6 → min 6 (max (-6) r) = r := fun r a b => by rw [max_eq_r a, min_eq_r b]
  unfold mixEqDelta
  refine ⟨le_min_of span (le_max_l _ _), min_le_l _ _, ?_, fun over => ?_, fun below => ?_, ?_, ?_, ?_⟩
  · rw [show -0.5 * ((refDb + wantOffset - refDb) - wantOffset) = 0 by ring]; exact within 0 (le_of_lt low) (le_of_lt h6)
  · have cut : -0.5 * ((actual - refDb) - wantOffset) < 0 := lt_by (mul_pos half_pos (sub_pos over)) (by ring)
    refine le_lt (min_le_r _ _) (lt_of_not_le _ _ fun h => ?_)
    exact (le_total (-6) (-0.5 * ((actual - refDb) - wantOffset))).elim
      (fun k => not_le_of_lt _ _ cut (max_eq_r k ▸ h)) (fun k => not_le_of_lt _ _ low (max_eq_l k ▸ h))
  · have lift : 0 < -0.5 * ((actual - refDb) - wantOffset) := lt_by (mul_pos half_pos (sub_pos below)) (by ring)
    refine lt_of_not_le _ _ fun h => ?_
    have more := lt_le lift (le_max_r (-6) _)
    exact (le_total 6 (max (-6) (-0.5 * ((actual - refDb) - wantOffset)))).elim
      (fun k => not_le_of_lt _ _ h6 (min_eq_l k ▸ h)) (fun k => not_le_of_lt _ _ more (min_eq_r k ▸ h))
  · rw [show -0.5 * ((refDb + wantOffset + 4 - refDb) - wantOffset) = -2 by ring]
    exact within _ (le_by (show (0 : R) ≤ 4 from nat_nonneg 4) (by ring)) (le_by (show (0 : R) ≤ 8 from nat_nonneg 8) (by ring))
  · rw [show -0.5 * ((refDb + wantOffset + 20 - refDb) - wantOffset) = -10 by ring, max_eq_l (le_by (show (0 : R) ≤ 4 from nat_nonneg 4) (by ring)), min_eq_r span]
  · rw [show -0.5 * ((refDb + wantOffset - 20 - refDb) - wantOffset) = 10 by ring, max_eq_r (le_by (show (0 : R) ≤ 16 from nat_nonneg 16) (by ring)),
      min_eq_l (le_by (show (0 : R) ≤ 4 from nat_nonneg 4) (by ring))]

end Exact.synth.SpectralExact
