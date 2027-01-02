/- [SYNTH-ADVANCED-GRAINS-STREAM] [IR-LEAN] Theorems about the LLVM IR the released compiler emits
   for `Ranges::validSeed seed`: Park-Miller seeds must stay in `1 <= seed <= 2147483646`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedValidSeed
open LlvmSubset

/-- What the compiled `validSeed` answers (`1` for true, `0` for false). -/
def answer (seed : Int) : Option Val :=
  match runFn Emitted.module 8 Emitted.«validSeed» [.int seed] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem minSeed : answer 1 = some (.int 1) := by kernel_rfl
theorem typicalSeed : answer 42 = some (.int 1) := by kernel_rfl
theorem maxSeed : answer 2147483646 = some (.int 1) := by kernel_rfl
theorem zeroSeedRejected : answer 0 = some (.int 0) := by kernel_rfl
theorem negativeSeedRejected : answer (-7) = some (.int 0) := by kernel_rfl
theorem modulusRejected : answer 2147483647 = some (.int 0) := by kernel_rfl
theorem minInt64SeedRejected : answer (-9223372036854775808) = some (.int 0) := by kernel_rfl
theorem maxInt64SeedRejected : answer 9223372036854775807 = some (.int 0) := by kernel_rfl

/-- [SYNTH-MODULES-RANGES] For every 64-bit signed input: one to 2147483646 and nothing else. -/
theorem every (seed : Int) : answer seed =
    some (.int (if intLe 1 (asSigned 64 seed) && intLe (asSigned 64 seed) 2147483646 then 1 else 0)) := by every_input

end EmittedValidSeed
