/- [SYNTH-MODULES-SEQUENCES] What joining two halves means, written once. Sequences.lean proves that the shipped `Sequences::halved` gives
   exactly this, for every input, and the FFT theorems (src/proofs/synth/ProductionFft.lean.in) use it in place of that call. -/
namespace Halves
variable {α β γ : Type}

/-- `apply` over each position, counted from `index`, and the pair at it, up to the shorter list. -/
def zippedFrom (apply : Nat → α → β → γ) : Nat → List α → List β → List γ
  | index, x :: xs, y :: ys => apply index x y :: zippedFrom apply (index + 1) xs ys
  | _, _, _ => []

/-- `lower` over every position and pair, then `upper` over the same. -/
def halved (lower upper : Nat → α → β → γ) (one : List α) (other : List β) : List γ :=
  zippedFrom lower 0 one other ++ zippedFrom upper 0 one other

end Halves
