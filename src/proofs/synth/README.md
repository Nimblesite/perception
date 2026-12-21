# src/proofs/synth: proofs of the DSP math and the code that implements it

Perception's DSP claims (overlap-add sums back to the input, the radix-2 FFT split is exact, an allpass keeps
magnitude) are proved here in Lean, and then proved again against the Osprey code in [src/synth](../../synth/README.md)
that ships. ↑ [All proofs](../README.md)

| File | Role |
| --- | --- |
| `Synthesis.lean` | Hand-written theorems about the textbook math, each citing its source |
| `Production*.lean.in` | Theorem templates about production functions |
| `reflect/` | A Rust tool that parses the Osprey source and writes its function bodies into the templates as Lean definitions |

Because `reflect/` reads the real source, editing `ffts.ospml` changes what the theorems are about.
[scripts/proof/production-fft.sh](../../../scripts/proof/production-fft.sh) mutates the source 130 ways, and every
mutation must break a theorem.

```lean
theorem weightedOverlapAdd ... (normalized : total add zero id gains = one) :
    total add zero (mul sample) gains = sample
```

**Run:** `make _synth-proofs` (needs elan, cargo, node). Runs in CI.
**Spec:** [SYNTH-DSP-PROOFS](../../../docs/specs/synth/dsp.md#mathematical-sources-and-proof-obligations-synth-dsp-proofs)
· Next layer down: [range guarantees](../guarantees/README.md) · [emitted IR](../ir/README.md)
