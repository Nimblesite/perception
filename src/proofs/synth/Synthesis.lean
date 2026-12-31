/- Steps used by the Production*.lean.in proofs, which are about Perception's own code. Nothing in this file is
   a result about Perception by itself [SYNTH-DSP-PROOFS-RULES]. Handmade models are in Explanatory.lean. -/
namespace Synthesis

/-- Smith (5.1) factored into the multiply used by GrainMath.interpolated.
    Move the common product to the right by distributivity and commutativity. -/
theorem interpolatorFactor {α : Type} (add sub mul : α → α → α) (one a b t : α)
    (rightSub : ∀ x y z, mul (sub x y) z = sub (mul x z) (mul y z))
    (unit : ∀ x, mul one x = x) (comm : ∀ x y, mul x y = mul y x)
    (moveSub : ∀ x y z, add (sub x y) z = add x (sub z y)) :
    add (mul (sub one t) a) (mul t b) = add a (mul (sub b a) t) := by
  rw [rightSub, unit, moveSub, comm t b, comm t a, rightSub]

/-- Constant input is the zero-slope case of Smith's exactness on a line. -/
theorem interpolatorConstant {α : Type} (add sub mul : α → α → α) (zero a t : α)
    (selfSub : ∀ x, sub x x = zero) (zeroTimes : ∀ x, mul zero x = zero)
    (plusZero : ∀ x, add x zero = x) :
    add a (mul (sub a a) t) = a := by rw [selfSub, zeroTimes, plusZero]

/-- Smith (5.2). On the unit circle the numerator is a unit rotation of the
    conjugate denominator. Their magnitudes agree at every frequency. -/
theorem allpassMagnitude {α β : Type} (add mul : α → α → α) (conj : α → α) (norm : α → β)
    (one coeff delay : α) (realCoeff : conj coeff = coeff) (conjOne : conj one = one)
    (conjAdd : ∀ x y, conj (add x y) = add (conj x) (conj y))
    (conjMul : ∀ x y, conj (mul x y) = mul (conj x) (conj y))
    (normConj : ∀ x, norm (conj x) = norm x)
    (unitRotation : ∀ x, norm (mul x delay) = norm x) (circle : mul (conj delay) delay = one)
    (unitL : ∀ x, mul one x = x) (unitR : ∀ x, mul x one = x)
    (assoc : ∀ x y z, mul (mul x y) z = mul x (mul y z))
    (dist : ∀ x y z, mul (add x y) z = add (mul x z) (mul y z))
    (swap : ∀ x y, add x y = add y x) :
    norm (add coeff delay) = norm (add one (mul coeff delay)) := by
  have numerator : mul (conj (add one (mul coeff delay))) delay = add coeff delay := by
    rw [conjAdd, conjOne, conjMul, realCoeff, dist, unitL, assoc, circle, unitR, swap]
  exact (congrArg norm numerator).symm.trans ((unitRotation _).trans (normConj _))

/-- Smith's difference equation immediately preceding (5.2), factored by η. -/
theorem allpassRecurrence {α : Type} (add sub mul : α → α → α) (a x prevX prevY : α)
    (dist : ∀ u v w, mul u (sub v w) = sub (mul u v) (mul u w))
    (moveSub : ∀ u v w, sub (add u v) w = add (sub u w) v) :
    sub (add (mul a x) prevX) (mul a prevY) = add (mul a (sub x prevY)) prevX := by
  rw [moveSub, dist]

/-- Parker et al., equations (8)–(9). Apply the fundamental theorem of calculus
    to the oriented integral, then reverse both differences in the quotient. -/
theorem antiderivativeAverage {α : Type} (sub div integral : α → α → α) (primitive : α → α)
    (curr prev zero : α) (distinct : sub curr prev ≠ zero)
    (fundamental : ∀ a b, integral a b = sub (primitive b) (primitive a))
    (reverse : ∀ a b x y, sub x y ≠ zero → div (sub b a) (sub y x) = div (sub a b) (sub x y)) :
    div (integral curr prev) (sub prev curr) =
      div (sub (primitive curr) (primitive prev)) (sub curr prev) := by
  rw [fundamental]
  exact reverse _ _ _ _ distinct

/-- An arbitrary additive constant in the primitive cancels from (9). -/
theorem antiderivativeOffset {α : Type} (add sub div : α → α → α) (primitive : α → α)
    (curr prev c : α) (cancel : ∀ a b k, sub (add a k) (add b k) = sub a b) :
    div (sub (add (primitive curr) c) (add (primitive prev) c)) (sub curr prev) =
    div (sub (primitive curr) (primitive prev)) (sub curr prev) := by rw [cancel]

/-- In a constant segment f(x)=g the primitive is g*x+c, so (9) returns g. -/
theorem antiderivativeConstantCurve {α : Type} (add sub mul div : α → α → α)
    (curr prev gain c zero : α) (distinct : sub curr prev ≠ zero)
    (shift : ∀ a b k, sub (add a k) (add b k) = sub a b)
    (dist : ∀ a b k, sub (mul k a) (mul k b) = mul k (sub a b))
    (cancel : ∀ k x, x ≠ zero → div (mul k x) x = k) :
    div (sub (add (mul gain curr) c) (add (mul gain prev) c)) (sub curr prev) = gain := by
  rw [shift, dist]
  exact cancel _ _ distinct

def quarterSquares {α : Type} (add sub : α → α → α) (sq : α → α) (r c s : α) :=
  add (add (sq (sub r c)) (sq (add r s))) (add (sq (add r c)) (sq (sub r s)))

def sixSquares {α : Type} (add : α → α → α) (sq : α → α) (r : α) :=
  add (add (sq r) (sq r)) (add (add (sq r) (sq r)) (add (sq r) (sq r)))

/-- Four quarter-turn shifts of a Hann window. Multiply each amplitude by two:
    (1-c), (1+s), (1+c), (1-s). The sum of their squares is six, independently
    of the phase. Keep the scalar unit r symbolic for a homogeneous identity. -/
theorem hannQuarterEnergy {α : Type} (add sub : α → α → α) (sq : α → α)
    (assoc : ∀ a b c, add (add a b) c = add a (add b c))
    (comm : ∀ a b, add a b = add b a)
    (squares : ∀ a b, add (sq (sub a b)) (sq (add a b)) =
      add (add (sq a) (sq a)) (add (sq b) (sq b)))
    (r c s : α) (circle : add (sq c) (sq s) = sq r) :
    quarterSquares add sub sq r c s = sixSquares add sq r := by
  unfold quarterSquares sixSquares
  have regroup (a b c d : α) : add (add a b) (add c d) = add (add a c) (add b d) := by
    rw [assoc a b, ← assoc b c, comm b c, assoc c b, ← assoc a c]
  rw [regroup, comm (sq (add r s)) (sq (sub r s)), squares, squares,
      regroup, regroup (sq c) (sq c) (sq s) (sq s), circle, assoc]

/-- DFT polynomial at one bin, in increasing sample order. -/
def bin {α β : Type} (add mul : α → α → α) (zero root : α) (sample : β → α) : List β → α
  | [] => zero
  | x :: xs => add (sample x) (mul root (bin add mul zero root sample xs))

/-- The same polynomial on an even-length frame, consuming consecutive pairs. -/
def pairedBin {α : Type} (add mul : α → α → α) (zero root : α) : List (α × α) → α
  | [] => zero
  | (e, o) :: xs => add e (mul root (add o (mul root (pairedBin add mul zero root xs))))

/-- Smith (A.1). Splitting even and odd powers leaves two half-size transforms
    at the squared root, with one extra root multiplying the odd transform. -/
theorem radixTwoSplit {α : Type} (add mul : α → α → α) (zero z : α)
    (plusZero : ∀ a, add a zero = a) (timesZero : ∀ a, mul a zero = zero)
    (addAssoc : ∀ a b c, add (add a b) c = add a (add b c))
    (comm : ∀ a b, add a b = add b a)
    (mulAssoc : ∀ a b c, mul (mul a b) c = mul a (mul b c))
    (dist : ∀ a b c, mul a (add b c) = add (mul a b) (mul a c))
    (frame : List (α × α)) :
    pairedBin add mul zero z frame =
      add (bin add mul zero (mul z z) Prod.fst frame)
        (mul z (bin add mul zero (mul z z) Prod.snd frame)) := by
  induction frame with
  | nil => exact ((congrArg (add zero) (timesZero z)).trans (plusZero zero)).symm
  | cons pair rest ih =>
    obtain ⟨e, o⟩ := pair
    simp only [pairedBin, bin, ih, dist, mulAssoc, addAssoc]
    rw [← addAssoc (mul z o), comm (mul z o), addAssoc]

/-- Smith's upper butterfly. Advancing k by half a frame negates z and
    preserves its square, so both bins share the same two subtransforms. -/
theorem radixTwoUpper {α : Type} (add mul : α → α → α) (neg : α → α) (zero z : α)
    (plusZero : ∀ a, add a zero = a) (timesZero : ∀ a, mul a zero = zero)
    (addAssoc : ∀ a b c, add (add a b) c = add a (add b c))
    (comm : ∀ a b, add a b = add b a)
    (mulAssoc : ∀ a b c, mul (mul a b) c = mul a (mul b c))
    (dist : ∀ a b c, mul a (add b c) = add (mul a b) (mul a c))
    (negSquare : ∀ a, mul (neg a) (neg a) = mul a a)
    (negMul : ∀ a b, mul (neg a) b = neg (mul a b)) (frame : List (α × α)) :
    pairedBin add mul zero (neg z) frame =
      add (bin add mul zero (mul z z) Prod.fst frame)
        (neg (mul z (bin add mul zero (mul z z) Prod.snd frame))) := by
  rw [radixTwoSplit add mul zero (neg z) plusZero timesZero addAssoc comm mulAssoc dist, negSquare, negMul]

/-- DFT superposition, addition part. Distribute each twiddle over the two
    contributions, then collect terms from the same input signal. -/
theorem binAdditive {α ι : Type} (add mul : α → α → α) (zero z : α)
    (plusZero : ∀ a, add a zero = a) (assoc : ∀ a b c, add (add a b) c = add a (add b c))
    (comm : ∀ a b, add a b = add b a)
    (dist : ∀ a b c, mul a (add b c) = add (mul a b) (mul a c))
    (x y : ι → α) (indices : List ι) :
    bin add mul zero z (fun i => add (x i) (y i)) indices =
      add (bin add mul zero z x indices) (bin add mul zero z y indices) := by
  induction indices with
  | nil => exact (plusZero zero).symm
  | cons i rest ih =>
    simp only [bin, ih, dist, assoc]
    rw [← assoc (y i), comm (y i), assoc]

end Synthesis
