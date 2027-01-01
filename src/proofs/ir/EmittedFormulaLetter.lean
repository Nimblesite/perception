/- [SYNTH-FORMULA-NOTES] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Formulas::letter b`: returns 1 iff `65 <= b <= 90` (`'A'..'Z'`) or `97 <= b <= 122` (`'a'..'z'`),
   else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedFormulaLetter
open LlvmSubset

/-- What the compiled `formulaLetter` answers (`1` for ASCII letter, `0` otherwise). -/
def answer (byte : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«formulaLetter» [.int byte] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem validLetters :
    [answer 65, answer 90, answer 97, answer 122] =
    [some (.int 1), some (.int 1), some (.int 1), some (.int 1)] := by kernel_rfl

theorem rejectedBytes :
    [answer 64, answer 91, answer 96, answer 123,
     answer (-9223372036854775808), answer 9223372036854775807] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0),
     some (.int 0), some (.int 0)] := by kernel_rfl

set_option maxHeartbeats 1000000 in
/-- For every 64-bit signed input: `'a'` to `'z'`, `'A'` to `'Z'` and nothing else. -/
theorem every (byte : Int) : answer byte =
    some (.int (if (intLe 97 (asSigned 64 byte) && intLe (asSigned 64 byte) 122) ||
        (intLe 65 (asSigned 64 byte) && intLe (asSigned 64 byte) 90) then 1 else 0)) := by every_input

end EmittedFormulaLetter
