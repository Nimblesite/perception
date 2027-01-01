# src/proofs: machine-checked claims about Perception's code

A test checks only the inputs someone picked. A proof covers every input. Each theorem here is replayed in
[Osprey's proof kernel](https://www.ospreylang.dev/docs/proofs/formal-verification/) with no axioms, and each suite
also breaks the code on purpose and requires the theorem to fail, which shows the proof depends on the code.

**What counts** ([the rules](../../docs/specs/synth/dsp.md#what-counts-as-a-proof-synth-dsp-proofs-rules)):

1. The definitions are the code, or generate it. A proof about a handmade model does not count: it is marked
   `EXPLANATORY ONLY`, with a note saying why it cannot generate the code.
2. The proof is directly on those definitions, for every input.
3. `mutantkit fake-check` says REAL, and `mutantkit run` covers the whole proof and test suite.
4. The statement comes from published research, cited beside the theorem.
5. The module's doc comment links the proof and the paper.
6. The proof matches the actual code, or says where and why it does not. Usually one of the two is wrong: fix it.

Each folder proves a different layer, from the math down to the machine code:

| Folder | Proves | Run | In CI |
| --- | --- | --- | --- |
| [synth/](synth/README.md) | The Osprey bodies of the production DSP and Studio math, in exact arithmetic where the module says so | `make _synth-proofs` | ✅ |
| [synth/exact/](synth/exact/) | The formulas in `src/synth/src/*.lean`, which the compiler generates the shipped Osprey from | `make _generated-proofs`, `make _proof-mutants` | ✅ proofs, mutants local |
| [guarantees/](guarantees/README.md) | Every integer range a synth or OSC function promises holds at every call | `make _guarantees` | ✅ |
| [ir/](ir/README.md) | The LLVM IR the released compiler emits for 18 functions gives the right answer for every input the function accepts | `make _ir-lean-proofs` | local only |

Proofs do not cover parsers fed hostile bytes. [src/studio/hunt](../studio/hunt/README.md) searches those for crashes.

**Spec:** [SYNTH-DSP-PROOFS](../../docs/specs/synth/dsp.md#mathematical-sources-and-proof-obligations-synth-dsp-proofs)
