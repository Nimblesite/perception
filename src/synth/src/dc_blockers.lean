/-! A filter that removes a constant offset [SYNTH-MODULES-DCBLOCKERS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the
code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/DcBlockers.lean.
Source: [Smith, DC Blocker](https://www.dsprelated.com/freebooks/filters/DC_Blocker.html). -/
namespace synth.DcBlockers

/-- One sample: `x[n] - x[n-1] + coefficient y[n-1]`.
# Examples
```osprey
print "${DcBlockers::blocked (1.0, 0.0, 0.0, 0.5)} ${DcBlockers::blocked (1.0, 1.0, 1.0, 0.5)}"
```
```output
1.0 0.5
```
-/
def blocked (input before output coefficient : Float) : Float := input - before + coefficient * output

end synth.DcBlockers
