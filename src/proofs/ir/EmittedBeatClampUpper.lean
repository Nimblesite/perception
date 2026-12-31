/- [SYNTH-DSP] [SYNTH-GUARANTEES] [IR-LEAN] Theorems about the LLVM IR the released compiler emits
   for `BeatSlicers::clampUpper (value, upper)`: returns `value` when `value <= upper`, else `upper`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedBeatClampUpper
open LlvmSubset

/-- What the compiled `beatClampUpper` answers for a slice index and upper bound. -/
def answer (value upper : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«beatClampUpper» [.int value, .int upper] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem belowAndAtUpper :
    [answer 0 16, answer 8 16, answer 16 16, answer (-5) 0, answer (-9223372036854775808) 0] =
    [some (.int 0), some (.int 8), some (.int 16), some (.int (-5)),
     some (.int (-9223372036854775808))] := by kernel_rfl

theorem aboveUpper :
    [answer 17 16, answer 100 16, answer 0 (-1), answer 9223372036854775807 48000] =
    [some (.int 16), some (.int 16), some (.int (-1)), some (.int 48000)] := by kernel_rfl

/-- For every 64-bit signed input: `value` up to `upper`, else `upper`. -/
theorem every (value upper : Int) : answer value upper =
    some (.int (if intLe (asSigned 64 value) (asSigned 64 upper) then value else upper)) := by every_input

end EmittedBeatClampUpper
