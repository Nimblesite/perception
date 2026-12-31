/- [SYNTH-ADVANCED-GRAINS] [SYNTH-GUARANTEES] [IR-LEAN] Theorems about the LLVM IR the released
   compiler emits for `GrainCapture::retainedFrames (count, capacity)`: returns `count` when
   `count < capacity`, else `capacity`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedGrainRetained
open LlvmSubset

/-- What the compiled `grainRetained` answers for captured frames vs ring capacity. -/
def answer (count capacity : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«grainRetained» [.int count, .int capacity] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem underCapacity :
    [answer 0 1024, answer 512 1024, answer (-1) 0, answer (-9223372036854775808) 1] =
    [some (.int 0), some (.int 512), some (.int (-1)),
     some (.int (-9223372036854775808))] := by kernel_rfl

theorem atAndOverCapacity :
    [answer 1024 1024, answer 2048 1024, answer 9223372036854775807 1048576] =
    [some (.int 1024), some (.int 1024), some (.int 1048576)] := by kernel_rfl

/-- For every 64-bit signed input: `count` below `capacity`, else `capacity`. -/
theorem every (count capacity : Int) : answer count capacity =
    some (.int (if intLt (asSigned 64 count) (asSigned 64 capacity) then count else capacity)) := by every_input

end EmittedGrainRetained
