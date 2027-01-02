/-! One-pole movement toward a target [SYNTH-MODULES-GLIDES] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the
compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/Glides.lean.
Source: [Giannoulis, Massberg and Reiss, JAES 60(6), eqs. (16)–(17), 2012](https://aes.org/publications/elibrary-page/?id=16354). -/
namespace synth.Glides

/-- One step from `held` toward `target`, keeping the share `keep` of the distance: 0 arrives at once, 1 never moves.
# Examples
```osprey
print "${Glides::toward (1.0, 0.0, 0.75)} ${Glides::toward (1.0, 0.0, 0.0)}"
```
```output
0.75 0.0
```
-/
def toward (held target keep : Float) : Float := keep * held + (1 - keep) * target

/-- One step of a level that rises at one speed and falls at another.
# Examples
```osprey
print "${Glides::followed (0.0, 1.0, 0.25, 0.75)} ${Glides::followed (1.0, 0.0, 0.25, 0.75)}"
```
```output
0.75 0.75
```
-/
def followed (held target attack release : Float) : Float :=
  if target > held then toward held target attack else toward held target release

end synth.Glides
