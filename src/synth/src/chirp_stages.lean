/-! One stage of a spring's all-pass chirp and Schroeder all-pass section [SYNTH-MODULES-CHIRPSTAGES]
[SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/ChirpStages.lean.
Sources: [Regalia, Mitra and Vaidyanathan, Proc. IEEE 76(1), 1988](https://doi.org/10.1109/5.3286);
[Schroeder and Logan, IRE Trans. Audio 9(6), 1961](https://doi.org/10.1109/tau.1961.1166351). -/
namespace synth.ChirpStages

/-- The stage's output, from its input and the one value it holds.
# Examples
```osprey
print "${ChirpStages::passed (0.5, 1.0, 0.25)}"
```
```output
-0.25
```
-/
def passed (coeff input held : Float) : Float := held - coeff * input

/-- What the stage holds next.
# Examples
```osprey
print "${ChirpStages::kept (0.5, 1.0, -0.25)}"
```
```output
0.875
```
-/
def kept (coeff input output : Float) : Float := input + coeff * output

end synth.ChirpStages
