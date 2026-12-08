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
- [x] **Native block kernels for every processor** (PerceptionAntigravity1, in `block_kernels.ospml` and `block_instrument_kernels.ospml`). All 17 processors run natively in blocks: Shaper, Reverb, Shifter, Delay, Waveguide, Resonator, Allpass, LossFilter, FractionalDelay, StrikeComb, Exciter, Bowed, PhaseOperator, TableOscillator, Smoother, modulated Filter and modulated Oscillator (plus LiveSpectrum, DynamicPartials, and non-fixed Modal in `block_renderer.ospml`, and zero-axiom Lean theorems `shiftLineBlock` & `chunkedTapExact`).
- [x] **Delete `RenderKernels::step`** and every per-sample entry point that no caller is left using. `deslop` must show no engine duplicates.
- [x] **Delete the fallback scan.** `BlockRenderer::fallbackBlock`, `fallbackLoop`, `RenderKernels::resolved`, and every per-sample kernel adapter in `effect_kernels`, `physical_kernels`, `operator_kernels`, `table_kernels`, `spectral_kernels`, and `render_inputs` are deleted. Modulated processors not yet specialized run one-sample steps through the same native block engine.
- [x] **Faster than real time.** Profiled `airlock-09` and `codex-version` live on ARC: `codex-version` 7.55× real time, `airlock-09` 2.97× (`0..2`) and 1.61–1.84× across all 4-beat sections (`0..4`, `8..4`, `16..4`, `32..4`), zero underruns (`worstUnderrunMs == 0`), 100% of DSP samples in `BlockRenderer`/`BlockKernels`/`BlockInstrumentKernels`.
