/- [DAW-OSC-SAFETY] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Osc::stamp value`: returns 1 iff `0 <= value <= 4294967295` (valid 32-bit unsigned NTP word),
   else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedOscStamp
open LlvmSubset

/-- What the compiled `oscStamp` answers (`1` for valid 32-bit NTP word, `0` otherwise). -/
def answer (value : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«oscStamp» [.int value] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem validStamps :
    [answer 0, answer 1, answer 2147483647, answer 4294967294, answer 4294967295] =
    [some (.int 1), some (.int 1), some (.int 1), some (.int 1), some (.int 1)] := by kernel_rfl

theorem rejectedStamps :
    [answer (-1), answer (-2147483648), answer (-9223372036854775808),
     answer 4294967296, answer 9223372036854775807] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0), some (.int 0)] := by kernel_rfl

/-- [SYNTH-MODULES-OSC] For every 64-bit signed input: 0 to 4294967295 and nothing else. -/
theorem every (value : Int) : answer value =
    some (.int (if intLe 0 (asSigned 64 value) && intLe (asSigned 64 value) 4294967295 then 1 else 0)) := by every_input

end EmittedOscStamp
