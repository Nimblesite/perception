import Order
import Formula_physical_exact
/- Exact-arithmetic theorems for src/synth/src/physical_exact.lean.
   Sources:
   - Jot and Chaigne, Digital Delay Networks for Designing Artificial Reverberators, AES 90, paper 3030, 1991.
   - Jaffe and Smith, Extensions of the Karplus-Strong Plucked-String Algorithm, CMJ 7(2), 1983.
   - McIntyre, Schumacher and Woodhouse, On the Oscillations of Musical Instruments, JASA 74(5), 1983.
   - Smith, Physical Audio Signal Processing: Pick-Position Comb Filter; Digital Waveguide Bowed-String.
   - Courant, Friedrichs and Lewy, Math. Annalen 100, 1928, and Bilbao, Numerical Sound Synthesis. -/
open Field Exact Elementary
namespace Exact.synth.PhysicalExact
variable {R : Type} [Elementary R]

private theorem one_lt_ten : (1 : R) < 10 :=
  lt_by (lt_le one_pos (le_by (nat_nonneg 8) (show (9 : R) - 1 = 8 by ring))) (by ring)

private theorem ten_pos : (0 : R) < 10 := lt_le one_pos (le_of_lt one_lt_ten)

private theorem log_ten_pos : (0 : R) < Exact.log (10 : R) := lt_of_not_le _ _ fun h => not_le_of_lt _ _ one_lt_ten (by
  have e := exp_mono _ _ h
  rw [exp_log (10 : R) ten_pos, exp_zero] at e; exact e)

private theorem below_one {x : R} (h : 0 < x) : Exact.exp (-x) < 1 := by
  have down : -x ≤ 0 := le_by (le_of_lt h) (by ring)
  refine lt_of_le_ne (exp_zero (R := R) ▸ exp_mono _ _ down) fun e => ne_of_lt h ?_
  have l : Exact.log (Exact.exp (-x)) = Exact.log (Exact.exp 0) := by rw [e, exp_zero]
  rw [log_exp, log_exp] at l
  calc x = -(-x) := by ring
    _ = 0 := by rw [l]; ring

private theorem written (decay step rate : R) :
    decayGain decay step rate = Exact.exp (-(step * (3 * Exact.log 10 * inv (decay * rate)))) := by
  unfold decayGain; rw [pow_eq _ _ ten_pos, div_eq]; congr 1; ring

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-PHYSICALMATH] [SYNTH-MODULES-RESONATORS] [SYNTH-MODULES-MODALBANKS]
    [SYNTH-MODULES-WAVEGUIDES] [SYNTH-MODULES-REVERBS] [SYNTH-MODULES-SHIMMERREVERBS] [SYNTH-MODULES-SPRINGREVERBS]
    [SYNTH-MODULES-CONVOLVERS] Jot and Chaigne (1991). Gains over steps that follow one another multiply to the gain over
    their sum, so however a loop is split into lines, or a decay into samples, it falls 60 dB, to a thousandth, in
    exactly `decay` seconds. No step is no change, and every longer one is a gain below 1 and never negative, so a loop
    dies away. In floating point a gain too small to hold is 0. -/
theorem sixtyDecibels (decay rate one other : R) (d : 0 < decay) (r : 0 < rate) :
    decayGain decay (one + other) rate = decayGain decay one rate * decayGain decay other rate ∧
    decayGain decay (decay * rate) rate * 1000 = 1 ∧
    decayGain decay 0 rate = 1 ∧
    0 ≤ decayGain decay one rate ∧
    (0 < one → decayGain decay one rate < 1) := by
  have span : 0 < decay * rate := mul_pos d r
  refine ⟨?_, ?_, ?_, ?_, fun h => ?_⟩
  · rw [written, written, written, ← exp_add]; congr 1; ring
  · rw [written, show decay * rate * (3 * Exact.log (10 : R) * inv (decay * rate)) =
      3 * Exact.log (10 : R) * (decay * rate * inv (decay * rate)) by ring, mul_inv _ (ne_of_lt span)]
    have ten : Exact.exp (Exact.log (10 : R)) = 10 := exp_log _ ten_pos
    calc Exact.exp (-(3 * Exact.log (10 : R) * 1)) * 1000
        = Exact.exp (-(3 * Exact.log (10 : R) * 1)) * (10 * (10 * 10)) := by ring
      _ = Exact.exp (-(3 * Exact.log (10 : R) * 1) + (Exact.log 10 + (Exact.log 10 + Exact.log 10))) := by
          rw [exp_add, exp_add, exp_add, ten]
      _ = Exact.exp 0 := by congr 1; ring
      _ = 1 := exp_zero
  · rw [written, show -(0 * (3 * Exact.log (10 : R) * inv (decay * rate))) = 0 by ring, exp_zero]
  · rw [written]; exact le_of_lt (exp_pos _)
  · rw [written]; exact below_one (mul_pos h (mul_pos (mul_pos three_pos log_ten_pos) (inv_pos span)))

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-WAVEGUIDES] Jaffe and Smith (1983): the
    delays round the loop, that is the line, the loss filter and the dispersion all-pass at low frequencies, add up to
    exactly one period, so `frequency` of them fill a second. A note an octave up loses half a period of line. -/
theorem loopIsOnePeriod (frequency rate loss a : R) (f : 0 < frequency) :
    (loopDelay frequency rate loss a + loss + (1 - a) / (1 + a)) * frequency = rate ∧
    (loopDelay frequency rate loss a - loopDelay (2 * frequency) rate loss a) * (2 * frequency) = rate := by
  have n := ne_of_lt f
  have two : (2 : R) * frequency ≠ 0 := ne_of_lt (mul_pos two_pos f)
  unfold loopDelay
  constructor
  · rw [show rate / frequency - loss - (1 - a) / (1 + a) + loss + (1 - a) / (1 + a) = rate / frequency by ring]
    exact div_mul n
  · rw [show (rate / frequency - loss - (1 - a) / (1 + a) - (rate / (2 * frequency) - loss - (1 - a) / (1 + a))) *
      (2 * frequency) = 2 * (rate / frequency * frequency) - rate / (2 * frequency) * (2 * frequency) by ring,
      div_mul n, div_mul two]; ring

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-BOWEDSTRINGS] McIntyre, Schumacher and Woodhouse (1983). The waves that
    leave the bow carry away what came in plus the bow's work, twice its push on the string times the speed the string
    then has under it. Friction takes away exactly its share of the slip, so full friction makes the string stick to the
    bow, and it never pushes the string past the bow: it always acts against the slip. So a bow that stands still can
    only take energy out. -/
theorem bowDoesWorkOnlyByMoving (v b n f : R) (f0 : 0 ≤ f) (f1 : f ≤ 1) :
    let slip := bowDelta v b n
    let toNeck := bowInject b slip f
    let toBridge := bowInject n slip f
    let push := toNeck - b
    let speed := b + toBridge
    toNeck * toNeck + toBridge * toBridge - (b * b + n * n) = 2 * (push * speed) ∧
    speed = n + toNeck ∧
    v - speed = (1 - f) * (v - (b + n)) ∧
    0 ≤ push * (v - speed) ∧
    toNeck * toNeck + toBridge * toBridge ≤ b * b + n * n + 2 * (push * v) := by
  dsimp only
  have against : 0 ≤ (bowInject b (bowDelta v b n) f - b) * (v - (b + bowInject n (bowDelta v b n) f)) := by
    unfold bowInject bowDelta
    exact le_by (mul_nonneg _ _ (mul_nonneg _ _ f0 (sub_nonneg f1)) (square_nonneg (v - (b + n)))) (by ring)
  refine ⟨by unfold bowInject bowDelta; ring, by unfold bowInject bowDelta; ring, by unfold bowInject bowDelta; ring, against, ?_⟩
  exact le_by (mul_nonneg _ _ (le_of_lt two_pos) against) (by unfold bowInject bowDelta; ring)

/-- Turning by whole turns changes nothing. -/
private theorem wholeTurns (turn x : R) (s : Exact.sin turn = 0) (c : Exact.cos turn = 1) :
    ∀ k : Nat, Exact.sin (x - Ops.nat k * turn) = Exact.sin x
  | 0 => by show Exact.sin (x - (0 : R) * turn) = _; rw [show x - (0 : R) * turn = x by ring]
  | k + 1 => by
    have back := wholeTurns turn x s c k
    have e : x - Ops.nat k * turn = (x - Ops.nat (k + 1) * turn) + turn := by
      rw [nat_add]; show _ = x - (Ops.nat k + 1) * turn + turn; ring
    rw [e, sin_add, s, c] at back
    rw [← back]; ring

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-STRIKECOMBS] Smith, Pick-Position Comb Filter. The comb's delay is the
    strike position's share of one period. So a string struck at `position` of its length cannot sound a harmonic that
    has a node there: where `harmonic · position` is a whole number `k`, the delay holds exactly `k` cycles of that
    harmonic, what it takes away is the wave itself and nothing is left, at every time `t`. `turn` is a whole turn, `2π`. -/
theorem nodesStaySilent (position rate frequency harmonic turn t : R) (k : Nat) (f : 0 < frequency) (r : 0 < rate) :
    let phase := fun at' : R => turn * (harmonic * frequency * inv rate) * at'
    strikeDelay position rate frequency * frequency = position * rate ∧
    (harmonic * position = Ops.nat k → Exact.sin turn = 0 → Exact.cos turn = 1 →
      Exact.sin (phase t) - Exact.sin (phase (t - strikeDelay position rate frequency)) = 0) := by
  have share : strikeDelay position rate frequency * frequency = position * rate := by
    unfold strikeDelay; exact div_mul (ne_of_lt f)
  refine ⟨share, fun node s c => ?_⟩
  have e : turn * (harmonic * frequency * inv rate) * (t - strikeDelay position rate frequency) =
      turn * (harmonic * frequency * inv rate) * t - Ops.nat k * turn := by
    rw [show turn * (harmonic * frequency * inv rate) * (t - strikeDelay position rate frequency) =
      turn * (harmonic * frequency * inv rate) * t -
        turn * harmonic * (strikeDelay position rate frequency * frequency) * inv rate by ring, share,
      show turn * harmonic * (position * rate) * inv rate = harmonic * position * turn * (rate * inv rate) by ring,
      node, mul_inv _ (ne_of_lt r)]
    ring
  dsimp only
  rw [e, wholeTurns turn _ s c]; ring

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-EXCITERS]
    A repeating exciter's sample age stays strictly inside `[0, interval)`, increments by `1` between triggers, and
    wraps back to `0` at exact period `interval`. -/
theorem exciterRepeatInterval (age interval : R) (ha : 0 ≤ age) (hi : 1 ≤ interval) :
    0 ≤ repeatAge age interval ∧
    repeatAge age interval < interval ∧
    (age + 1 < interval → repeatAge age interval = age + 1) ∧
    (interval ≤ age + 1 → repeatAge age interval = 0) ∧
    repeatAge (interval - 1) interval = 0 := by
  have hi_pos : 0 < interval := lt_le one_pos hi
  unfold repeatAge
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · by_cases hge : age + 1 >= interval
    · rw [if_pos hge]; exact le_refl 0
    · rw [if_neg hge]; exact add_nonneg ha zero_le_one
  · by_cases hge : age + 1 >= interval
    · rw [if_pos hge]; exact hi_pos
    · rw [if_neg hge]; exact lt_of_not_le _ _ hge
  · intro hlt; rw [if_neg (not_le_of_lt _ _ hlt)]
  · intro hge; rw [if_pos hge]
  · rw [show interval - 1 + 1 = interval by ring, if_pos (le_refl _)]

/-- [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-MODULES-MESHES]
    Courant, Friedrichs and Lewy (1928) and Bilbao: a mode of the membrane is a shape whose Laplacian is `-mu` times
    itself, with `mu` from 0 to 8. While `courant² ≤ 1/2`, its energy `(u - uPrev)² + courant² mu u uPrev` is never
    negative and falls by exactly `damping (uNext - uPrev)²` at every step, so no mode can grow. A point at rest starts
    to move by `courant²` times the pull of its neighbours, slowed by the damping, so a flat membrane at rest stays so. -/
theorem meshEnergyNeverGrows (u uPrev pull courant damping mu : R)
    (hd : 0 ≤ damping) (hcfl : courant * courant ≤ 0.5) (hmu0 : 0 ≤ mu) (hmu8 : mu ≤ 8) :
    let uNext := meshUpdate u uPrev (-mu * u) courant damping
    let lam2mu := courant * courant * mu
    let ePrev := (u - uPrev) * (u - uPrev) + lam2mu * (u * uPrev)
    let eNext := (uNext - u) * (uNext - u) + lam2mu * (uNext * u)
    0 ≤ ePrev ∧ 0 ≤ eNext ∧
    eNext - ePrev = -damping * ((uNext - uPrev) * (uNext - uPrev)) ∧
    eNext ≤ ePrev ∧
    (meshUpdate u u pull courant damping - u) * (1 + damping) = courant * courant * pull := by
  dsimp only
  have h1d_pos : 0 < 1 + damping := add_pos one_pos hd
  have h1d_ne : 1 + damping ≠ 0 := ne_of_lt h1d_pos
  have hlam2_nonneg : 0 ≤ courant * courant := square_nonneg courant
  have hq25 : (0 : R) ≤ 0.25 := sci_nonneg 25 2
  have hq0 : 0 ≤ courant * courant * mu * 0.25 :=
    mul_nonneg _ _ (mul_nonneg _ _ hlam2_nonneg hmu0) hq25
  have hq1 : courant * courant * mu * 0.25 ≤ 1 := by
    have h1 : 0 ≤ (0.5 - courant * courant) * mu := mul_nonneg _ _ (sub_nonneg hcfl) hmu0
    have h2 : 0 ≤ 0.5 * (8 - mu) := mul_nonneg _ _ half_nonneg (sub_nonneg hmu8)
    have h4 : courant * courant * mu ≤ 4 := le_by (add_nonneg h1 h2) (by ring)
    exact le_by (mul_nonneg _ _ (sub_nonneg h4) hq25) (by ring)
  have henergy_nonneg : ∀ a b : R, 0 ≤ (a - b) * (a - b) + courant * courant * mu * (a * b) := by
    intro a b
    have hsum : 0 ≤ (1 - courant * courant * mu * 0.25) * ((a - b) * (a - b)) +
        (courant * courant * mu * 0.25) * ((a + b) * (a + b)) :=
      add_nonneg (mul_nonneg _ _ (sub_nonneg hq1) (square_nonneg _))
        (mul_nonneg _ _ hq0 (square_nonneg _))
    exact le_by hsum (by ring)
  have hbal : (meshUpdate u uPrev (-mu * u) courant damping - u) *
        (meshUpdate u uPrev (-mu * u) courant damping - u) +
      courant * courant * mu * (meshUpdate u uPrev (-mu * u) courant damping * u) -
      ((u - uPrev) * (u - uPrev) + courant * courant * mu * (u * uPrev)) =
      -damping * ((meshUpdate u uPrev (-mu * u) courant damping - uPrev) *
        (meshUpdate u uPrev (-mu * u) courant damping - uPrev)) := by
    have hstep : meshUpdate u uPrev (-mu * u) courant damping * (1 + damping) =
        2 * u - (1 - damping) * uPrev + courant * courant * (-mu * u) := by
      unfold meshUpdate; exact div_mul h1d_ne
    generalize meshUpdate u uPrev (-mu * u) courant damping = un at hstep ⊢
    have hdiff : un - 2 * u + uPrev + courant * courant * mu * u = -damping * (un - uPrev) := by
      rw [show un - 2 * u + uPrev + courant * courant * mu * u =
          un * (1 + damping) - (2 * u - (1 - damping) * uPrev + courant * courant * (-mu * u)) -
          damping * (un - uPrev) by ring, hstep]; ring
    calc (un - u) * (un - u) + courant * courant * mu * (un * u) -
          ((u - uPrev) * (u - uPrev) + courant * courant * mu * (u * uPrev))
        = (un - uPrev) * (un - 2 * u + uPrev + courant * courant * mu * u) := by ring
      _ = (un - uPrev) * (-damping * (un - uPrev)) := by rw [hdiff]
      _ = -damping * ((un - uPrev) * (un - uPrev)) := by ring
  refine ⟨henergy_nonneg u uPrev, henergy_nonneg _ u, hbal, ?_, ?_⟩
  · exact le_by (mul_nonneg _ _ hd (square_nonneg (meshUpdate u uPrev (-mu * u) courant damping - uPrev))) (by
      rw [neg_sub_eq.symm, hbal]; ring)
  · have hrest : meshUpdate u u pull courant damping * (1 + damping) =
        2 * u - (1 - damping) * u + courant * courant * pull := by unfold meshUpdate; exact div_mul h1d_ne
    rw [show (meshUpdate u u pull courant damping - u) * (1 + damping) =
      meshUpdate u u pull courant damping * (1 + damping) - u * (1 + damping) by ring, hrest]; ring
where
  neg_sub_eq {a b : R} : -(a - b) = b - a := by ring

end Exact.synth.PhysicalExact
