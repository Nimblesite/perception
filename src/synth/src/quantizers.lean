/-! Uniform quantization [SYNTH-MODULES-QUANTIZERS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler
generates the Osprey from it.
Proofs: src/proofs/synth/exact/Quantizers.lean.
Source: [Widrow, Kollár and Liu, IEEE TIM 45(2), 1996](https://doi.org/10.1109/19.492748); [Wannamaker, Lipshitz, Vanderkooy and Wright, IEEE TSP 48(2), 2000](https://doi.org/10.1109/78.823976). -/
open Float (floor)

namespace synth.Quantizers

/-- `input` on a grid of `levels` steps for each unit, after `dither` in steps: the nearest step, halves upward.
# Examples
```osprey
print "${Quantizers::nearest (0.3, 4.0, 0.0)} ${Quantizers::nearest (0.4, 4.0, 0.0)}"
```
```output
0.25 0.5
```
-/
def nearest (input levels dither : Float) : Float := floor (input * levels + dither + 0.5) / levels

end synth.Quantizers
