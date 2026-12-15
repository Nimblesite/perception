/- [DAW-MIX-BUS-EQ] [IR-LEAN] Theorems about the LLVM IR the released compiler emits for
   `LinearPhaseEqs::convolveSize taps`: exact 5-tier power-of-two FFT size ladder across
   127/128, 255/256, 511/512, 1023/1024 and int64 extremes. -/
import LlvmSubset
import Emitted

namespace EmittedLinearPhaseConvolve
open LlvmSubset

/-- What the compiled `convolveSize` answers. -/
def answer (taps : Int) : Option Val :=
  match runFn Emitted.module 32 Emitted.«convolveSize» [.int taps] St.empty with
  | .ok (v, _) => some v
  | _ => none

theorem tierBoundaries :
    [answer 33, answer 127, answer 128, answer 255, answer 256,
     answer 511, answer 512, answer 1023, answer 1024, answer 1025] =
    [some (.int 256), some (.int 256), some (.int 512), some (.int 512), some (.int 1024),
     some (.int 1024), some (.int 2048), some (.int 2048), some (.int 4096), some (.int 4096)] := by kernel_rfl

theorem extremes :
    [answer (-9223372036854775808), answer 9223372036854775807] =
    [some (.int 256), some (.int 4096)] := by kernel_rfl

end EmittedLinearPhaseConvolve
