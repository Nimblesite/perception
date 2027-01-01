/-! One-pole stages of a four-pole ladder solved without a delay in its loop [SYNTH-DSP-PROOFS-GENERATED]. This file is
the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/LadderStages.lean. Source: Zavalishin, The Art of VA Filter Design, revision 2.1.2, 2020. -/
namespace synth.LadderStages

/-- The share of a stage's input that reaches its output within the sample, for the integrator gain `warped`.
# Examples
```osprey
print "${LadderStages::share 1.0} ${LadderStages::share 0.0}"
```
```output
0.5 0.0
```
-/
def share (warped : Float) : Float := warped / (1 + warped)

/-- One stage's output from its input and what its integrator holds.
# Examples
```osprey
print "${LadderStages::passed (1.0, 0.0, 0.5)} ${LadderStages::passed (0.25, 0.25, 0.5)}"
```
```output
0.5 0.25
```
-/
def passed (input held part : Float) : Float := (input - held) * part + held

/-- What the integrator holds next.
# Examples
```osprey
print "${LadderStages::stored (0.5, 0.0)}"
```
```output
1.0
```
-/
def stored (output held : Float) : Float := 2 * output - held

/-- What the fourth stage gives out for a silent first stage: the four integrators' own share of the loop.
# Examples
```osprey
print "${LadderStages::echo (1.0, 1.0, 1.0, 1.0, 0.5)}"
```
```output
0.9375
```
-/
def echo (first second third fourth part : Float) : Float :=
  (1 - part) * (part * (part * (part * first + second) + third) + fourth)

/-- The first stage's input, once the feedback it causes in the same sample is taken off.
# Examples
```osprey
print "${LadderStages::entering (1.0, 0.0, 0.0, 0.5)} ${LadderStages::entering (1.0, 0.0, 16.0, 0.5)}"
```
```output
1.0 0.5
```
-/
def entering (driven feedback resonance part : Float) : Float :=
  (driven - resonance * feedback) / (1 + resonance * (part * part * (part * part)))

end synth.LadderStages
