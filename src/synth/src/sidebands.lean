/-! Single-sideband shifting and tremolo [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates
the Osprey from it. Proofs: src/proofs/synth/exact/Sidebands.lean. Source: Weaver, "A Third Method of Generation and
Detection of Single-Sideband Signals", Proceedings of the IRE 44(12), 1956,
https://doi.org/10.1109/jrproc.1956.275061. -/
open Float (sin cos)

namespace synth.Sidebands

/-- A signal and its quarter-turned copy, turned by `angle`: every frequency moves by the angle's own.
# Examples
```osprey
print "${Sidebands::shifted (0.5, 0.25, 0.0)}"
```
```output
0.5
```
-/
def shifted (inPhase quarter angle : Float) : Float := inPhase * cos angle - quarter * sin angle

/-- The gain of a tremolo at `wave`, its LFO from -1 to 1: 1 at the crest, `1 - depth` at the trough.
# Examples
```osprey
print "${Sidebands::tremolo (0.5, 1.0)} ${Sidebands::tremolo (0.5, -1.0)}"
```
```output
1.0 0.5
```
-/
def tremolo (depth wave : Float) : Float := 1 - depth * 0.5 * (1 - wave)

end synth.Sidebands
