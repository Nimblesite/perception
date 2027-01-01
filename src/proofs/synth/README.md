# src/proofs/synth: proofs of the DSP code

The function bodies of [src/synth](../../synth/README.md) and Studio's math are read from their source, turned into
Lean definitions and proved. ↑ [All proofs](../README.md)

| File | Role |
| --- | --- |
| `Synthesis.lean` | Algebra steps the production proofs use. Not results by themselves |
| `Explanatory.lean` | `EXPLANATORY ONLY`: handmade models, not compiled into any module. Each says where it differs from the code, which is wrong, and why it cannot generate the code |
| `Production*.lean.in` | Theorem templates about production functions |
| `reflect/` | A Rust tool that parses the Osprey source and writes its function bodies into the templates as Lean definitions |

| `exact/` | Theorems about formula files that [generate the Osprey](../../../docs/specs/synth/dsp.md#formulas-written-in-lean-that-generate-the-osprey-synth-dsp-proofs-generated), the arithmetic they rest on, and the judge that refuses fakes. **New proofs go here** |

Because `reflect/` reads the real source, editing `ffts.ospml` changes what the theorems are about.
[scripts/proof/production-fft.sh](../../../scripts/proof/production-fft.sh) mutates the source about 119 ways, and every
mutation must break a theorem.

**Run:** `make _synth-proofs` and `make _generated-proofs` (need elan, cargo, node; both run in CI), and `make _proof-mutants` (needs mutantkit).
**Spec:** [SYNTH-DSP-PROOFS](../../../docs/specs/synth/dsp.md#mathematical-sources-and-proof-obligations-synth-dsp-proofs)
· Next layer down: [range guarantees](../guarantees/README.md) · [emitted IR](../ir/README.md)
