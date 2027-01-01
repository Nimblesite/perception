/- [SYNTH-ADVANCED-SPECTRAL-PITCH] [SYNTH-GUARANTEES] [IR-LEAN] Theorems about the LLVM IR the
   released compiler emits for `SpectralPeaks::atMost (value, limit)`: returns `limit` when
   `value > limit`, else `value`. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedSpectralAtMost
open LlvmSubset

/-- What the compiled `spectralAtMost` answers for a spectral bin index and upper limit. -/
def answer (value limit : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«spectralAtMost» [.int value, .int limit] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem withinLimit :
    [answer 0 512, answer 256 512, answer 512 512, answer (-9223372036854775808) 0] =
    [some (.int 0), some (.int 256), some (.int 512),
     some (.int (-9223372036854775808))] := by kernel_rfl

theorem clampedToLimit :
    [answer 513 512, answer 4096 512, answer 9223372036854775807 2048] =
    [some (.int 512), some (.int 512), some (.int 2048)] := by kernel_rfl

/-- For every 64-bit signed input: `value` up to `limit`, else `limit`. -/
theorem every (value limit : Int) : answer value limit =
    some (.int (if intLt (asSigned 64 limit) (asSigned 64 value) then limit else value)) := by every_input

end EmittedSpectralAtMost
