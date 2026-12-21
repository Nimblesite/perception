/- [SYNTH-FORMULA-NOTES] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `Formulas::digit b`: returns 1 iff `48 <= b <= 57` (ASCII `'0'`..`'9'`), else 0. -/
import LlvmSubset
import Emitted
import EveryInput

namespace EmittedFormulaDigit
open LlvmSubset

/-- What the compiled `formulaDigit` answers (`1` for ASCII digit, `0` otherwise). -/
def answer (byte : Int) : Option Val :=
  match runFn Emitted.module 16 Emitted.«formulaDigit» [.int byte] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem validDigits :
    [answer 48, answer 53, answer 57] = [some (.int 1), some (.int 1), some (.int 1)] := by kernel_rfl

theorem rejectedBytes :
    [answer 47, answer 58, answer 0, answer (-1),
     answer (-9223372036854775808), answer 9223372036854775807] =
    [some (.int 0), some (.int 0), some (.int 0), some (.int 0),
     some (.int 0), some (.int 0)] := by kernel_rfl

/-- For every 64-bit signed input: 48 to 57 and nothing else. -/
theorem every (byte : Int) : answer byte =
    some (.int (if intLe 48 (asSigned 64 byte) && intLe (asSigned 64 byte) 57 then 1 else 0)) := by every_input

end EmittedFormulaDigit
