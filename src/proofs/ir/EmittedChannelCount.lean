/- [SYNTH-GRAPH-CHANNELS] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Graphs::channelCount count`: returns 1 iff `1 <= count <= 64`, else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedChannelCount
open LlvmSubset

/-- What the compiled `channelCount` answers (`1` for true, `0` for false). -/
def answer (count : Int) : Option Val :=
  match runFn Emitted.module 8 Emitted.«channelCount» [.int count] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem minChannel : answer 1 = some (.int 1) := by kernel_rfl
theorem stereoChannel : answer 2 = some (.int 1) := by kernel_rfl
theorem maxChannel : answer 64 = some (.int 1) := by kernel_rfl
theorem zeroRejected : answer 0 = some (.int 0) := by kernel_rfl
theorem negativeRejected : answer (-1) = some (.int 0) := by kernel_rfl
theorem overMaxRejected : answer 65 = some (.int 0) := by kernel_rfl
theorem minInt64Rejected : answer (-9223372036854775808) = some (.int 0) := by kernel_rfl
theorem maxInt64Rejected : answer 9223372036854775807 = some (.int 0) := by kernel_rfl

/-- [SYNTH-MODULES-GRAPHS] For every 64-bit signed input: one to 64 and nothing else. -/
theorem every (count : Int) : answer count =
    some (.int (if intLe 1 (asSigned 64 count) && intLe (asSigned 64 count) 64 then 1 else 0)) := by every_input

end EmittedChannelCount
