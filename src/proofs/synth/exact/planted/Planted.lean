import Attack
/- [SYNTH-DSP-PROOFS-FAKES] Theorems written to be worthless. `mutantkit fake-check` must refuse each one, or the run
   fails: a judge that lets these through says nothing about the others. They prove nothing about Perception. -/
open Field Exact
namespace Exact.synth.Planted
def scaled {R : Type} [Ops R] (level gain : R) : R := level * gain
variable {R : Type} [Field R]

/-- True for code that always answers 0. -/
theorem constant (l g : R) (h : 0 ≤ l) (k : 0 ≤ g) : 0 ≤ scaled l g := mul_nonneg l g h k
/-- True for code that hands back its input. -/
theorem argument (l : R) : scaled l 1 = l := mul_one l
/-- The code again, in the code's own words. -/
theorem copied (l g : R) : scaled l g = l * g := rfl

#judge Exact.synth.Planted.constant
#judge Exact.synth.Planted.argument
#judge Exact.synth.Planted.copied
end Exact.synth.Planted
