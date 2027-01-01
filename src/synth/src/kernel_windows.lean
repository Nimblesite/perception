/-! The window of a linear-phase filter [SYNTH-MODULES-KERNELWINDOWS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the
compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/KernelWindows.lean.
Source: [Harris, On the Use of Windows for Harmonic Analysis with the DFT, 1978](https://doi.org/10.1109/PROC.1978.10837), the
Hanning window. -/
namespace synth.KernelWindows

/-- The Hann window `away` taps from the middle of a kernel that reaches `half` taps each way.
# Examples
```osprey
print "${KernelWindows::hann (0.0, 32.0)} ${KernelWindows::hann (32.0, 32.0)}"
```
```output
1.0 0.0
```
-/
def hann (away half : Float) : Float := 0.5 + 0.5 * Float.cos (3.141592653589793 * away / half)

end synth.KernelWindows
