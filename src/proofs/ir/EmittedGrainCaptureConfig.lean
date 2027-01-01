/- [SYNTH-ADVANCED-GRAINS] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `GrainCapture::config (capacity, sampleRate)`: returns 1 iff `2 <= capacity <= 1048576` and
   `8000 <= sampleRate <= 192000`, else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedGrainCaptureConfig
open LlvmSubset

/-- What the compiled `grainCaptureConfig` answers (`1` for valid, `0` for rejected). -/
def answer (capacity sampleRate : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«grainCaptureConfig» [.int capacity, .int sampleRate] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem validBounds :
    [answer 2 8000, answer 48000 48000, answer 1048576 192000] =
    [some (.int 1), some (.int 1), some (.int 1)] := by kernel_rfl

theorem rejectedBounds :
    [answer 1 48000, answer 1048577 48000, answer 4096 7999, answer 4096 192001,
     answer (-9223372036854775808) 9223372036854775807] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0), some (.int 0)] := by kernel_rfl

/-- For every 64-bit signed input: 2 to 1048576 frames at 8000 to 192000 Hz and nothing else. -/
theorem every (capacity sampleRate : Int) : answer capacity sampleRate =
    some (.int (if intLe 2 (asSigned 64 capacity) && intLe (asSigned 64 capacity) 1048576 &&
        intLe 8000 (asSigned 64 sampleRate) && intLe (asSigned 64 sampleRate) 192000 then 1 else 0)) := by every_input

end EmittedGrainCaptureConfig
