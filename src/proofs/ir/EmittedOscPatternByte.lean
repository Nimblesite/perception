/- [DAW-OSC-MODULE] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `OscInputs::isPatternByte byte`: returns 1 iff `byte` is one of the nine OSC address pattern
   metacharacters (` `, `#`, `*`, `,`, `?`, `[`, `]`, `{`, `}`), else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedOscPatternByte
open LlvmSubset

/-- What the compiled `isPatternByte` answers (`1` for pattern byte, `0` for ordinary byte). -/
def answer (byte : Int) : Option Val :=
  match runFn Emitted.module 32 Emitted.«isPatternByte» [.int byte] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem patternBytesRejected :
    [answer 32, answer 35, answer 42, answer 44, answer 63,
     answer 91, answer 93, answer 123, answer 125] =
    [some (.int 1), some (.int 1), some (.int 1), some (.int 1), some (.int 1),
     some (.int 1), some (.int 1), some (.int 1), some (.int 1)] := by kernel_rfl

theorem ordinaryBytesAllowed :
    [answer 47, answer 65, answer 97, answer 92, answer 124, answer 0, answer (-1)] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0),
     some (.int 0), some (.int 0), some (.int 0)] := by kernel_rfl

/-- [SYNTH-MODULES-OSCINPUTS] For every input: a space or one of `#*,?[]{}`, and nothing else. -/
theorem every (byte : Int) : answer byte =
    some (.int (if intEq (asSigned 64 byte) 32 || intEq (asSigned 64 byte) 35 || intEq (asSigned 64 byte) 42 || intEq (asSigned 64 byte) 44 || intEq (asSigned 64 byte) 63 ||
        intEq (asSigned 64 byte) 91 || intEq (asSigned 64 byte) 93 || intEq (asSigned 64 byte) 123 || intEq (asSigned 64 byte) 125 then 1 else 0)) := by every_input

end EmittedOscPatternByte
