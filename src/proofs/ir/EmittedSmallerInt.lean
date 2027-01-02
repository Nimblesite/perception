/- [SYNTH-DSP-PROOFS] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Ranges::smallerInt (one, other)`: exact signed 64-bit minimum across bounds and extremes. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedSmallerInt
open LlvmSubset

/-- What the compiled `smallerInt` answers. -/
def answer (one other : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«smallerInt» [.int one, .int other] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem firstSmaller : answer 3 8 = some (.int 3) := by kernel_rfl
theorem secondSmaller : answer 12 5 = some (.int 5) := by kernel_rfl
theorem equalValues : answer 7 7 = some (.int 7) := by kernel_rfl
theorem negativeFirst : answer (-10) 2 = some (.int (-10)) := by kernel_rfl
theorem bothNegative : answer (-3) (-9) = some (.int (-9)) := by kernel_rfl
theorem extremeMin : answer (-9223372036854775808) 9223372036854775807 =
    some (.int (-9223372036854775808)) := by kernel_rfl
theorem extremeMax : answer 9223372036854775807 (-9223372036854775808) =
    some (.int (-9223372036854775808)) := by kernel_rfl

/-- [SYNTH-MODULES-RANGES] [SYNTH-MODULES-GRAPHCLIPS] For every 64-bit signed input: the smaller of the two. -/
theorem every (one other : Int) : answer one other =
    some (.int (if intLt (asSigned 64 one) (asSigned 64 other) then one else other)) := by every_input

end EmittedSmallerInt
