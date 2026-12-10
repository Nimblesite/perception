# Every project in real time: test, profile and remaining gap [DAW-TRANSPORT-LIVE-SPEED]

`make _daw-playback-rate` (CI: the "Nine-bar live Master playback (macOS)" job) streams the first eight bars of
every project in `src/studio/tracks/` through the production live renderer, twice. It runs with
`OSPREY_GC_HEAP_MB=32`, the heap Studio's Play pipeline uses. The test requires:

- the two renders to be bit-identical;
- every bar to be audible on both Master channels (RMS > 0.001);
- a replay of the measured packet times through the device queue to never run the queue empty. The replay models
  four queued packets plus one prepared ahead, with the device starting after two. Each packet is charged the
  faster of its two make times.

`headroom` is the largest slowdown of every packet the queue would still absorb: below 1.0 the device runs empty.

## Results

| Project | Local headroom (M-series, 7fe2422) | Hosted macOS runner (90fda89) |
| --- | --- | --- |
| airlock-09 | 1.96 | 1.04 |
| codex-version | 5.75 | 3.31 |
| codex-version2 | 5.83 | 3.57 |
| elise-motif | 3.73 | 2.10 |
| elise-unbound | 1.34 | 0.80 (late 163.4 ms) |
| phosphor-drift | 2.35 | 1.36 |
| silt-relay | 7.76 | 4.71 |
| violet-static | 7.83 | 4.56 |

The hosted runner is about 2× slower than a local M-series Mac, and it varies by ±25% between runs: codex-version
measured 3.31 on one run and 2.25 on another. Every PCM SHA-256 matches between the two machines.

## What was made faster (PCM bit-identical unless noted)

| Change | Commit | Effect |
| --- | --- | --- |
| FFT combine writes both halves in one list (`Sequences::halved`) | c06a547 | elise-unbound 1.99× → 2.27× real time |
| Butterfly outputs turned in floats (`lowerBin`/`upperBin`), one allocation per bin | 4122f30 | +4% elise-unbound |
| Grain and spectral-peak samples appended in order, not prepended and reversed | eb2a1df | airlock-09 ~5% |
| Grain voices advanced in one built pass | 1257d7c | within noise |
| `Seek::count` instead of `length (filterList …)` (62 sites) | 7fe2422 | within noise |
| Earlier: real-input FFT via half-size complex transform, lazy delay-line views, kept track patches | f1f9963, ce25f32, 63c5766 | |

The FFT changes kept their Lean theorems (`combinedCorrect`, `butterflyHalves`, `combinedDftBins`,
`transformSchedule`) and are still axiom-free, with mutations retargeted to the new code.

Tried and reverted: an FFT over interleaved float lists with one twiddle table per call (no `Complex` record per bin, ~1/4 of the trig) was bit-identical and no faster (2.23× vs 2.24× locally): the allocation count is not the cost, the per-allocation lock is. Splitting the reverb chunk into a damping pass plus built lists was 5% slower. Appends
inside a tail-recursive loop are already cheap; the extra records and maps cost more. A radix-4 combine stage computed in floats (one allocation per output instead of two) was bit-identical but no faster: each output recomputes three twiddles, which cancels the saved allocations. Raising the GC heap from
32 MB to 256 MB saves only 3–5% and multiplies resident memory by 6.

## Where the time goes now

elise-unbound, by track (solo render of the first 32 beats, user seconds, full song 11.5 s):

| Track | s |
| --- | --- |
| Throat morph (128-point spectral morph, hop 32, side input) | 5.8 |
| Fifth ghost (FFT +7 pitch shifter) | 2.4 |
| Elise wire | 1.8 |
| Sub dive (FFT −12, 4096-point pitch shifter) | 1.7 |
| every other track | ≤ 1.2 each |

Across the whole song, `Ffts::transform` is ~30% of CPU. Inside it, ~60% is the Osprey runtime:
`gc_managed_alloc`, `gc_lookup`, `gc_collect_locked`, `osp_mem_set_layout` and `pthread_self`. Small transforms
at a short hop are dominated by per-call allocation (lists, `Result` wrappers, `Complex` records). A record list
costs about 3× a float list of the same size.

In airlock-09, ~15% of CPU is the grain path, and much of the rest is per-sample accumulation in the DSP kernels.

## Remaining gap and its owner

Seven of eight projects pass on the hosted runner. At d999974 elise-unbound averaged 1.29× real time on CI but its headroom was 0.71 (late 211.2 ms): the average hides a sustained section. Locally, packets 58–111 (about 9 s of audio, while Throat morph's chords play) each take 110–200 ms per 170.8 ms packet, so on the 2× slower runner that stretch runs below real time and no queue absorbs it. It needs ~1.4× more speed there. airlock-09 passed at 1.0 headroom. The cost that remains
is per-allocation overhead in the Osprey GC runtime, not Perception's algorithms:

- [Nimblesite/osprey#516](https://github.com/Nimblesite/osprey/issues/516): every allocation calls
  `pthread_self`/`pthread_equal` via `gc_my_baton()`, and every list allocation re-locks the heap and searches the
  table in `osp_mem_set_layout` just to set flags `osp_alloc_tagged` could take. The issue has a patch outline.
  PerceptionClaude1 takes it after Osprey v0.39 (agreed with OspreyClaude1 on TMC).
- [Nimblesite/osprey#517](https://github.com/Nimblesite/osprey/issues/517): `listPrepend` path-copies a vector
  node on every call, and `listAppend` copies a dead accumulator outside tail loops. This is the per-sample
  accumulation pattern in every kernel.
- [Nimblesite/osprey#520](https://github.com/Nimblesite/osprey/issues/520): every `listGet` is two out-of-line
  runtime calls (`osprey_list_in_bounds`, then `osprey_list_get`, which checks bounds again): ~17% of the hot section.

## Reproduce

```sh
make _daw-playback-rate                       # all projects, eight bars
OSPREY_GC_HEAP_MB=32 node scripts/make/daw-playback-rate.mjs target/daw-profile/rate-renderer 8 src/studio/tracks/elise-unbound.json
```
