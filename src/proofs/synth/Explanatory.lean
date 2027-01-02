import Synthesis
/- EXPLANATORY ONLY [SYNTH-DSP-PROOFS-RULES]. Every theorem here is about a handmade model, never about
   Perception's code. Each one names the code it explains, says where the two disagree and which is wrong, and
   says why the model cannot generate the code. None is counted or listed as a proof of Perception.
   Delete one as soon as the code itself is proved. The unmarked definitions and lemmas are steps used by these. -/
namespace Explanatory
open Synthesis

def total {α β : Type} (add : α → α → α) (zero : α) (weight : β → α) : List β → α
  | [] => zero
  | gain :: rest => add (weight gain) (total add zero weight rest)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: SpectralStreams.overlapped, SpectralStreams.overlapScale.
    Mismatch: The code scales each frame and adds it to a running buffer, rounding every step. Neither is wrong:
      the model has no rounding.
    Cannot generate the code: Its laws (`distributes`, a gain sum of exactly one) are false for binary64
      numbers, so code generated from it would not reconstruct exactly either.
    Proof on the code: ProductionFft.overlapReconstructs. -/
theorem weightedOverlapAdd {α : Type} (add mul : α → α → α) (zero one sample : α)
    (mulZero : mul sample zero = zero) (mulOne : mul sample one = sample)
    (distributes : ∀ a b, mul sample (add a b) = add (mul sample a) (mul sample b))
    (gains : List α) (normalized : total add zero id gains = one) :
    total add zero (mul sample) gains = sample := by
  have factor (xs : List α) :
      total add zero (mul sample) xs = mul sample (total add zero id xs) := by
    induction xs with
    | nil => exact mulZero.symm
    | cons a xs ih => exact (congrArg (add (mul sample a)) ih).trans (distributes a _).symm
  exact (factor gains).trans ((congrArg (mul sample) normalized).trans mulOne)

/-- Smith (7.3), with the spatial interval chosen as one time step of travel.
    Walking m sites indexes the two rails by m earlier or later samples. -/
def walk {ι : Type} (step : ι → ι) : Nat → ι → ι
  | 0, time => time
  | m + 1, time => walk step m (step time)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: DelayLines.push.
    Mismatch: The model is two signals known for all time; the code is one finite line per loop, holding only
      past samples. Neither is wrong.
    Cannot generate the code: A signal defined over all time cannot be stored or run.
    Proof on the code: ProductionFft.delayPropagation, ProductionFft.delayFullTraversal. -/
theorem travelingWavePropagation {ι α : Type} (prev next : ι → ι)
    (prevNext : ∀ t, prev (next t) = t) (right left : ι → α) (t : ι) (m : Nat) :
    right (walk prev (m+1) (next t)) = right (walk prev m t) ∧
    left (walk next m (next t)) = left (walk next (m+1) t) :=
  ⟨congrArg (fun u => right (walk prev m u)) (prevNext t), rfl⟩

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Wavetables, TableMath.harmonic.
    Mismatch: The model adds the last partial first; the code adds them in list order from its first value,
      which rounds differently. THE MODEL IS WRONG about the order.
    Cannot generate the code: It assumes every partial repeats exactly, which a rounded sine does not.
    Proof on the code: ProductionFft.additivePeriod.
    Source: Puckette, Periodic Signals. -/
theorem additivePeriod {ι α : Type} (add : α → α → α) (dc : α)
    (advance : ι → ι) (partials : List (ι → α)) (t : ι)
    (periodic : ∀ p, p ∈ partials → p (advance t) = p t) :
    total add dc (fun p => p (advance t)) partials = total add dc (fun p => p t) partials := by
  induction partials with
  | nil => rfl
  | cons p ps ih =>
    change add (p (advance t)) _ = add (p t) _
    rw [periodic p (.head ps), ih (fun q h => periodic q (.tail p h))]

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: SpectralStreams.overlapScale.
    Mismatch: The model assumes perfect reconstruction of every value; rounded code never has that. Neither is
      wrong.
    Cannot generate the code: It says what the gains must sum to and computes nothing.
    Proof on the code: ProductionFft.overlapNecessary.
    Source: Smith, Spectral Audio Signal Processing, equation (9.44). -/
theorem overlapNormalizationNecessary {α : Type} (add mul : α → α → α) (zero one : α)
    (unit : ∀ x, mul one x = x) (gains : List α)
    (reconstruct : ∀ x, total add zero (mul x) gains = x) :
    total add zero id gains = one := by
  have unchanged (xs : List α) : total add zero (mul one) xs = total add zero id xs := by
    induction xs with
    | nil => rfl
    | cons g gs ih =>
      change add (mul one g) _ = add g _
      rw [unit, ih]
  exact (unchanged gains).symm.trans (reconstruct one)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Interpolation.linear (generated from src/synth/src/interpolation.lean).
    Mismatch: The model evaluates `a + (b - a) * 1` and calls it `b`; in binary64 that can miss `b`. THE MODEL
      IS WRONG: the generated code returns `a` at 0 and `b` at 1 directly by a branch, and evaluates `a + (b - a) * fraction` elsewhere.
    Cannot generate the code: Superseded by the generated formula in src/synth/src/interpolation.lean.
    Proof on the code: Exact.synth.Interpolation.linearExact.
    Source: Smith, Linear Interpolation, equation (5.1). -/
theorem interpolatorEndpoints {α : Type} (add sub mul : α → α → α) (zero one a b : α)
    (timesZero : ∀ x, mul x zero = zero) (timesOne : ∀ x, mul x one = x)
    (plusZero : ∀ x, add x zero = x) (cancel : ∀ x y, add x (sub y x) = y) :
    add a (mul (sub b a) zero) = a ∧ add a (mul (sub b a) one) = b := by
  rw [timesZero, plusZero, timesOne, cancel]
  exact ⟨rfl, rfl⟩

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: PhaseOperators.shaped.
    Mismatch: The model is given the phase, window and sine as finished numbers; the code computes them. Neither
      is wrong.
    Cannot generate the code: The parts that make the sound are its inputs, so there is nothing to generate.
    Proof on the code: ProductionFft.wavePulseZeroIndices.
    Source: Smart, DAFx25, equations (8) and (9). -/
theorem zeroPulseIndices {α : Type} (add mul : α → α → α) (zero : α)
    (rightZero : ∀ x, mul x zero = zero) (leftZero : ∀ x, mul zero x = zero)
    (addZero : ∀ x, add x zero = x) (first : Bool)
    (base₁ base₂ window₁ window₂ sine₁ sine₂ : α) :
    (if first then add base₁ (mul (mul window₁ zero) sine₁)
     else add base₂ (mul (mul window₂ zero) sine₂)) =
    (if first then base₁ else base₂) := by
  rw [rightZero, rightZero, leftZero, leftZero, addZero, addZero]

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: GrainWindows.hann.
    Mismatch: The model evaluates the cosine at both ends; the code returns 0.0 there without evaluating it. THE
      MODEL IS WRONG about how: its formula divides zero by zero for a one-sample grain.
    Cannot generate the code: It assumes the cosine of a full turn is exactly one, and 6.283185307179586 is not
      exactly a full turn.
    Proof on the code: ProductionFft.grainHannEndpoints.
    Source: Smith, Hann window, equation (4.18). -/
theorem hannEndpoints {α : Type} (sub mul : α → α → α) (cos : α → α)
    (zero one half turn : α) (cosZero : cos zero = one) (cosTurn : cos turn = one)
    (timesOne : ∀ x, mul x one = x) (selfSub : ∀ x, sub x x = zero) :
    sub half (mul half (cos zero)) = zero ∧ sub half (mul half (cos turn)) = zero := by
  rw [cosZero, cosTurn, timesOne, selfSub]
  exact ⟨rfl, rfl⟩

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: SpectralMath.hann, SpectralStreams.overlapScale.
    Mismatch: The model is given cosines that satisfy the circle identity exactly; rounded cosines do not.
      Neither is wrong.
    Cannot generate the code: It is an identity between sums of squares, not a computation the renderer makes.
    Proof on the code: ProductionFft.hannEnergyEighth.
    Source: Smith, Weighted Overlap Add, equation (9.45). -/
theorem hannEighthEnergy {α : Type} (add sub : α → α → α) (sq : α → α)
    (assoc : ∀ a b c, add (add a b) c = add a (add b c))
    (comm : ∀ a b, add a b = add b a)
    (squares : ∀ a b, add (sq (sub a b)) (sq (add a b)) =
      add (add (sq a) (sq a)) (add (sq b) (sq b)))
    (r c s c' s' : α) (evenCircle : add (sq c) (sq s) = sq r)
    (oddCircle : add (sq c') (sq s') = sq r) :
    add (quarterSquares add sub sq r c s) (quarterSquares add sub sq r c' s') =
    add (sixSquares add sq r) (sixSquares add sq r) := by
  rw [hannQuarterEnergy add sub sq assoc comm squares r c s evenCircle,
      hannQuarterEnergy add sub sq assoc comm squares r c' s' oddCircle]

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Ffts.forward.
    Mismatch: The model sums every sample for each bin; the code is a fast transform. Neither is wrong.
    Cannot generate the code: Generated code would take N² steps where the transform takes N log N.
    Proof on the code: ProductionFft.realSamplesConjugate.
    Source: Smith, Mathematics of the DFT, Symmetry. -/
theorem realBinConjugate {α : Type} (add mul : α → α → α) (zero z : α) (conj : α → α)
    (conjZero : conj zero = zero)
    (conjAdd : ∀ a b, conj (add a b) = add (conj a) (conj b))
    (conjMul : ∀ a b, conj (mul a b) = mul (conj a) (conj b))
    (frame : List α) (realInput : ∀ x, x ∈ frame → conj x = x) :
    conj (bin add mul zero z id frame) = bin add mul zero (conj z) id frame := by
  induction frame with
  | nil => exact conjZero
  | cons x xs ih =>
    change conj (add x (mul z _)) = add x (mul (conj z) _)
    rw [conjAdd, conjMul, realInput x (.head xs), ih (fun y h => realInput y (.tail x h))]

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Ffts.forward.
    Mismatch: The model sums every sample for each bin, exactly; the code is a rounded fast transform. Neither
      is wrong.
    Cannot generate the code: Generated code would take N² steps where the transform takes N log N.
    Proof on the code: ProductionFft.scaledDftBin.
    Source: Smith, Mathematics of the DFT, Linearity. -/
theorem binHomogeneous {α ι : Type} (add mul : α → α → α) (zero z gain : α)
    (timesZero : ∀ a, mul a zero = zero) (comm : ∀ a b, mul a b = mul b a)
    (assoc : ∀ a b c, mul (mul a b) c = mul a (mul b c))
    (dist : ∀ a b c, mul a (add b c) = add (mul a b) (mul a c))
    (x : ι → α) (indices : List ι) :
    bin add mul zero z (fun i => mul gain (x i)) indices =
      mul gain (bin add mul zero z x indices) := by
  induction indices with
  | nil => exact (timesZero gain).symm
  | cons i rest ih =>
    simp only [bin, ih, dist]
    rw [← assoc z gain, comm z gain, assoc]

/-- `n` copies of a per-step error bound `u`, summed. -/
def copies {α : Type} (add : α → α → α) (zero u : α) : Nat → α
  | 0 => zero
  | n + 1 => add (copies add zero u n) u

/-- The total error after `n` steps, each adding its own rounding error `δ k`. -/
def drift {α : Type} (add : α → α → α) (zero : α) (δ : Nat → α) : Nat → α
  | 0 => zero
  | n + 1 => add (drift add zero δ n) (δ n)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Oscillators.next, Waves.wrap.
    Mismatch: The model says the wrap is exact. It is for a phase from 0 to 2, but a small negative phase
      rounds. THE CODE WAS WRONG there: `Waves.wrap` returned 1.0 for -1e-17, outside its promised [0, 1). It
      now returns 0.0. The model still leaves that rounding out.
    Cannot generate the code: It bounds an error and computes no sample.
    Proof on the code: none yet.
    Source: Higham, Accuracy and Stability of Numerical Algorithms, 2nd edition, sections 2.2 and 4.2. -/
theorem accumulatedPhaseDrift {α : Type} (add : α → α → α) (zero u : α) (size : α → α)
    (le : α → α → Prop) (trans : ∀ a b c, le a b → le b c → le a c)
    (triangle : ∀ a b, le (size (add a b)) (add (size a) (size b)))
    (monotone : ∀ a b c d, le a b → le c d → le (add a c) (add b d))
    (sizeZero : le (size zero) zero) (δ : Nat → α) (rounding : ∀ k, le (size (δ k)) u) (n : Nat) :
    le (size (drift add zero δ n)) (copies add zero u n) := by
  induction n with
  | zero => exact sizeZero
  | succ n ih => exact trans _ _ _ (triangle _ _) (monotone _ _ _ _ ih (rounding n))

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockRenderer.rampAt.
    Mismatch: The model starts every block from a rounded phase, so its error grows once per block. THE MODEL IS
      WRONG, it is an older renderer: the code keeps one anchor and an integer frame count, and carries no error
      from block to block while the pitch holds. The product's rounding grows with the frame count instead,
      which the model holds constant.
    Cannot generate the code: It bounds an error and computes no sample.
    Proof on the code: none yet.
    Source: Higham, Accuracy and Stability of Numerical Algorithms, 2nd edition, sections 2.2 and 4.2. -/
theorem blockPhaseDrift {α : Type} (add : α → α → α) (zero c m r : α) (size : α → α)
    (le : α → α → Prop) (trans : ∀ a b c, le a b → le b c → le a c)
    (triangle : ∀ a b, le (size (add a b)) (add (size a) (size b)))
    (monotone : ∀ a b c d, le a b → le c d → le (add a c) (add b d))
    (sizeZero : le (size zero) zero) (carry : Nat → α) (carried : ∀ k, le (size (carry k)) c)
    (product sum : α) (multiplied : le (size product) m) (added : le (size sum) r) (block : Nat) :
    le (size (add (drift add zero carry block) (add product sum))) (add (copies add zero c block) (add m r)) :=
  trans _ _ _ (triangle _ _)
    (monotone _ _ _ _ (accumulatedPhaseDrift add zero c size le trans triangle monotone sizeZero carry carried block)
      (trans _ _ _ (triangle _ _) (monotone _ _ _ _ multiplied added)))

/-- A phase accumulator that never wraps or rounds: `n` additions of `step` to `start`. -/
def accumulate {α : Type} (add : α → α → α) (step start : α) : Nat → α
  | 0 => start
  | n + 1 => add (accumulate add step start n) step

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Oscillators.next, BlockRenderer.rampAt.
    Mismatch: The model never wraps the phase and never rounds; the code does both. Neither is wrong.
    Cannot generate the code: Binary64 addition is not associative, so its `assoc` law is false for the code.
    Proof on the code: none yet. -/
theorem accumulatorClosedForm {α : Type} (add : α → α → α) (zero step start : α)
    (rightZero : ∀ a, add a zero = a) (assoc : ∀ a b c, add (add a b) c = add a (add b c)) (n : Nat) :
    accumulate add step start n = add start (copies add zero step n) := by
  induction n with
  | zero => exact (rightZero start).symm
  | succ n ih => exact (congrArg (fun q => add q step) ih).trans (assoc start (copies add zero step n) step)

/-- `B + i` steps are `B` steps followed by `i` steps. -/
theorem copiesSplit {α : Type} (add : α → α → α) (zero step : α)
    (rightZero : ∀ a, add a zero = a) (assoc : ∀ a b c, add (add a b) c = add a (add b c)) (B i : Nat) :
    copies add zero step (B + i) = add (copies add zero step B) (copies add zero step i) := by
  induction i with
  | zero => exact (rightZero _).symm
  | succ i ih => exact (congrArg (fun q => add q step) ih).trans (assoc _ _ step)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockRenderer.rampAt.
    Mismatch: The model gets the same phase by regrouping additions of `step`, which rounding breaks. THE MODEL
      IS WRONG about why blocks agree: the code adds whole frame counts first and multiplies once.
    Cannot generate the code: Binary64 addition is not associative, so its `assoc` law is false for the code.
    Proof on the code: none yet. -/
theorem blockPartitionExact {α : Type} (add : α → α → α) (zero step start : α)
    (rightZero : ∀ a, add a zero = a) (assoc : ∀ a b c, add (add a b) c = add a (add b c)) (B i : Nat) :
    add (add start (copies add zero step B)) (copies add zero step i) =
      add start (copies add zero step (B + i)) :=
  (assoc start _ _).trans (congrArg (add start) (copiesSplit add zero step rightZero assoc B i).symm)

/-- One `step` per sample, each output in order. -/
def scan {σ β γ : Type} (step : σ → β → σ × γ) : σ → List β → σ × List γ
  | held, [] => (held, [])
  | held, x :: xs => ((scan step (step held x).1 xs).1, (step held x).2 :: (scan step (step held x).1 xs).2)

/-- Thread the state through the list, appending each output. -/
def blockLoop {σ β γ : Type} (step : σ → β → σ × γ) : σ → List γ → List β → σ × List γ
  | held, done, [] => (held, done)
  | held, done, x :: xs => blockLoop step (step held x).1 (done ++ [(step held x).2]) xs

theorem appendNil {γ : Type} : ∀ (xs : List γ), xs ++ [] = xs
  | [] => rfl
  | x :: xs => congrArg (List.cons x) (appendNil xs)

theorem appendAssoc {γ : Type} : ∀ (xs ys zs : List γ), (xs ++ ys) ++ zs = xs ++ (ys ++ zs)
  | [], _, _ => rfl
  | x :: xs, ys, zs => congrArg (List.cons x) (appendAssoc xs ys zs)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockKernels.scanTry.
    Mismatch: A step in the code can fail and stop the block, and the loop counts an index; the model's step
      always succeeds. THE MODEL IS WRONG to leave failure out.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem blockLoopIsScan {σ β γ : Type} (step : σ → β → σ × γ) :
    ∀ (xs : List β) (held : σ) (done : List γ),
      blockLoop step held done xs = ((scan step held xs).1, done ++ (scan step held xs).2)
  | [], held, done => congrArg (Prod.mk held) (appendNil done).symm
  | x :: xs, held, done =>
    (blockLoopIsScan step xs (step held x).1 (done ++ [(step held x).2])).trans
      (congrArg (Prod.mk _) (appendAssoc done [(step held x).2] _))

/-- One sample of a delay line holding `line`: play its oldest sample, append the input. -/
def delayStep {α : Type} : List α → α → List α × α
  | [], x => ([], x)
  | h :: t, x => (t ++ [x], h)

/-- The first `n` samples. -/
def takeN {α : Type} : Nat → List α → List α
  | 0, _ => []
  | _ + 1, [] => []
  | n + 1, x :: xs => x :: takeN n xs

/-- All but the first `n` samples. -/
def dropN {α : Type} : Nat → List α → List α
  | 0, xs => xs
  | _ + 1, [] => []
  | n + 1, _ :: xs => dropN n xs

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockKernels.delayBlock.
    Mismatch: An empty line passes the input through in the model and is an error in the code. THE MODEL IS
      WRONG: a delay with no storage must not pretend to work.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem delayLineBlock {α : Type} : ∀ (xs line : List α),
    scan delayStep line xs = (dropN xs.length (line ++ xs), takeN xs.length (line ++ xs))
  | [], line => congrArg (fun s => (s, ([] : List α))) (appendNil line).symm
  | x :: xs, [] => congrArg (fun p => (p.1, x :: p.2)) (delayLineBlock xs [])
  | x :: xs, h :: t =>
    (congrArg (fun p => (p.1, h :: p.2)) (delayLineBlock xs (t ++ [x]))).trans
      (congrArg (fun l => (dropN xs.length l, h :: takeN xs.length l)) (appendAssoc t [x] xs))

/-- Indexing a list at offset `n`, returning `none` past the end. -/
def atN {α : Type} : List α → Nat → Option α
  | [], _ => none
  | x :: _, 0 => some x
  | _ :: xs, n + 1 => atN xs n

/-- One per-sample delay-line shift: discard the oldest sample and append the new write. -/
def shiftOne {α : Type} : List α → α → List α
  | [], _ => []
  | _ :: t, w => t ++ [w]

/-- `n` per-sample shifts in sequence, writing each sample of `ws` in order. -/
def shiftMany {α : Type} : List α → List α → List α
  | line, [] => line
  | line, w :: ws => shiftMany (shiftOne line w) ws

theorem dropNPrefix {α : Type} : ∀ (xs ys : List α), dropN xs.length (xs ++ ys) = ys
  | [], _ => rfl
  | _ :: xs, ys => dropNPrefix xs ys

theorem atNPrefix {α : Type} : ∀ (xs : List α) (x : α) (ys : List α),
    atN (xs ++ x :: ys) xs.length = some x
  | [], _, _ => rfl
  | _ :: xs, x, ys => atNPrefix xs x ys

theorem shiftManyDrop {α : Type} : ∀ (ws line : List α),
    shiftMany line ws = dropN ws.length (line ++ ws)
  | [], line => (appendNil line).symm
  | _ :: ws, [] => shiftManyDrop ws []
  | w :: ws, _ :: t =>
    (shiftManyDrop ws (t ++ [w])).trans (congrArg (dropN ws.length) (appendAssoc t [w] ws))

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockInstrumentKernels.shiftChunk.
    Mismatch: None in the result, `listDrop line n ++ written`. The code takes `n` as a separate argument and
      does not check it against the length of `written`.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem shiftLineBlock {α : Type} (dropped kept ws : List α) (same : ws.length = dropped.length) :
    shiftMany (dropped ++ kept) ws = kept ++ ws := by
  rw [shiftManyDrop, same, appendAssoc, dropNPrefix]

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockInstrumentKernels.tapAt, BlockInstrumentKernels.tapSlice.
    Mismatch: The model reads one whole sample; the code blends two and reads 0.0 past the end. Reverb,
      Waveguide and Bowed now read pre-dropped views, not a shifted line. THE MODEL IS WRONG: it is older than
      the code.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem chunkedTapExact {α : Type} (dropped mid tail ws : List α) (x : α)
    (same : ws.length = dropped.length) :
    atN (shiftMany ((dropped ++ mid) ++ x :: tail) ws) mid.length =
      atN ((dropped ++ mid) ++ x :: tail) (dropped ++ mid).length := by
  have shifted : shiftMany ((dropped ++ mid) ++ x :: tail) ws = mid ++ x :: (tail ++ ws) := by
    rw [appendAssoc, shiftLineBlock dropped (mid ++ x :: tail) ws same, appendAssoc]
    rfl
  rw [shifted, atNPrefix mid x (tail ++ ws), atNPrefix (dropped ++ mid) x tail]

def rampRun {α : Type} (pos : Nat → α) : Nat → Nat → List α
  | _, 0 => []
  | s, n + 1 => pos s :: rampRun pos (s + 1) n

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockRenderer.rampAt.
    Mismatch: The model counts frames without limit; the code's 64-bit count stops at 9223372036854775807.
      Neither is wrong for any song that can exist.
    Cannot generate the code: It is an equation between two positions; `pos`, the part that computes one, is its
      input.
    Proof on the code: none yet. -/
theorem anchoredRampPartition {α : Type} (pos : Nat → α) (frames a k : Nat) :
    pos ((frames + a) + k) = pos (frames + (a + k)) :=
  congrArg pos (Nat.add_assoc frames a k)

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockRenderer.oscLoop.
    Mismatch: The model counts frames without limit; the code's 64-bit count stops at 9223372036854775807.
      Neither is wrong for any song that can exist.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem rampRunSplit {α : Type} (pos : Nat → α) :
    ∀ (a b s : Nat), rampRun pos s (a + b) = rampRun pos s a ++ rampRun pos (s + a) b
  | 0, b, s => by rw [Nat.zero_add, Nat.add_zero]; rfl
  | a + 1, b, s => by
    rw [Nat.add_right_comm a 1 b]
    show pos s :: rampRun pos (s + 1) (a + b) = pos s :: (rampRun pos (s + 1) a ++ rampRun pos (s + (a + 1)) b)
    rw [rampRunSplit pos a b (s + 1), Nat.add_assoc s 1 a, Nat.add_comm 1 a]

/-- Looking up a sample in a trimmed history is the same read at an absolute offset. -/
theorem tapAfterDrop {α : Type} : ∀ (n j : Nat) (xs : List α),
    atN (dropN n xs) j = atN xs (n + j)
  | 0, j, xs => by rw [Nat.zero_add]; rfl
  | _ + 1, _, [] => rfl
  | n + 1, j, _ :: xs => by
    rw [Nat.succ_add]
    exact tapAfterDrop n j xs

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: BlockInstrumentKernels.guideChunks.
    Mismatch: The model reads one combined history. THE MODEL IS WRONG: it is older than the code, which shifts
      the line once per chunk and reads pre-dropped views.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem waveguideHistoryTap {α : Type} (line writes : List α) (tap : Nat) :
    atN (shiftMany line writes) tap = atN (line ++ writes) (writes.length + tap) := by
  rw [shiftManyDrop, tapAfterDrop]

/-- Serialize the two PCM sample words of each Master frame in device order. -/
def stereoWords {α : Type} : List (α × α) → List α
  | [] => []
  | (l, r) :: xs => l :: r :: stereoWords xs

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: WaveFiles.stereoFloat.
    Mismatch: Every packet in the code is a whole WAV file with its own header, so two packets are not one long
      packet. THE MODEL IS WRONG to leave the header out; it holds for the samples after it.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem stereoPacketSplit {α : Type} : ∀ (xs ys : List (α × α)),
    stereoWords (xs ++ ys) = stereoWords xs ++ stereoWords ys
  | [], _ => rfl
  | (l, r) :: xs, ys => congrArg (List.cons l) (congrArg (List.cons r) (stereoPacketSplit xs ys))

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: WaveFiles.stereoFloat.
    Mismatch: The code writes four bytes per sample after a header; the model counts samples from zero. THE
      MODEL IS WRONG to leave the header out.
    Cannot generate the code: Nothing prevents it in principle. No tool generates Osprey from Lean yet.
    Proof on the code: none yet. -/
theorem stereoFrameAt {α : Type} : ∀ (xs ys : List (α × α)) (l r : α),
    atN (stereoWords (xs ++ (l, r) :: ys)) (xs.length * 2) = some l ∧
    atN (stereoWords (xs ++ (l, r) :: ys)) (xs.length * 2 + 1) = some r
  | [], _, _, _ => ⟨rfl, rfl⟩
  | (_, _) :: xs, ys, l, r => by
    simp only [List.length_cons, Nat.succ_mul]
    exact stereoFrameAt xs ys l r

/-- EXPLANATORY ONLY. A handmade model, not compiled into any module.
    Code: Streams.packetFrames.
    Mismatch: The model is handed the half and its remainder; the code computes them with `intDiv`. Neither is
      wrong.
    Cannot generate the code: It is a set of bounds on a split it is given, and never makes the split.
    Proof on the code: none yet. -/
theorem balancedMasterTail (half block q r : Nat) (lo : half ≤ q) (hi : q < block) (bit : r ≤ 1) :
    q + (q + r) = 2 * q + r ∧ half ≤ q ∧ q + r ≤ block ∧
    q ≤ q + r ∧ q + r ≤ q + 1 := by
  rw [Nat.two_mul, Nat.add_assoc]
  exact ⟨rfl, lo, Nat.le_trans (Nat.add_le_add_left bit q) hi,
    Nat.le_add_right q r, Nat.add_le_add_left bit q⟩

end Explanatory
