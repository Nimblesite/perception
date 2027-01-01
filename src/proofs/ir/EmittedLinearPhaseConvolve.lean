/- [DAW-MIX-BUS-EQ] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `LinearPhaseEqs::convolveSize taps`: exact 5-tier power-of-two FFT size ladder across
   127/128, 255/256, 511/512, 1023/1024 and int64 extremes. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedLinearPhaseConvolve
open LlvmSubset

/-- What the compiled `convolveSize` answers. -/
def answer (taps : Int) : Option Val :=
  match runFn Emitted.module 32 Emitted.«convolveSize» [.int taps] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem tierBoundaries :
    [answer 33, answer 127, answer 128, answer 255, answer 256,
     answer 511, answer 512, answer 1023, answer 1024, answer 1025] =
    [some (.int 256), some (.int 256), some (.int 512), some (.int 512), some (.int 1024),
     some (.int 1024), some (.int 2048), some (.int 2048), some (.int 4096), some (.int 4096)] := by kernel_rfl

theorem extremes :
    [answer (-9223372036854775808), answer 9223372036854775807] =
    [some (.int 256), some (.int 4096)] := by kernel_rfl

/-- The smallest of 256, 512, 1024, 2048 and 4096 above twice the taps. -/
def tier (taps : Nat) : Int :=
  if 2 * taps < 256 then 256 else if 2 * taps < 512 then 512 else if 2 * taps < 1024 then 1024
  else if 2 * taps < 2048 then 2048 else 4096

/-- Whether the compiled code answers its tier for the first `count` of the taps from 33 up. -/
def agrees : Nat → Bool
  | 0 => true
  | count + 1 => (match answer (.ofNat (33 + count)) with
      | some (.int size) => decide (size = tier (33 + count))
      | _ => false) && agrees count

theorem reached : ∀ (count k : Nat), agrees count = true → k < count →
    answer (.ofNat (33 + k)) = some (.int (tier (33 + k)))
  | 0, _, _, below => absurd below (Nat.not_lt_zero _)
  | count + 1, k, all, below => by
    unfold agrees at all
    cases found : (match answer (.ofNat (33 + count)) with
      | some (.int size) => decide (size = tier (33 + count))
      | _ => false) with
    | false => rw [found] at all; exact Bool.noConfusion all
    | true =>
      rw [found] at all
      rcases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ below) with lower | same
      · exact reached count k all lower
      · subst same
        revert found
        cases h : answer (.ofNat (33 + k)) with
        | none => intro impossible; exact Bool.noConfusion impossible
        | some value =>
          cases value with
          | int size => intro held; rw [of_decide_eq_true held]
          | _ => intro impossible; exact Bool.noConfusion impossible

/-- For every number of taps the function accepts, 33 to 1025 (its `@bound`): the smallest tier above twice the
    taps. -/
theorem every (k : Nat) (allowed : k < 993) : answer (.ofNat (33 + k)) = some (.int (tier (33 + k))) :=
  reached 993 k (by kernel_rfl) allowed

end EmittedLinearPhaseConvolve
