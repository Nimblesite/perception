/- [SYNTH-HOST-STREAM] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `HostResponses::sameNotes (accepted, notes)`: returns 1 iff the worker handshake note-flag
   matches the layout's `acceptsNotes` boolean (`1` when true, `0` when false). -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedHostSameNotes
open LlvmSubset

/-- What the compiled `sameNotes` answers (`1` for match, `0` for mismatch). -/
def answer (accepted notes : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«sameNotes» [.int accepted, .int notes] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem matchingFlags :
    [answer 1 1, answer 0 0] = [some (.int 1), some (.int 1)] := by kernel_rfl

theorem mismatchedFlags :
    [answer 1 0, answer 0 1, answer 1 2, answer 0 (-1), answer 1 9223372036854775807] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0), some (.int 0)] := by kernel_rfl

/-- [SYNTH-MODULES-HOSTRESPONSES] For every note flag the host answers: a plug-in that takes notes matches 1 alone. -/
theorem everyTaken (notes : Int) : answer 1 notes = some (.int (if intEq (asSigned 64 notes) 1 then 1 else 0)) := by every_input

/-- [SYNTH-MODULES-HOSTRESPONSES] For every note flag the host answers: a plug-in that takes none matches 0 alone. -/
theorem everyIdle (notes : Int) : answer 0 notes = some (.int (if intEq (asSigned 64 notes) 0 then 1 else 0)) := by every_input

end EmittedHostSameNotes
