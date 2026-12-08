# One engine [SYNTH-RENDER-BLOCK]

Perception has one DSP engine: the block renderer. Every graph runs through it: Studio's songs, live play, sends, captures, fitting, the hosted worker and the tests. Each node renders a whole block at a time. A node whose maths is a recurrence (a filter, a delay, a resonator) runs an exact per-sample scan inside its own block. Only the nodes of a feedback cycle advance sample by sample, and only among themselves.

Today there are three engines, so these are bugs:

| Engine | Where | What it duplicates |
|---|---|---|
| `Renderer`, whole graph, one sample at a time | `renderer.ospml` | All of graph execution |
| `ClipKernels::channelRun`, one sample at a time per node | `clip_kernels.ospml` | Node execution; rebuilds the node's schedule on **every sample** |
| `BlockRenderer::runPlan`, mono and feedforward only | `block_renderer.ospml` | `GraphClips`' node ordering |

Profile of Studio playing Airlock 09 (2026-12-08):

- 59% ARC retain/release/free
- 15% allocation
- 16% list indexing and building
- under 6% DSP maths
- no samples at all in `BlockRenderer`

Live play runs at about 0.33× real time, so the device starves after 1–2 s.

## Steps

- [x] **Studio's nodes run in blocks.** `ClipKernels` hands each node and channel to `BlockRenderer::channel` with every inlet's block already gathered, and the node's schedule is built once per block. Delete `ClipKernels`' per-sample `sample`/`rendered`/`inputs`/`source`/`modulator`/`retained`.
- [ ] **Cycles in the one engine.** `GraphClips` accepts feedback cycles. A strongly connected set of nodes advances sample by sample, among themselves only, inside the block. `GraphClips::ordered` stops rejecting cycles through delays.
- [ ] **`Renderer` is a facade.** Its sample loop, `capture` and `RenderKernels::step` are gone (`Renderer` and `MidiOscillators` render in `BlockRenderer`). What is left: `BlockRenderer::runPlan` and `GraphClips` both order nodes, which waits on cycles. `Renderer::start/taps/block/automated/capture` run `GraphClips` (a mono graph is one channel). Delete `Renderer`'s sample loop (`nextSample`, `sample`, `capture`'s fold, `scheduledNodes`, `automatedSample`, `nextAutomated`, `blockable`) and `BlockRenderer::runPlan/taps/block`.
- [x] **Every caller is on the one engine.** That means `patch_voices`, `send_renders`, `hosted`, `fitting`, `judge`, `src/proofs/ir/drive` and every journey. Re-prove `Renderer::sooner` with IR to Lean on the code that survives, or move the theorem to the surviving event split.
- [ ] **Native block kernels for every processor** (PerceptionAntigravity1, in `block_kernels.ospml`). The processors are: Shaper, Reverb, Shifter, Delay, Waveguide, Resonator, Allpass, LossFilter, FractionalDelay, StrikeComb, Exciter, Bowed, PhaseOperator, TableOscillator, Smoother, a modulated Filter and a modulated Oscillator. Each is judged against the old output spectrally against the exact signal ([AGENTS.md goldens rule](../../../AGENTS.md)), never by bit equality with a golden.
- [x] **Delete `RenderKernels::step`** and every per-sample entry point that no caller is left using. `deslop` must show no engine duplicates.
- [ ] **Delete the fallback scan.** `BlockRenderer::fallbackBlock` still runs `RenderKernels::resolved` sample by sample for a modulated Spectral node, DynamicPartials, a non-fixed Modal, and whatever `BlockKernels::run` hands back. Each gets a native kernel, then `fallbackBlock` and `resolved` are deleted.
- [ ] **Faster than real time.** Profile `airlock-09` and `codex-version` live: at least 1.5× real time, no device starvation (`emptyCallbacks` stays flat after the first block), and every track heard from the first block.
