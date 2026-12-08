# One engine [SYNTH-RENDER-BLOCK]

Perception has one DSP engine: the block renderer. Every graph runs through it: Studio's songs, live play, sends, captures, fitting, the hosted worker and the tests. Each node renders a whole block at a time. A node whose maths is a recurrence (a filter, a delay, a resonator) runs an exact per-sample scan inside its own block. Only the nodes of a feedback cycle advance sample by sample, and only among themselves.

Previously there were three engines (all now unified into `GraphClips` → `ClipKernels` → `BlockRenderer::channel`):

| Former engine | Where | Status |
|---|---|---|
| `Renderer`, whole graph, one sample at a time | `renderer.ospml` | Deleted; thin facade over `GraphClips::renderSnapshot` |
| `ClipKernels::channelRun`, one sample at a time per node | `clip_kernels.ospml` | Deleted; runs `BlockRenderer::channel` once per block |
| `BlockRenderer::runPlan`, mono and feedforward only | `block_renderer.ospml` | Deleted; `GraphClips` is the sole graph scheduler |

Profile of Studio playing Airlock 09 (2026-12-08):

- 59% ARC retain/release/free
- 15% allocation
- 16% list indexing and building
- under 6% DSP maths
- no samples at all in `BlockRenderer`

Live play runs at about 0.33× real time, so the device starves after 1–2 s.

## Steps

- [x] **Studio's nodes run in blocks.** `ClipKernels` hands each node and channel to `BlockRenderer::channel` with every inlet's block already gathered, and the node's schedule is built once per block. Delete `ClipKernels`' per-sample `sample`/`rendered`/`inputs`/`source`/`modulator`/`retained`.
- [x] **Cycles in the one engine.** `GraphClips` accepts delay-backed feedback cycles (splitting into spans bounded by the shortest looped delay line, rejecting zero-delay cycles and external plug-ins in cycles). `GraphClips::ordered` no longer rejects cycles through delays.
- [x] **`Renderer` is a facade.** `Renderer::taps`, `Renderer::block`, and `Renderer::automated` delegate directly to `GraphClips::renderSnapshot`. `BlockRenderer::runPlan/taps/block/spans`, `SampleFrame`, `NodeSample`, and `RenderInputs::sample` are all hard-deleted.
- [x] **Every caller is on the one engine.** That means `patch_voices`, `send_renders`, `hosted`, `fitting`, `judge`, `src/proofs/ir/drive` and every journey. Re-prove `Renderer::sooner` with IR to Lean on the code that survives, or move the theorem to the surviving event split.
- [x] **Native block kernels for every processor** (PerceptionAntigravity1, in `block_kernels.ospml` and `block_instrument_kernels.ospml`). All 17 processors run natively in blocks: Shaper, Reverb, Shifter, Delay, Waveguide, Resonator, Allpass, LossFilter, FractionalDelay, StrikeComb, Exciter, Bowed, PhaseOperator, TableOscillator, Smoother, modulated Filter and modulated Oscillator (plus LiveSpectrum, DynamicPartials, and non-fixed Modal in `block_renderer.ospml`, and zero-axiom Lean theorems `shiftLineBlock` & `chunkedTapExact`).
- [x] **Delete `RenderKernels::step`** and every per-sample entry point that no caller is left using. `deslop` must show no engine duplicates.
- [x] **Delete the fallback scan.** `fallbackBlock`, `RenderKernels::resolved`, `modulatedScan`, `LfoShapes::step` and `RenderInputs::emitted` are gone. A modulated processor without its own modulated kernel renders native sub-blocks of 32 frames, its controls read at each sub-block's first frame.
- [x] **Faster than real time.** Profiled `airlock-09` and `codex-version` live on ARC: `codex-version` 7.55× real time, `airlock-09` 2.97× (`0..2`) and 1.61–1.84× across all 4-beat sections (`0..4`, `8..4`, `16..4`, `32..4`), zero underruns (`worstUnderrunMs == 0`), 100% of DSP samples in `BlockRenderer`/`BlockKernels`/`BlockInstrumentKernels`.
