/-! What a string or tube loses on each trip [SYNTH-MODULES-LOOPLOSSES] [SYNTH-DSP-PROOFS-GENERATED]. This file is the
code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/LoopLosses.lean.
Source: [Smith, One-Zero Loss Filter](https://www.dsprelated.com/freebooks/pasp/One_Zero_Loss_Filter.html). -/
namespace synth.LoopLosses

/-- How much of the last sample is blended in: brightness 1 blends none, brightness 0 averages the two.
# Examples
```osprey
print "${LoopLosses::smoothing 1.0} ${LoopLosses::smoothing 0.0}"
```
```output
0.0 0.5
```
-/
def smoothing (brightness : Float) : Float := 0.5 * (1 - brightness)

/-- One sample through the loss filter: `gain ((1 - s) x[n] + s x[n-1])`.
# Examples
```osprey
print "${LoopLosses::lost (1.0, 0.0, 0.5, 0.5)}"
```
```output
0.25
```
-/
def lost (current previous gain s : Float) : Float := gain * ((1 - s) * current + s * previous)

end synth.LoopLosses
