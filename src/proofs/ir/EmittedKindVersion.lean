/- [SYNTH-MODULES-KINDS] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for `Kinds::version processor`:
   2 for a resonator or a modal bank, whose sound changed since their kind was introduced, and 1 for every other. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedKindVersion
open LlvmSubset

/-- Memory holding one processor of the kind `tag`, whose settings, if it has any, are `settings`. -/
def holding (tag : Int) (settings : Val) : St :=
  { St.empty with mem := [⟨true, true, 16, 0, [(0, .int tag), (8, settings)], .raw, 1, false, []⟩] }

/-- What the compiled `version` answers for that processor. -/
def answer (tag : Int) (settings : Val) : Option Val :=
  match runFn Emitted.module 16 Emitted.«kindVersion» [.ptr 0 0] (holding tag settings) with
  | .ok (v, _) => some v
  | _ => none

/-- [SYNTH-MODULES-KINDS] For every processor: 2 for kinds 3 and 4, the resonator and the modal bank, else 1. -/
theorem every (tag : Int) (settings : Val) : answer tag settings = some (.int
    (if intEq (asSigned 64 tag) 3 then 2 else if intEq (asSigned 64 tag) 4 then 2 else 1)) := by every_input

end EmittedKindVersion
