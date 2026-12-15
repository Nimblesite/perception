/- [SYNTH-HOST-STREAM] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `HostResponses::sameNotes (accepted, notes)`: returns 1 iff the worker handshake note-flag
   matches the layout's `acceptsNotes` boolean (`1` when true, `0` when false). -/
import LlvmSubset
import Emitted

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

end EmittedHostSameNotes
