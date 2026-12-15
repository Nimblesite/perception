/- [SYNTH-HOST-STREAM] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `HostResponses::count remaining`: clamps VST3 worker chunk frames at 256 (`min(remaining, 256)`). -/
import LlvmSubset
import Emitted

namespace EmittedHostChunkCount
open LlvmSubset

/-- What the compiled `hostChunkCount` answers. -/
def answer (remaining : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«hostChunkCount» [.int remaining] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem belowCap :
    [answer 0, answer 1, answer 128, answer 255] =
    [some (.int 0), some (.int 1), some (.int 128), some (.int 255)] := by kernel_rfl

theorem atAndAboveCap :
    [answer 256, answer 257, answer 65536, answer 9223372036854775807,
     answer (-9223372036854775808)] =
    [some (.int 256), some (.int 256), some (.int 256), some (.int 256),
     some (.int (-9223372036854775808))] := by kernel_rfl

end EmittedHostChunkCount
