/- [SYNTH-HOST-VST] [SYNTH-GUARANTEES] [IR-LEAN] Theorems about the LLVM IR the released compiler
   emits for `Hosted::later (first, second)`: returns `first` when `first > second`, else `second`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedHostedLater
open LlvmSubset

/-- What the compiled `hostedLater` answers for two hosted event frame positions. -/
def answer (first second : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«hostedLater» [.int first, .int second] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem firstLater :
    [answer 10 3, answer 0 (-1), answer 48000 47999,
     answer 9223372036854775807 (-9223372036854775808)] =
    [some (.int 10), some (.int 0), some (.int 48000),
     some (.int 9223372036854775807)] := by kernel_rfl

theorem secondOrEqual :
    [answer 3 10, answer 7 7, answer (-10) (-2), answer (-9223372036854775808) 0] =
    [some (.int 10), some (.int 7), some (.int (-2)), some (.int 0)] := by kernel_rfl

/-- [SYNTH-MODULES-HOSTED] For every 64-bit signed input: the later of the two. -/
theorem every (first second : Int) : answer first second =
    some (.int (if intLt (asSigned 64 second) (asSigned 64 first) then first else second)) := by every_input

end EmittedHostedLater
