# src/proofs/ir: proofs about the machine code the compiler emits

The [DSP proofs](../synth/README.md) and [range guarantees](../guarantees/README.md) reason about Osprey source, but a
compiler bug could still emit code that does something else. This folder closes that gap for small, critical
functions, such as where the renderer splits a block for automation, OSC timestamps and grain capture limits, by
proving theorems about the LLVM IR the **released** compiler actually emits. ↑ [All proofs](../README.md)

```mermaid
flowchart LR
  drive["drive/"] -->|osprey --llvm| ll["LLVM IR"]
  ll -->|"MLIR + IR to Lean"| emitted["Emitted.lean"]
  emitted --> theorems["Emitted*.lean"]
  theorems -->|"kernel: gc, arc, wasm"| pass["PASS, no axioms"]
  ll -->|"flip one comparison"| mutant["mutant IR"] -->|theorem must fail| reject["REJECT"]
```

`EmittedSooner.lean` proves what the compiled `Renderer::sooner` answers for **every** input:

```lean
theorem every (soonest frame position : Int) : answer soonest frame position =
    some (.int (if intLt (asSigned 64 position) (asSigned 64 frame) &&
        intLt (asSigned 64 frame) (asSigned 64 soonest) then frame else soonest)) := by every_input
```

| File | Role |
| --- | --- |
| `drive/` | A program that calls every proved function, so the compiler emits it |
| `Emitted*.lean` | Theorems about one emitted function |
| `EveryInput.lean` | The `every_input` tactic: splits on each comparison the code makes, so every path closes by computation |

**Add a function:** call it from `drive/drive.ospml`, write `Emitted<Name>.lean`, and add a `verify_ir_function` line
with a mutation to [scripts/proof/ir-lean.sh](../../../scripts/proof/ir-lean.sh).

**Run:** `make _ir-lean-proofs` (needs elan, LLVM's MLIR tools, clang, node). Local only, not in CI.
**Spec:** [IR-LEAN](../../../docs/specs/synth/dsp.md#proofs-of-handwritten-osprey-bodies-synth-dsp-proofs-production)
· [Osprey's IR to Lean](https://www.ospreylang.dev/spec/irtolean/)
