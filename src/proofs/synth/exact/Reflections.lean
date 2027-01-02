import Order
import Formula_reflections
/- The Householder reflection of src/synth/src/reflections.lean, over any number of lines. Source: Smith, Householder
   Feedback Matrix. -/
open Field Exact
namespace Exact.synth.Reflections
variable {R : Type} [Field R]

/-- The sum of the lines. -/
def total [Ops R] : List R → R
  | [] => 0
  | x :: rest => x + total rest

private theorem nat_nonneg : (n : Nat) → 0 ≤ (Ops.nat n : R)
  | 0 => le_refl 0
  | n + 1 => by rw [nat_add]; exact add_nonneg (nat_nonneg n) zero_le_one

private theorem spread (h : R) : (xs : List R) →
    total (xs.map fun x => (x - h) * (x - h)) = total (xs.map fun x => x * x) - 2 * h * total xs + Ops.nat xs.length * (h * h)
  | [] => by
    show (0 : R) = 0 - 2 * h * 0 + 0 * (h * h); ring
  | x :: rest => by
    show (x - h) * (x - h) + total (rest.map _) = x * x + total (rest.map _) - 2 * h * (x + total rest) + Ops.nat (rest.length + 1) * (h * h)
    rw [spread h rest, nat_add]
    show _ = _ + (Ops.nat rest.length + 1) * (h * h)
    ring

private theorem moved (h : R) : (xs : List R) → total (xs.map fun x => x - h) = total xs - Ops.nat xs.length * h
  | [] => by show (0 : R) = 0 - 0 * h; ring
  | x :: rest => by
    show x - h + total (rest.map _) = x + total rest - Ops.nat (rest.length + 1) * h
    rw [moved h rest, nat_add]
    show _ = _ - (Ops.nat rest.length + 1) * h
    ring

/-- [SYNTH-MODULES-REFLECTIONS] [SYNTH-MODULES-FEEDBACKMATRICES] [SYNTH-MODULES-REVERBS] The reflection keeps the energy
    of any number of lines, so only the gains between them make a network decay. It is a mirror and not a matrix that
    does nothing: what the lines have in common comes back with its sign turned. -/
theorem energyKept (x : R) (rest : List R) :
    let lines := x :: rest
    total (lines.map fun v => reflected v (total lines) (Ops.nat lines.length) * reflected v (total lines) (Ops.nat lines.length))
      = total (lines.map fun v => v * v) ∧
    total (lines.map fun v => reflected v (total lines) (Ops.nat lines.length)) = -total lines := by
  intro lines
  have p : (0 : R) < Ops.nat lines.length := by
    show (0 : R) < Ops.nat (rest.length + 1)
    rw [nat_add]
    exact lt_by (add_pos one_pos (nat_nonneg rest.length)) (by show Ops.nat rest.length + 1 - 0 = _; ring)
  unfold reflected
  rw [spread, moved]
  have share : 2 * total lines / Ops.nat lines.length * Ops.nat lines.length = 2 * total lines := div_mul (ne_of_lt p)
  generalize 2 * total lines / Ops.nat lines.length = h at share
  have twice : Ops.nat lines.length * (h * h) = h * Ops.nat lines.length * h := by ring
  have once : Ops.nat lines.length * h = h * Ops.nat lines.length := by ring
  rw [twice, once, share]; exact ⟨by ring, by ring⟩
end Exact.synth.Reflections
