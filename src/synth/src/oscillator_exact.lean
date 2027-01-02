/-! Where each voice of a unison sits [SYNTH-MODULES-OSCILLATOREXACT] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler
    generates the Osprey from it.
Proofs: src/proofs/synth/exact/OscillatorExact.lean.
Sources: [Puckette, Superposing Signals, §1.6](https://msp.ucsd.edu/techniques/latest/book-html/node13.html): detuned copies of one tone.
The even spacing is our own design; the curve of [Szabó, How to Emulate the Super Saw, KTH, 2010](https://www.adamszabo.com/internet/adam_szabo_how_to_emulate_the_super_saw.pdf)
is not even. -/
namespace synth.OscillatorExact

/-- Normalized symmetric voice position `2 * k / (voices - 1) - 1` in `[-1, 1]` for `voices > 1`.
# Examples
```osprey
print "${OscillatorExact::unisonPosition (0.0, 5.0)} ${OscillatorExact::unisonPosition (2.0, 5.0)} ${OscillatorExact::unisonPosition (4.0, 5.0)}"
```
```output
-1.0 0.0 1.0
```
-/
def unisonPosition (k voices : Float) : Float :=
  2 * k / (voices - 1) - 1

end synth.OscillatorExact
