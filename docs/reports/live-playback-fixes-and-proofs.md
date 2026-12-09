# Live playback throughput fixes, Osprey IR evidence, and formal dropout-elimination proofs

[DAW-TRANSPORT-LIVE] [DAW-TRANSPORT-LIVE-SPEED] [SYNTH-RENDER-BLOCK] [SYNTH-DSP-PROOFS]

This report records the profiling before/after measurements, upstream Osprey 0.38.0 LLVM IR defects, and zero-axiom formal proofs produced while fixing the live playback audio dropout (companion to [live-master-playback.md](live-master-playback.md) and [live-playback-starvation.md](live-playback-starvation.md)).

## 1. Before / after 8-bar live streaming throughput (32 beats, 48 kHz stereo)

Measured with `daw <song> <dir> 0 32 live <controls>` under shared-CPU load on macOS arm64 (higher `xRT` is faster; `>= 1.00xRT` is real time; spec target is `>= 1.50xRT`):

| Song | Tracks | Before (ARC, 160f) | After (ARC, 2048f) | After (GC, 2048f) | ARC speedup |
|---|---:|---:|---:|---:|---:|
| `codex-version.json` | 17 | 0.88xRT (Bar 1: 1.78x slow) | **1.98xRT** (every bar 0.34–0.88x) | **3.85xRT** (every bar 0.15–0.40x) | **2.25×** |
| `phosphor-drift.json` | 14 | 0.30xRT (Bar 2: 3.48x slow) | **2.12xRT** (every bar 0.33–0.63x) | **2.14xRT** (every bar 0.37–0.56x) | **7.0×** |
| `silt-relay.json` | 19 | 0.42xRT (Bar 1: 3.02x slow) | **3.54xRT** (every bar 0.11–0.51x) | **3.95xRT** (every bar 0.13–0.44x) | **8.4×** |
| `airlock-09.json` | 8 | 0.20xRT (Bar 2: 8.44x slow) | 0.46xRT (Bar 1: 1.10x) | 0.55xRT (Bar 1: 0.67x) | **2.3×** |

Real FerroUI Studio + macOS AudioQueue 9-bar verification (`make _daw-master-test`, reported in [live-master-playback.md](live-master-playback.md)):
- **Before:** `2,542` empty callbacks (queue starvation causing silent playback while playhead kept moving).
- **After:** `1,293,093` frames, **`0` empty callbacks**, minimum sixteenth-note RMS `0.005316` across both channels for all 9 bars.

## 2. Root-cause bottlenecks fixed in Perception

1. **O(1) delay-line shifts (`src/synth/src/sequences.ospml`, `src/synth/src/graph_clips.ospml`):**
   - `GraphClips::advanceDelayChannels` consumed **28.3% of total CPU** (2,808 / 9,928 samples) on `codex-version.json` by copying 24,000-sample delay lines via O(N) `Sequences::slice` + `listConcat` on every block.
   - Lowering `Sequences::drop` through pattern-match spread (`[_, ..., ...rest]` -> runtime `osprey_list_drop`) + `Sequences::joined` benchmarked **175× faster** (`4 µs` vs `700 µs` per shift) and **39% lower peak RSS** (`33.5 MB` vs `54.6 MB`) over 10,000 shifts on 24,000 floats.
2. **Eliminated redundant per-block graph & sample validation (`src/synth/src/graph_clips.ospml`, `src/studio/src/send_renders.ospml`):**
   - `SendRenders::block` previously called `GraphClips::next`, re-running `Graphs::prepare` (`SampleResources::prepare` over 100k+ samples) and `GrainGraph::compatible` (`structuralEquals` over 100k+ samples) on every block (**~50% of CPU** on `airlock-09` and `phosphor-drift`).
   - Added `GraphClips::nextPrepared` reusing the already-prepared `PreparedGraph`, plus 2048-frame chunks and flat-sustain / mono shaping fast paths in `SendRenders`.
3. **Flat iterative zero-`vsnprintf` WAV hex encoder (`src/synth/src/pcm_words.ospml`, `src/synth/src/wave_files.ospml`):**
   - `PcmWords::le32` string interpolation spent **94% of WAV encoding CPU** (454 / 484 samples) in C `_vsnprintf`.
   - Replaced with `WaveFiles::stereoFloat` using a once-per-block 256-entry `PcmWords::byteTable ()` and flat iterative `toList (map (range ...))` -> single `join`.
   - Benchmarked 500 × 2,048 stereo frames (21.33 s audio, 16.38 MB hex): **0.32 s ARC (66.7× RT)**, **0.25 s GC (85.3× RT)**, zero stack growth.
4. **Mix/playback per-block fast paths (`src/studio/src/playback.ospml`, `arrangements.ospml`, `bus_mix.ospml`, `clip_kernels.ospml`):**
   - `Playback::stepUnchanged` skips 17× per-block `structuralEquals` when live controls did not change.
   - `Arrangements` skips silent tracks while preserving sidechain keys and zero-copies single-note lanes.
   - `BusMix` precomputes the three EQ `exp()` gains once per block instead of 3× per sample per channel.
   - `ClipKernels::downmixPairs` and `stereoScale` replace recursive `listPrepend` and nested `mapList`/`flattened`.

Remaining hotspot in `airlock-09.json` (0.46x ARC): `GraphClips::copied` (`routing`/`joined`, 1,274 / 4,051 samples), `BlockInstrumentKernels::reverbLoop` (644 samples), and `PatchVoices::sampled` WAV disk reloads on note onset (403 samples).

## 3. Upstream Osprey 0.38.0 codegen issues filed (with emitted LLVM IR)

| Issue | Codegen defect | Profile / benchmark proof |
|---|---|---|
| [Nimblesite/osprey#507](https://github.com/Nimblesite/osprey/issues/507) | Self-tail recursion accumulating lists does not TCO (grows native stack, exits 71) | 509-frame `encodeStereoLoop` stack; exits 71 at 131,072 frames |
| [Nimblesite/osprey#508](https://github.com/Nimblesite/osprey/issues/508) | ARC record update allocates a new record per sample and never moves dying fields out | 79% of renderer CPU in ARC runtime; 4× slower than bare accumulator |
| [Nimblesite/osprey#509](https://github.com/Nimblesite/osprey/issues/509) | Module-scoped constant lists/records are re-allocated on the heap on every call instead of hoisted to `@osp.g.*` globals like top-level bindings | IR shows 65-line heap `osp_alloc` + `osprey_list_builder_push_borrowed` loop + `osp_release` per call vs 1 `load @osp.g.topTable`; 112/122 samples when table was module-scoped |
| [Nimblesite/osprey#510](https://github.com/Nimblesite/osprey/issues/510) | String interpolation `"${a}${b}"` of known `string` values emits two C `vsnprintf` calls (`@osp_format_size` + `@osp_format_into`) | 454 / 484 samples (94% of `WaveFiles::interleaved`) in `_vsnprintf` |
| [Nimblesite/osprey#511](https://github.com/Nimblesite/osprey/issues/511) | Runtime already implements O(1) `@osprey_list_drop`, but stdlib exposes no `listDrop`/`listTake`/`listSlice` | 175× speedup (`4 µs` vs `700 µs`) and 39% lower RSS on 24,000-float delay lines |

### Upstream `Nimblesite/osprey-native` FerroUI host issues filed

| Issue | Host defect | Evidence |
|---|---|---|
| [Nimblesite/osprey-native#44](https://github.com/Nimblesite/osprey-native/issues/44) | `ui::Run` lacks interactive/audio QoS scheduling policy and kills long-lived streaming processes when stderr exceeds `outputLimit` | Needed `/usr/sbin/taskpolicy -a -l 0 -t 0` (`e4706fa`) + `2>device.err` shell wrapper to eliminate 145–2,542 underruns on macOS |
| [Nimblesite/osprey-native#45](https://github.com/Nimblesite/osprey-native/issues/45) | FerroUI host lacks native binary PCM audio output & clock telemetry | Forced hex WAV over stdout (6.4% CPU), `/bin/sh` FIFO handshake (11.0% wall time), `played.json` frame polling, and legacy C++ worker |

## 4. Formal verification eliminating non-throughput dropout causes

Seven new zero-axiom theorems derived directly from production `src/studio/src/arrange_math.ospml` and `src/studio/src/timeline_geometry.ospml` were added to `src/proofs/synth/ProductionControl.lean.in` (and `scripts/proof/production-fft.sh`), replayed in Osprey's proof kernel on **GC, ARC, and Wasm32** with `axioms: none`, each guarded by a source-mutation rejection test:

| Theorem | Production code proved | Dropout cause formally eliminated |
|---|---|---|
| `eqFlatUnity` | `ArrangeMath::banded` | Bus 3-band EQ silently zeroing or attenuating Master at 0 dB |
| `onePoleEquilibrium` | `ArrangeMath::onePole` | Bus EQ one-pole filter diverging at DC steady state or zero pole |
| `balanceCentreUnity` | `ArrangeMath::balanceLeft`, `balanceRight`, `bused` | Centre-pan muting stereo tracks; validates zero-gain busing fast path |
| `excerptShiftInvariant` | `ArrangeMath::inWindow`, `shifted` | Excerpt slicing dropping notes after bar 1 (`first = 0`) |
| `heardSecondsStalled` | `TimelineGeometry::heardSeconds` | Playhead advancing independently when device stops accepting frames (`returned = accepted`) |
| `builtInVoiceSustain` | `ArrangeMath::operatorLevel`, `bowSpeed` | Built-in operator or bowed voice sustain cutting to zero mid-note |
| `passBeatAndRangeEnd` | `TimelineGeometry::passBeat`, `rangeEnd` | Premature playhead/range truncation stopping audio after bar 1 |
