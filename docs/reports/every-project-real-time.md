# Every project in real time and fast WAV export [DAW-TRANSPORT-LIVE-SPEED] [DAW-PERF-RENDER]

`make _daw-playback-rate` (CI: the "Nine-bar live Master playback (macOS)" job) streams every project in
`src/studio/tracks/` (all 11 tracks, including `chatmusician/*.json`) through the ARC `daw` renderer built with
Osprey `v0.49.0` (no `OSPREY_GC_HEAP_MB=32` GC workaround, no `xxd`/`ffmpeg` subprocesses). Passing `DAW_RATE_BARS=0`
runs every project from start to finish. The gate requires:

- live renders to be deterministic and audible on both Master channels (RMS > 0.001);
- a replay of the measured packet times through the device queue (four queued packets plus one prepared ahead,
  starting after two) to have **zero** late milliseconds (`lateMs === 0`);
- offline WAV export (`daw <project> <folder>`) to match the live PCM **bit for bit** and complete **faster than real time** (`wavSpeed > 1.0`).

`headroom` is the largest slowdown of every packet the queue would still absorb without running empty.

## Full-song results (Osprey v0.49.0 ARC + `fast_span` DSP kernels, local M-series)

All 11 example tracks (1,029.4 s total audio) played start to finish with **0.0 ms late** and rendered to stereo 48 kHz IEEE float32 WAV in **203.1 s total** (5.07× aggregate speed, 100% bit-exact live-vs-WAV parity):

| Project | Duration | Live wall | Live speed | Worst packet | Live headroom | Late ms | WAV wall | WAV speed | Live = WAV |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `airlock-09.json` | 26.6 s | 6.57 s | 4.06× | 86.7 ms | 3.89× | 0.0 | 5.44 s | 4.90× | exact |
| `chatmusician-air-reel.json` | 221.4 s | 57.27 s | 3.87× | 68.9 ms | 3.04× | 0.0 | 58.41 s | 3.79× | exact |
| `chatmusician-reel.json` | 221.4 s | 58.67 s | 3.77× | 65.0 ms | 3.07× | 0.0 | 57.86 s | 3.83× | exact |
| `codex-version.json` | 100.7 s | 8.56 s | 11.77× | 33.2 ms | 7.39× | 0.0 | 9.19 s | 10.96× | exact |
| `codex-version2.json` | 100.7 s | 8.49 s | 11.86× | 35.5 ms | 6.82× | 0.0 | 8.84 s | 11.39× | exact |
| `elise-motif.json` | 98.0 s | 8.93 s | 10.98× | 46.9 ms | 7.42× | 0.0 | 9.58 s | 10.23× | exact |
| `elise-unbound.json` | 50.9 s | 19.96 s | 2.55× | 153.9 ms | 1.68× | 0.0 | 20.61 s | 2.47× | exact |
| `feral-circuits.json` | 20.3 s | 3.88 s | 5.24× | 43.2 ms | 4.88× | 0.0 | 4.06 s | 5.01× | exact |
| `phosphor-drift.json` | 100.5 s | 21.76 s | 4.62× | 196.4 ms | 2.54× | 0.0 | 22.70 s | 4.43× | exact |
| `silt-relay.json` | 33.2 s | 1.64 s | 20.19× | 30.0 ms | 12.79× | 0.0 | 1.83 s | 18.12× | exact |
| `violet-static.json` | 55.7 s | 4.23 s | 13.16× | 54.3 ms | 9.30× | 0.0 | 4.61 s | 12.08× | exact |

`codex-version.json` bars 9–10 (`32 8`) rendered to WAV in **0.67 s** (target < 14 s).

## What was made faster (all bit-exact PCM)

| Change | Effect |
| --- | --- |
| Upgrade Osprey `v0.43.0` → `v0.49.0` (flat lists, `fast_span`, O(1) `listDrop`, ARC runtime) and switch macOS renderer to ARC | ~3–5× speedup across every track; `elise-unbound` jumped from 0.71× ARC / 0.22× GC to 2.55× |
| Direct binary WAV & safetensors I/O via `writeFileBytes`, `makeDirExclusive`, `renamePath`, `removeTree` (removed `xxd` and `ffmpeg`) | Eliminates hex-encoding and external subprocess bottlenecks during WAV export and note caching |
| `Sequences::drop` via O(1) `listDrop`; `fast_span` `match i < count` loops with direct `listGet` and `listAppend` across synth & studio kernels | Up to 1.42× faster on 8-bar excerpts (`silt-relay` 21.95× → 31.25×) |
| Scalar block loops for built-in `Plucked`, `Bowed`, `Drummed`; fixed-frequency pre-selected mipmap scan for modulated `TableOscillator`; self-recursive TCO `SpectralPeaks::sweep` | Eliminates per-sample `Wavetables::selectLevel` (35% of `chatmusician-air-reel`) and non-TCO spectral sweep |
| `floor(min_delay)` chunked delay lines with O(1) `listDrop` read-only inputs and empty `[]` append-only writes for `Reverb`, `Waveguide`, `Bowed`, `Pluck` | Unlocks `fast_span` unboxed flat read & write cursors: `phosphor-drift` 2.79× faster, `chatmusician-air-reel` 1.69× faster |

## Reproduce

```sh
make _daw-playback-rate                                         # all 11 projects, 8 bars live + WAV
make _daw-playback-rate DAW_RATE_BARS=0                         # all 11 projects, full song live + WAV
make _daw-render SONG=src/studio/tracks/silt-relay.json         # single song native WAV export
```
