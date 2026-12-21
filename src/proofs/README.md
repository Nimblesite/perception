# src/proofs: machine-checked claims about Perception's code

A test checks only the inputs someone picked. A proof covers every input. Each theorem here is replayed in
[Osprey's proof kernel](https://www.ospreylang.dev/docs/proofs/formal-verification/) with no axioms, and each suite
also breaks the code on purpose and requires the theorem to fail, which shows the proof depends on the code.

Each folder proves a different layer, from the math down to the machine code:

| Folder | Proves | Run | In CI |
| --- | --- | --- | --- |
| [synth/](synth/README.md) | The DSP math, and the Osprey bodies of the production FFT, spectral frames and waveshaper | `make _synth-proofs` | ✅ |
| [guarantees/](guarantees/README.md) | Every integer range a synth or OSC function promises holds at every call | `make _guarantees` | ✅ |
| [ir/](ir/README.md) | The LLVM IR the released compiler emits for 18 functions gives the right answer for every input | `make _ir-lean-proofs` | local only |

Proofs do not cover parsers fed hostile bytes. [src/studio/hunt](../studio/hunt/README.md) searches those for crashes.

**Spec:** [SYNTH-DSP-PROOFS](../../docs/specs/synth/dsp.md#mathematical-sources-and-proof-obligations-synth-dsp-proofs)
