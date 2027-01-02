import Order
import Formula_engine_math
/- Exact-arithmetic theorems for src/synth/src/engine_math.lean.
   Sources:
   - NIST DLMF §4.19, eq. (4.19.2) (degree-10 Maclaurin cosine polynomial & x^12 / 12! Lagrange remainder bound).
   - Puckette, Theory and Technique of Electronic Music (periodic phase ramp & wavetable lookup).
   - Smith, PASP, Digital Waveguide Bowed-String (neck + bridge delay split).
   - RIFF/WAVE specification (8-bit offset-binary PCM normalization). -/
open Field Exact Elementary
namespace Exact.synth.EngineMath
variable {R : Type} [Elementary R]

private theorem pos_of_sq_add {a : R} (b : R) (ha : 0 < a) : 0 < a + b * b :=
  add_pos ha (square_nonneg b)

private theorem ten_pos : (0 : R) < 10 := by
  rw [show (10 : R) = 1 + 3 * 3 by ring]; exact pos_of_sq_add 3 one_pos

private theorem fac12_pos : (0 : R) < 479001600 := by
  have p6 : (0 : R) < 6 := by rw [show (6 : R) = 2 + 2 * 2 by ring]; exact pos_of_sq_add 2 two_pos
  have p12 : (0 : R) < 12 := by rw [show (12 : R) = 2 * 6 by ring]; exact mul_pos two_pos p6
  have p11 : (0 : R) < 11 := by rw [show (11 : R) = 2 + 3 * 3 by ring]; exact pos_of_sq_add 3 two_pos
  have p132 : (0 : R) < 132 := by rw [show (132 : R) = 12 * 11 by ring]; exact mul_pos p12 p11
  have p90 : (0 : R) < 90 := by rw [show (90 : R) = 9 + 9 * 9 by ring]; exact pos_of_sq_add 9 (by
    rw [show (9 : R) = 1 + 2 * 2 + 2 * 2 by ring]; exact pos_of_sq_add 2 (pos_of_sq_add 2 one_pos))
  have p56 : (0 : R) < 56 := by rw [show (56 : R) = 7 + 7 * 7 by ring]; exact pos_of_sq_add 7 (by
    rw [show (7 : R) = 3 + 2 * 2 by ring]; exact pos_of_sq_add 2 three_pos)
  have p30 : (0 : R) < 30 := by rw [show (30 : R) = 5 + 5 * 5 by ring]; exact pos_of_sq_add 5 (by
    rw [show (5 : R) = 1 + 2 * 2 by ring]; exact pos_of_sq_add 2 one_pos)
  have p24 : (0 : R) < 24 := by rw [show (24 : R) = 2 * 12 by ring]; exact mul_pos two_pos p12
  have p720 : (0 : R) < 720 := by rw [show (720 : R) = 24 * 30 by ring]; exact mul_pos p24 p30
  have p40320 : (0 : R) < 40320 := by rw [show (40320 : R) = 720 * 56 by ring]; exact mul_pos p720 p56
  have p3628800 : (0 : R) < 3628800 := by rw [show (3628800 : R) = 40320 * 90 by ring]; exact mul_pos p40320 p90
  rw [show (479001600 : R) = 3628800 * 132 by ring]; exact mul_pos p3628800 p132

private theorem fac10_ne : (3628800 : R) ≠ 0 := by
  have h : (0 : R) < 3628800 := by
    have p132 : (0 : R) < 132 := by
      rw [show (132 : R) = 11 + 11 * 11 by ring]
      exact pos_of_sq_add 11 (by rw [show (11 : R) = 2 + 3 * 3 by ring]; exact pos_of_sq_add 3 two_pos)
    have h1 := fac12_pos (R := R)
    rw [show (479001600 : R) = 3628800 * 132 by ring] at h1
    have h2 : 0 < (3628800 : R) * 132 * inv 132 := mul_pos h1 (inv_pos p132)
    rw [mul_assoc, mul_inv _ (ne_of_lt p132), mul_one] at h2; exact h2
  exact ne_of_lt h

private theorem fac8_ne : (40320 : R) ≠ 0 := fun e => fac10_ne (R := R) (by
  rw [show (3628800 : R) = 40320 * 90 by ring, e]; ring)

private theorem fac6_ne : (720 : R) ≠ 0 := fun e => fac8_ne (R := R) (by
  rw [show (40320 : R) = 720 * 56 by ring, e]; ring)

private theorem fac4_ne : (24 : R) ≠ 0 := fun e => fac6_ne (R := R) (by
  rw [show (720 : R) = 24 * 30 by ring, e]; ring)

private theorem sq_mono {a b : R} (ha : 0 ≤ a) (hab : a ≤ b) : a * a ≤ b * b :=
  le_by (mul_nonneg _ _ (sub_nonneg hab) (add_nonneg ha (le_trans _ _ _ ha hab))) (by ring)

private theorem rate48k_pos : (0 : R) < 48000 := by
  have p100 : (0 : R) < 100 := by rw [show (100 : R) = 10 * 10 by ring]; exact mul_pos ten_pos ten_pos
  have p120 : (0 : R) < 120 := by rw [show (120 : R) = 100 + 4 * 4 + 2 * 2 by ring]; exact pos_of_sq_add 2 (pos_of_sq_add 4 p100)
  rw [show (48000 : R) = 4 * 120 * 100 by ring]; exact mul_pos (mul_pos four_pos p120) p100

private theorem byte128_pos : (0 : R) < 128 := by
  have p8 : (0 : R) < 8 := by rw [show (8 : R) = 2 * 4 by ring]; exact mul_pos two_pos four_pos
  rw [show (128 : R) = 8 * 8 * 2 by ring]; exact mul_pos (mul_pos p8 p8) two_pos

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-GPULAUNCH]
    NIST DLMF §4.19, eq. (4.19.2): `cosPoly10` is even, equals `1` at `0`, hits the exact Maclaurin rational values at
    `1` and `2`, and its Lagrange remainder bound `cosPoly10TailBound x = x^12 / 12!` is non-negative and at most
    `5e-7` (`< 6e-7`) for every angle `|x| ≤ 1.5708` covering the full first quadrant `[0, pi/2]`. -/
theorem cosPoly10EvenAndRemainderUnder6e7 (x : R) (lo : -1.5708 ≤ x) (hi : x ≤ 1.5708) :
    cosPoly10 (-x) = cosPoly10 x ∧
    cosPoly10 (0 : R) = 1 ∧
    cosPoly10 (1 : R) = 1960649 / 3628800 ∧
    cosPoly10 (2 : R) = -5899 / 14175 ∧
    0 ≤ cosPoly10TailBound x ∧
    cosPoly10TailBound (0 : R) = 0 ∧
    cosPoly10TailBound (2 : R) * 479001600 = 4096 ∧
    cosPoly10TailBound x ≤ 0.0000005 := by
  have h10ne := fac10_ne (R := R)
  have h8ne := fac8_ne (R := R)
  have h6ne := fac6_ne (R := R)
  have h4ne := fac4_ne (R := R)
  have h12pos := fac12_pos (R := R)
  have h12ne := ne_of_lt h12pos
  have x2_le : x * x ≤ 2.47 := by
    have s1 : x * x ≤ 1.5708 * 1.5708 :=
      le_by (mul_nonneg _ _ (sub_nonneg lo) (sub_nonneg hi)) (by ring)
    have d1 : (0 : R) ≤ 0.00258736 := sci_nonneg 258736 8
    have s2 : (1.5708 : R) * 1.5708 ≤ 2.47 := le_by d1 (by ring)
    exact le_trans _ _ _ s1 s2
  have x4_le : (x * x) * (x * x) ≤ 6.11 := by
    have s1 := sq_mono (square_nonneg x) x2_le
    have d2 : (0 : R) ≤ 0.0091 := sci_nonneg 91 4
    have s2 : (2.47 : R) * 2.47 ≤ 6.11 := le_by d2 (by ring)
    exact le_trans _ _ _ s1 s2
  have x6_le : ((x * x) * (x * x)) * (x * x) ≤ 15.1 := by
    have p611 : (0 : R) ≤ 6.11 := sci_nonneg 611 2
    have s1 : ((x * x) * (x * x)) * (x * x) ≤ 6.11 * 2.47 :=
      le_by (add_nonneg (mul_nonneg _ _ (sub_nonneg x4_le) (square_nonneg x))
        (mul_nonneg _ _ p611 (sub_nonneg x2_le))) (by ring)
    have d3 : (0 : R) ≤ 0.0083 := sci_nonneg 83 4
    have s2 : (6.11 : R) * 2.47 ≤ 15.1 := le_by d3 (by ring)
    exact le_trans _ _ _ s1 s2
  have x6_nn : 0 ≤ ((x * x) * (x * x)) * (x * x) :=
    mul_nonneg _ _ (square_nonneg (x * x)) (square_nonneg x)
  have x12_le : (((x * x) * (x * x)) * (x * x)) * (((x * x) * (x * x)) * (x * x)) ≤ 479001600 * 0.0000005 := by
    have s1 := sq_mono x6_nn x6_le
    have d4 : (0 : R) ≤ 11.4908 := sci_nonneg 114908 4
    have s2 : (15.1 : R) * 15.1 ≤ 479001600 * 0.0000005 := le_by d4 (by ring)
    exact le_trans _ _ _ s1 s2
  have h1 : cosPoly10 (1 : R) = 1960649 / 3628800 := by
    have h1mul : cosPoly10 (1 : R) * 3628800 = 1960649 := by
      unfold cosPoly10; dsimp only
      rw [div_eq, div_eq, div_eq, div_eq]
      have e1 : (1 + (1 : R) * 1 * (-0.5 + 1 * 1 * (1 * inv 24 + 1 * 1 * (-1 * inv 720 + 1 * 1 * (1 * inv 40320 - 1 * 1 * (1 * inv 3628800)))))) * 3628800 =
          1814400 + 151200 * (24 * inv 24) - 5040 * (720 * inv 720) + 90 * (40320 * inv 40320) - (3628800 * inv 3628800) := by ring
      rw [e1, mul_inv _ h4ne, mul_inv _ h6ne, mul_inv _ h8ne, mul_inv _ h10ne]; ring
    exact (div_of h10ne h1mul).symm
  have h2 : cosPoly10 (2 : R) = -5899 / 14175 := by
    have h14175 : (14175 : R) ≠ 0 := fun e => h10ne (by rw [show (3628800 : R) = 256 * 14175 by ring, e]; ring)
    have h256 : (256 : R) ≠ 0 := fun e => h10ne (by rw [show (3628800 : R) = 256 * 14175 by ring, e]; ring)
    have scaled : (cosPoly10 (2 : R) * 14175) * 256 = (-5899 : R) * 256 := by
      unfold cosPoly10; dsimp only
      rw [div_eq, div_eq, div_eq, div_eq]
      have e2 : (1 + (2 : R) * 2 * (-0.5 + 2 * 2 * (1 * inv 24 + 2 * 2 * (-1 * inv 720 + 2 * 2 * (1 * inv 40320 - 2 * 2 * (1 * inv 3628800)))))) * 14175 * 256 =
          (-3628800 + 2419200 * (24 * inv 24) - 322560 * (720 * inv 720) + 23040 * (40320 * inv 40320) - 1024 * (3628800 * inv 3628800)) := by ring
      rw [e2, mul_inv _ h4ne, mul_inv _ h6ne, mul_inv _ h8ne, mul_inv _ h10ne]; ring
    have cancel := congrArg (· * inv (256 : R)) scaled
    dsimp only at cancel
    rw [mul_assoc, mul_inv _ h256, mul_one, mul_assoc, mul_inv _ h256, mul_one] at cancel
    exact (div_of h14175 cancel).symm
  refine ⟨by unfold cosPoly10; dsimp only; ring, by unfold cosPoly10; dsimp only; ring, h1, h2, ?_, ?_, ?_, ?_⟩
  · unfold cosPoly10TailBound; dsimp only; rw [div_eq]; exact mul_nonneg _ _ (square_nonneg _) (inv_nonneg h12pos)
  · unfold cosPoly10TailBound; dsimp only; rw [div_eq]; ring
  · unfold cosPoly10TailBound; dsimp only; rw [div_mul h12ne]; ring
  · unfold cosPoly10TailBound; dsimp only
    have diff := mul_nonneg _ _ (sub_nonneg x12_le) (inv_nonneg h12pos)
    exact le_by diff (by
      rw [div_eq, show (0.0000005 : R) - ((x * x) * (x * x) * (x * x)) * ((x * x) * (x * x) * (x * x)) * inv 479001600 =
        (479001600 * inv 479001600) * 0.0000005 - ((x * x) * (x * x) * (x * x)) * ((x * x) * (x * x) * (x * x)) * inv 479001600 by
          rw [mul_inv _ h12ne, one_mul]]; ring)

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-BLOCKRENDERER] [SYNTH-MODULES-BLOCKKERNELS]
    Puckette (Periodic Signals): the closed-form phase ramp matches step-by-step accumulation at frame 0 and on every
    step `n -> n + 1`, and is invariant under arbitrary block splits `a + b`. -/
theorem closedFormPhaseMatchesStepByStep (anchor a b step : R) :
    rampPhase anchor 0 step = anchor ∧
    rampPhase anchor (a + 1) step = rampPhase anchor a step + step ∧
    rampPhase (rampPhase anchor a step) b step = rampPhase anchor (a + b) step := by
  unfold rampPhase; exact ⟨by ring, by ring, by ring⟩

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-BLOCKINSTRUMENTKERNELS]
    Smith (PASP, Bowed-String): fractional delay tap positions stay inside `[0, len - 1]` for every `delay` in
    `[1, len]`, neck + bridge bow-section delays sum identically to `loopD`, and waveguide pickup delay stays in
    `[0.5 * tuning, tuning]` for every `pickup` in `[0, 0.5]`. -/
theorem instrumentKernelParity (len delay pos loopD tuning pickup : R)
    (hd1 : 1 ≤ delay) (hd2 : delay ≤ len) (ht : 0 ≤ tuning) (hp0 : 0 ≤ pickup) (hp1 : pickup ≤ 0.5) :
    0 ≤ tapPosition len delay ∧ tapPosition len delay ≤ len - 1 ∧
    tapPosition len 1 = len - 1 ∧ tapPosition len len = 0 ∧
    bowSectionDelay (1 - pos) loopD + bowSectionDelay pos loopD = loopD ∧
    bowSectionDelay 0.5 loopD * 2 = loopD ∧
    0.5 * tuning ≤ pickDelay tuning pickup ∧ pickDelay tuning pickup ≤ tuning ∧
    pickDelay tuning 0 = tuning ∧ pickDelay tuning 0.5 = 0.5 * tuning := by
  unfold tapPosition bowSectionDelay pickDelay
  refine ⟨sub_nonneg hd2, le_by (sub_nonneg hd1) (by ring), by ring, by ring, by ring, by ring, ?_, ?_, by ring, by ring⟩
  · exact le_by (mul_nonneg _ _ ht (sub_nonneg hp1)) (by ring)
  · exact le_by (mul_nonneg _ _ ht hp0) (by ring)

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-BLOCKTABLEKERNELS]
    Puckette (The Wavetable Oscillator): wavetable read coordinates stay strictly inside `[0, size)` for every phase
    in `[0, 1)`, and amplitude-scaled frame morphing hits both endpoints, vanishes at zero amplitude, and stays
    bounded between `amp * a` and `amp * b`. -/
theorem wavetableReadParity (phase size amp a b frac : R)
    (hp0 : 0 ≤ phase) (hp1 : phase < 1) (hs : 0 < size) (hamp : 0 ≤ amp) (hab : a ≤ b)
    (hf0 : 0 ≤ frac) (hf1 : frac ≤ 1) :
    0 ≤ tableReadPos phase size ∧ tableReadPos phase size < size ∧
    tableReadPos 0.5 size * 2 = size ∧
    tableLerpScaled 0 a b frac = 0 ∧
    tableLerpScaled amp a b 0 = amp * a ∧
    tableLerpScaled amp a b 1 = amp * b ∧
    amp * a ≤ tableLerpScaled amp a b frac ∧ tableLerpScaled amp a b frac ≤ amp * b := by
  unfold tableReadPos tableLerpScaled
  refine ⟨mul_nonneg _ _ hp0 (le_of_lt hs), lt_by (mul_pos (sub_pos hp1) hs) (by ring), by ring,
    by ring, by ring, by ring, ?_, ?_⟩
  · exact le_by (mul_nonneg _ _ hamp (mul_nonneg _ _ hf0 (sub_nonneg hab))) (by ring)
  · exact le_by (mul_nonneg _ _ hamp (mul_nonneg _ _ (sub_nonneg hf1) (sub_nonneg hab))) (by ring)

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-RENDERER]
    Splitting meter energy and peak across arbitrary block cuts is associative, commutative and non-negative, and yields
    the exact squared RMS `rms^2 * count = energy`. -/
theorem metersIgnoreBlockCuts (e1 e2 e3 p1 p2 p3 count : R) (he1 : 0 ≤ e1) (he2 : 0 ≤ e2) (hc : 0 < count) :
    mergedEnergy (mergedEnergy e1 e2) e3 = mergedEnergy e1 (mergedEnergy e2 e3) ∧
    mergedEnergy e1 e2 = mergedEnergy e2 e1 ∧
    mergedEnergy e1 0 = e1 ∧
    mergedPeak (mergedPeak p1 p2) p3 = mergedPeak p1 (mergedPeak p2 p3) ∧
    p1 ≤ mergedPeak p1 p2 ∧ p2 ≤ mergedPeak p1 p2 ∧
    0 ≤ rmsFromEnergy (mergedEnergy e1 e2) count ∧
    rmsFromEnergy (mergedEnergy e1 e2) count * rmsFromEnergy (mergedEnergy e1 e2) count * count = e1 + e2 := by
  have he_nn : 0 ≤ (e1 + e2) / count := by
    rw [div_eq]; exact mul_nonneg _ _ (add_nonneg he1 he2) (inv_nonneg hc)
  refine ⟨?_, ?_, ?_, ?_, le_max_l _ _, le_max_r _ _, ?_, ?_⟩
  · unfold mergedEnergy; ring
  · unfold mergedEnergy; ring
  · unfold mergedEnergy; ring
  · unfold mergedPeak
    exact le_antisymm _ _
      (max_le_of (max_le_of (le_max_l _ _) (le_trans _ _ _ (le_max_l _ _) (le_max_r _ _)))
        (le_trans _ _ _ (le_max_r _ _) (le_max_r _ _)))
      (max_le_of (le_trans _ _ _ (le_max_l _ _) (le_max_l _ _))
        (max_le_of (le_trans _ _ _ (le_max_r _ _) (le_max_l _ _)) (le_max_r _ _)))
  · unfold rmsFromEnergy mergedEnergy; exact sqrt_nonneg _
  · unfold rmsFromEnergy mergedEnergy; rw [sqrt_sq _ he_nn, div_mul (ne_of_lt hc)]

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-ACTIVITIES]
    Sample and complex-mode energies are non-negative, symmetric in sign/axes, vanish at silence, and strictly
    positive for non-zero amplitudes. -/
theorem activityEnergyNonNegative (x re im : R) :
    0 ≤ sampleEnergy x ∧ sampleEnergy (0 : R) = 0 ∧ sampleEnergy (-x) = sampleEnergy x ∧ sampleEnergy (2 : R) = 4 ∧
    0 ≤ modeEnergy re im ∧ modeEnergy (0 : R) 0 = 0 ∧ modeEnergy re im = modeEnergy im re ∧
    modeEnergy (3 : R) 4 = 25 ∧ sampleEnergy re ≤ modeEnergy re im := by
  unfold sampleEnergy modeEnergy
  exact ⟨square_nonneg x, by ring, by ring, by ring,
    add_nonneg (square_nonneg re) (square_nonneg im), by ring, by ring, by ring,
    le_by (square_nonneg im) (by ring)⟩

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-TIMINGS] [SYNTH-MODULES-LIFECYCLES]
    Shaper latency sums oversampling FIR delay and ADAA delay independently (so 2x oversampling without ADAA still
    reports its full FIR delay `overDelay`), and decay tails scale linearly with duration. -/
theorem timingsLatencyAndTailExact (overDelay adaaDelay duration factor : R)
    (ho : 0 ≤ overDelay) (ha : 0 ≤ adaaDelay) (hd : 0 ≤ duration) (hf : 0 ≤ factor) :
    shaperLatency 0 0 overDelay adaaDelay = 0 ∧
    shaperLatency 0 0.5 overDelay adaaDelay = adaaDelay ∧
    shaperLatency 0.5 0 overDelay adaaDelay = overDelay ∧
    shaperLatency 1 1 overDelay adaaDelay = overDelay + adaaDelay ∧
    0 ≤ shaperLatency 1 1 overDelay adaaDelay ∧
    0 ≤ scaledTail duration factor ∧ scaledTail 0 factor = 0 ∧ scaledTail 1 factor = factor := by
  have n0 : ¬ (0.5 : R) ≤ 0 := fun k => not_le_of_lt _ _ half_pos k
  have h1 : (0.5 : R) ≤ 1 := le_by half_nonneg (by ring)
  unfold shaperLatency scaledTail; dsimp only
  refine ⟨by rw [if_neg n0, if_neg n0]; ring,
    by rw [if_neg n0, if_pos (le_refl (0.5 : R))]; ring,
    by rw [if_pos (le_refl (0.5 : R)), if_neg n0]; ring,
    by rw [if_pos h1, if_pos h1],
    by rw [if_pos h1, if_pos h1]; exact add_nonneg ho ha,
    mul_nonneg _ _ hd hf, by ring, by ring⟩

/-- [SYNTH-MODULES-ENGINEMATH] [SYNTH-MODULES-WAVEMATH] [SYNTH-MODULES-SAMPLERESOURCES] [SYNTH-MODULES-CLIPKERNELS]
    RIFF/WAVE & RP-036: stereo-to-mono downmix preserves headroom in `[-1, 1]` and equal channels,
    playback rate is `1` at matched rate and pitch, 48 kHz tail rescaling is exact at 48 kHz, and 8-bit
    offset-binary PCM words `[0, 255]` read as `[-1, 1]`, silence `128` as `0`. -/
theorem waveMathExact (left right rate freq samples word : R)
    (hl1 : -1 ≤ left) (hl2 : left ≤ 1) (hr1 : -1 ≤ right) (hr2 : right ≤ 1)
    (hrate : 0 < rate) (hfreq : 0 < freq) (hw0 : 0 ≤ word) (hw255 : word ≤ 255) :
    -1 ≤ monoDownmix left right ∧ monoDownmix left right ≤ 1 ∧
    monoDownmix left left = left ∧ monoDownmix left (-left) = 0 ∧
    playbackStep rate rate freq freq = 1 ∧
    playbackStep (2 * rate) rate freq freq = 2 ∧
    playbackStep rate rate (2 * freq) freq = 2 ∧
    tailAtRate samples 48000 = samples ∧
    tailAtRate 48000 rate = rate ∧
    pcmNorm8 (128 : R) = 0 ∧ pcmNorm8 (0 : R) = -1 ∧
    -1 ≤ pcmNorm8 word ∧ pcmNorm8 word ≤ 1 := by
  have rNe := ne_of_lt hrate
  have fNe := ne_of_lt hfreq
  have r48Ne := ne_of_lt (rate48k_pos (R := R))
  have b128Pos := byte128_pos (R := R)
  have b128Ne := ne_of_lt b128Pos
  have b128Inv := inv_nonneg b128Pos
  have w256 : word ≤ 256 := le_trans _ _ _ hw255 (le_by zero_le_one (by ring))
  unfold monoDownmix playbackStep tailAtRate pcmNorm8
  refine ⟨?_, ?_, by ring, by ring, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact le_by (mul_nonneg _ _ half_nonneg (add_nonneg (sub_nonneg hl1) (sub_nonneg hr1))) (by ring)
  · exact le_by (mul_nonneg _ _ half_nonneg (add_nonneg (sub_nonneg hl2) (sub_nonneg hr2))) (by ring)
  · rw [div_eq, div_eq, mul_inv _ rNe, mul_inv _ fNe]; ring
  · rw [div_eq, div_eq, show (2 * rate) * inv rate = 2 * (rate * inv rate) by ring, mul_inv _ rNe, mul_inv _ fNe]; ring
  · rw [div_eq, div_eq, mul_inv _ rNe, show (2 * freq) * inv freq = 2 * (freq * inv freq) by ring, mul_inv _ fNe]; ring
  · rw [div_eq, show samples * 48000 * inv 48000 = samples * (48000 * inv 48000) by ring, mul_inv _ r48Ne]; ring
  · rw [div_eq, show 48000 * rate * inv 48000 = rate * (48000 * inv 48000) by ring, mul_inv _ r48Ne]; ring
  · rw [div_eq]; ring
  · rw [div_eq, show ((0 : R) - 128) * inv 128 = -(128 * inv 128) by ring, mul_inv _ b128Ne]
  · rw [div_eq]
    exact le_by (mul_nonneg _ _ hw0 b128Inv) (by
      rw [show (word - 128) * inv 128 - -1 = (word - 128) * inv 128 + 128 * inv 128 by rw [mul_inv _ b128Ne]; ring]; ring)
  · rw [div_eq]
    exact le_by (mul_nonneg _ _ (sub_nonneg w256) b128Inv) (by
      rw [show (1 : R) - (word - 128) * inv 128 = 128 * inv 128 - (word - 128) * inv 128 by rw [mul_inv _ b128Ne]]; ring)

end Exact.synth.EngineMath
