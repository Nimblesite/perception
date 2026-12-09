# Live playback starvation: profile and causes [DAW-TRANSPORT-LIVE-SPEED]

**Symptom:** Play sounds for a few seconds, then nothing is heard, while the playhead keeps moving.

**Verdict:** the device is starved. The renderer makes Master more slowly than real time from about bar 9 of
the reference song (`codex-version`, "Broken Circuitry: Reassembly", 17 tracks, 97.5 bpm). Most of the
renderer's CPU goes to Osprey's ARC runtime, not to DSP.

## Causes ruled out

| Suspect | Evidence | Result |
|---|---|---|
| Renderer emits silence after bar 1 | Live stream (`daw … live`) decoded packet by packet: Master RMS 0.05–0.17 in every bar 1–16, 0.13–0.60 to bar 40 | ❌ ruled out |
| Playhead runs on a free clock | `heardTimeClamped` (`make _synth-proofs`, no axioms, mutation-rejected): heard seconds are clamped to `[returned / rate, accepted / rate]`; the playhead only moves when the device returns frames | ❌ ruled out |
| Stream stops early (Loop / pass logic) | Headless live run of the whole window delivered every block to the end and rang out | ❌ ruled out |
| Pipe / `input()` handshake | Same window: file stdin 11.7 s, pipe stdin 12.3 s, offline render (no handshake) 12.8 s | ❌ not the bottleneck |
| `listAppend` quadratic | Accumulator loop of 2k–32k floats: linear | ❌ ruled out |

## Cause confirmed: the device runs empty

- The user's own run (`~/Library/Application Support/Perception Studio/codex-version/live/played.json`) shows
  `emptyCallbacks: 226` after 258,720 frames (5.4 s). An earlier run shows 1,714 empty callbacks in about 20 s.
- The device adapter (`src/toolchain/hosts/synth_vst/audio_device.cpp`) queues at most 960 frames (20 ms).
  The renderer sends one packet per receipt. Any block that takes longer than real time drains the queue.

### Real-time factor per bar (instant acks, no device; HEAD 716f81e build)

In this table, 1.0 means real time and below 1.0 means starvation.

| Bars | Real-time factor |
|---|---|
| 1–8 | 0.64–1.80 |
| 9–16 | 0.52–1.02 |
| 17–24 | 0.32–0.61 |
| 25–37 | 0.30–0.84 |
| 38–40 | 1.47–1.71 |

The whole song took 159 s of wall time for 100.8 s of audio (0.63×). The spec's target is ≥ 1.5× on one
performance core.

## Profile: where the renderer's time goes

The profile is a macOS `sample` of the live renderer over bars 21–24, 15 s at 1 ms.

- Busy main-thread samples: **2,574**. In Osprey's ARC/allocation/list runtime: **2,042 (79%)**:
  `arc_release_zero_locked`, `tracked_drop`, `osp_retain`, `arc_drop_child`, `osprey_list_get`,
  `osprey_list_builder_push_of`, `push_tail`, `osp_alloc_tagged_noinit`, `osprey_list_append_of`.
- DSP proper is a minority. The largest kernel is `BlockInstrumentKernels::waveguideBlock`, with 459 inclusive samples.
- Engine-level hotspots found by PerceptionAntigravity2:
  - `GraphClips::advanceDelayChannels` copies every delay line with `drop` + `concat`, about 24k samples per block. On the codex song this is about 28%.
  - `Graphs::prepare` and `GrainGraph::compatible` run on every block. On airlock and phosphor this is about 50%.
  - `PcmWords::le32` hex encoding goes through `vsnprintf`.

## Osprey codegen defect: a record update never reuses the dying record, and never moves its fields out

This is a minimal repro of the pattern every kernel uses: per-sample state in a record, with output appended to a field.

```osprey
type Held =
    y : float
    out : List<float>

step (h, x) =
    y = h.y + 0.01 * (x - h.y)
    h(y = y, out = listAppend h.out y)
```

The repro runs 4.8 M samples in blocks of 160 with `osprey 0.38.0 --memory=arc` on an Apple M4 Max:

| Variant | User time | Per sample |
|---|---|---|
| Record state (above) | 0.15 s | ~31 ns |
| Same `listAppend` on a bare accumulator | 0.04 s | ~8 ns |

The cost per sample is flat for blocks of 160, 1,280, 10,240 and 81,920, so this is a constant-factor cost, not a quadratic one.
Sampling the repro puts 45% of its time in `tracked_drop`/`arc_release_zero_locked`/`arc_drop_child` and 39% in
`osprey_list_append_of` (path copy plus `osp_retain_body`).

The emitted IR (`osprey quad.ospml --memory=arc --llvm`) shows why. In each iteration of the loop:

```llvm
  %r31 = call i8* @osp_alloc_tagged_noinit(i64 %r30, i64 1025)      ; NEW record every sample
  ...
  %r36 = getelementptr { i64, double, i8* }, { i64, double, i8* }* %r35, i32 0, i32 2
  %r37 = load i8*, i8** %r36                                         ; old record's list, NOT moved out
  %r39 = call i8* @osprey_list_append_of(i8* %r37, i64 %r38, i32 0)  ; list still shared -> path copy
  ...
  %r43 = load i8*, i8** %arc.s2
  call void @osp_release(i8* %r43)                                   ; old record (unique) freed only now
```

- The old record `%r18` is uniquely owned and dies in the same iteration, but a fresh record is allocated
  instead of reusing it in place.
- `h.out` is loaded without taking ownership, so the list still has two owners when it is appended to.
  The append path-copies, and freeing the old record then recursively drops the old list version.

The fix belongs in Osprey: field moves on last use, plus reuse of a dying unique record. It is reported
upstream with this IR as [Nimblesite/osprey#508](https://github.com/Nimblesite/osprey/issues/508).

## Fixed in this repo: the output check allocated per sample (df85f2e)

With the team's other fixes applied, a fresh profile of bars 21–24 put `RenderInputs::checkRange` at **1,334 of about
3,000 busy samples (44%)**. It validated every rendered sample through `Outcomes::carried`, which costs a `Success`
and a closure per sample. It is now one allocation-free boolean scan. The root cause is in the compiler: a lambda passed to an inlined `Result` bind is heap-allocated and called indirectly for each element, 17× slower than direct recursion. It is reported as [Nimblesite/osprey#512](https://github.com/Nimblesite/osprey/issues/512). On the dense window the renderer's CPU time
fell from 9.4 s to 6.3 s (−33%) and wall time from 14.5 s to 8.1 s, for 12.1 s of audio. Master is byte-identical
(SHA-256 `b43cb85c…` before and after). The semantics were checked on seven inputs: finite, NaN, over 1e6,
a partial count, an empty list, 65,536 samples, and a count past the end.

## After the fixes: every bar faster than real time

The measurement used the working tree at 71919f6 + df85f2e: the same song, instant acks, a timing-only consumer, load average 20–22.

| Bars | Real-time factor |
|---|---|
| 1–8 | 1.63–8.29 |
| 9–16 | 1.27–3.50 |
| 17–24 | 1.55–2.00 |
| 25–37 | 1.73–2.70 |
| 38–40 | 4.59–5.27 |

The whole song took 44.5 s of wall time for 100.7 s of audio (2.26×, up from 0.63×), and no bar fell below real time.
Bar 9, at 1.27×, is still under the spec's 1.5× headroom target ([DAW-TRANSPORT-LIVE-SPEED]); osprey#508 is the next large win.

## Extended Play capture on the installed Studio (2026-12-09 20:17)

An extended variant of the nine-bar harness pressed Play in the installed Perception Studio, built from sources identical to HEAD in `render_inputs`,
`graph_clips`, `modal_banks` and `stream`. It captured the Master PCM the macOS device actually played
(`Live-Master.wav`) and played the saved song from its saved beat to the end.

- 4,481,289 frames returned by the device (93.4 s, 37.9 bars), with `emptyCallbacks: 0` in every receipt.
- Every bar has non-zero RMS on both channels; the quietest bar-channel is 0.034 and the loudest bar 0.59.
- No silent run (|x| < 1e-4) in bars 2–37. Bar 1 opens with 656 ms of rest, which is the score's own entry.

The gate is `92c2361`/`fdfec70`: nine bars, both channels, RMS > 0.001 per sixteenth note, zero empty callbacks. It was
red at the local baseline with 2,542 underruns. The unchanged nine-bar test passed locally on stock and saved projects.

## Machine load is a second, compounding cause

While these runs were measured, the load average was 63–83 on 14 cores, from other agents' builds and LSP
benchmarks (one `deslop-lsp` used 726% CPU). A renderer that needs a full core then gets about 14–20% of one.
Studio does not raise the renderer's priority. A song that is barely real time on an idle machine goes
silent on a busy one.

## Reproduce

```sh
make _daw-renderer
S=$(mktemp -d); cp "<song>/live/project.json" $S/user.json
printf '1\n' > $S/controls; printf '1\n0\n' > $S/controls.1; printf 'once\n' > $S/controls.loop
yes next | head -200000 > $S/nexts.txt
target/daw/daw $S/user.json $S 0 164 live $S/controls < $S/nexts.txt | <per-bar timer>
```

## Osprey issues filed from this investigation

All of these are critical, and every one carries IR evidence:

- [#507](https://github.com/Nimblesite/osprey/issues/507): self-tail recursion in the checked stereo packet loop grows the native stack (Codex8).
- [#508](https://github.com/Nimblesite/osprey/issues/508): a record update allocates a new record per iteration and never moves fields out of the dying record, 4× slower (Claude1).
- [#509](https://github.com/Nimblesite/osprey/issues/509): module-scoped constant lists and records are reallocated on every call (Antigravity2).
- [#510](https://github.com/Nimblesite/osprey/issues/510): string interpolation calls `vsnprintf` twice (Antigravity2).
- [#511](https://github.com/Nimblesite/osprey/issues/511): expose the O(1) `osprey_list_drop`, 175× faster on delay lines (Antigravity2).
- [#512](https://github.com/Nimblesite/osprey/issues/512): a lambda in a `Result` bind is heap-allocated and called indirectly per element, 17× slower (Claude1).

Osprey is not fast enough yet. The renderer reaches 2.26× real time only because we wrote around these defects by hand,
and 79% of its CPU was in ARC/allocation runtime calls. Each of these issues, once fixed upstream, should give the
whole engine headroom with no change to Perception's code.
