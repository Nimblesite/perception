/- [SYNTH-DSP] [SYNTH-GUARANTEES] [IR-LEAN] Theorems about the LLVM IR the released compiler emits
   for `Ranges::within (value, low, high)` (integer monomorphization): returns 1 iff
   `low <= value <= high`, else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedRangesWithin
open LlvmSubset

/-- What the compiled `rangesWithin` answers (`1` inside `[low, high]`, `0` outside). -/
def answer (value low high : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«rangesWithin» [.int value, .int low, .int high] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem inBounds :
    [answer 0 0 0, answer 0 0 10, answer 5 0 10, answer 10 0 10, answer (-5) (-10) 0,
     answer (-9223372036854775808) (-9223372036854775808) 0,
     answer 9223372036854775807 0 9223372036854775807] =
    [some (.int 1), some (.int 1), some (.int 1), some (.int 1), some (.int 1),
     some (.int 1), some (.int 1)] := by kernel_rfl

theorem outOfBounds :
    [answer (-1) 0 10, answer 11 0 10, answer 5 10 0,
     answer (-9223372036854775808) (-1) 1, answer 9223372036854775807 (-1) 1] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0), some (.int 0)] := by kernel_rfl

/-- [SYNTH-MODULES-RANGES] For every 64-bit signed input: `low` to `high`, both included, and nothing else. -/
theorem every (value low high : Int) : answer value low high =
    some (.int (if intLe (asSigned 64 low) (asSigned 64 value) &&
        intLe (asSigned 64 value) (asSigned 64 high) then 1 else 0)) := by every_input

end EmittedRangesWithin
