import Order
import Formula_sidebands
/- Single-sideband shifting, src/synth/src/sidebands.lean. Source: Weaver, 1956. -/
open Field Elementary Exact
namespace Exact.synth.Sidebands
variable {R : Type}

/-- [SYNTH-MODULES-SIDEBANDS] One sideband only: a cosine at phase `θ` and its sine come out as the cosine at `θ + a`, with no image at `θ - a`. -/
theorem oneSideband [Elementary R] (θ a : R) : shifted (cos θ) (sin θ) a = cos (θ + a) := by
  unfold shifted; exact (cos_add θ a).symm

/-- [SYNTH-MODULES-SIDEBANDS] A tremolo never adds level: the gain stays between `1 - depth` at the trough and 1 at the crest, and reaches both. -/
theorem tremoloSpan [Field R] (d w : R) (hd : 0 ≤ d) (low : -1 ≤ w) (high : w ≤ 1) :
    1 - d ≤ tremolo d w ∧ tremolo d w ≤ 1 ∧ tremolo d 1 = 1 ∧ tremolo d (-1) = 1 - d := by
  unfold tremolo
  exact ⟨le_by (mul_nonneg _ _ (mul_nonneg _ _ hd half_nonneg) (sub_nonneg low)) (by ring),
    le_by (mul_nonneg _ _ (mul_nonneg _ _ hd half_nonneg) (sub_nonneg high)) (by ring), by ring, by ring⟩
end Exact.synth.Sidebands
