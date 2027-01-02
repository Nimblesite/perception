/- [SYNTH-RENDER-BLOCK] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Renderer::sooner (soonest, frame, position)`, which picks where automation splits a block:
   `frame` when `position < frame < soonest`, else `soonest`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedSooner
open LlvmSubset

/-- What the compiled `sooner` answers. -/
def answer (soonest frame position : Int) : Option Val :=
  match runFn Emitted.module 8 Emitted.«sooner» [.int soonest, .int frame, .int position] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem inside : answer 100 50 10 = some (.int 50) := by kernel_rfl
theorem atPosition : answer 100 10 10 = some (.int 100) := by kernel_rfl
theorem atSoonest : answer 100 100 10 = some (.int 100) := by kernel_rfl
theorem beforePosition : answer 100 3 10 = some (.int 100) := by kernel_rfl
theorem afterSoonest : answer 100 400 10 = some (.int 100) := by kernel_rfl
theorem nextFrame : answer 100 11 10 = some (.int 11) := by kernel_rfl
theorem lastFrame : answer 100 99 10 = some (.int 99) := by kernel_rfl
theorem negative : answer 0 (-5) (-9) = some (.int (-5)) := by kernel_rfl
theorem extremes : answer 9223372036854775807 9223372036854775806 (-9223372036854775808) =
    some (.int 9223372036854775806) := by kernel_rfl
theorem emptyWindow : answer 10 10 10 = some (.int 10) := by kernel_rfl

/-- [SYNTH-MODULES-RENDERER] For every 64-bit signed input: `frame` strictly between `position` and `soonest`, else `soonest`. -/
theorem every (soonest frame position : Int) : answer soonest frame position =
    some (.int (if intLt (asSigned 64 position) (asSigned 64 frame) &&
        intLt (asSigned 64 frame) (asSigned 64 soonest) then frame else soonest)) := by every_input

end EmittedSooner
