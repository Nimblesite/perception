/- [DAW-MIX-BUS-EQ] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `LinearPhaseEqs::designSize taps`: returns 4096 iff `taps > 513`, else 2048. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedLinearPhaseSize
open LlvmSubset

/-- What the compiled `designSize` answers. -/
def answer (taps : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«designSize» [.int taps] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem designBoundaries :
    [answer 33, answer 513, answer 514, answer 1025,
     answer (-9223372036854775808), answer 9223372036854775807] =
    [some (.int 2048), some (.int 2048), some (.int 4096), some (.int 4096),
     some (.int 2048), some (.int 4096)] := by kernel_rfl

/-- For every 64-bit signed input: 4096 above 513 taps, else 2048. -/
theorem every (taps : Int) : answer taps =
    some (.int (if intLt 513 (asSigned 64 taps) then 4096 else 2048)) := by every_input

end EmittedLinearPhaseSize
