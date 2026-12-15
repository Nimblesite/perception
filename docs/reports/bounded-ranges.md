# Integer ranges Studio and the synth package promise [STUDIO-GUARANTEES]

Drafted by a read-only review on 2026-12-15. Each row is a range one function relies on, the annotation that would state it, and what happens outside it today. The `bounded` checker these annotations need ([guarantees](https://www.ospreylang.dev/docs/guarantees/)) is not in the package registry yet, so none is in the source: an annotation nothing checks would be a false promise.

## Method

- Scope: `src/osc/src` (2 files), `src/synth/src` (170), `src/studio/src` (48). **No `effect` declarations exist in any of the three** — these layers are pure; effects live in the `ui`/host kits, so there are no `@requires`/`@ensures` candidates, only `@bound`.
- "Bounded today" = (a) no `import` of a project module (`ui::*` is the FerroUI kit, not a project module; only `synth::Outcomes` in `playback/arrangements/send_renders` blocks), and (b) every call to the function *inside its own module* passes a literal, a bounded parameter, or `+ - *` of those. Per the guarantees doc, fields, `length`, `shiftRight`, `satAdd`, pattern variables and nested results are `bounded/unknown` → **refused**, so an annotation that compiles as documentation on an uncalled function breaks the build on a called one.
- ⚠️ Same-namespace references (`Ranges::within`) and fully-qualified ones (`synth::Outcomes::carried` with no `import` line, e.g. `projects.ospml`, `patch_voices.ospml`) may or may not count as project imports for the discipline — unverified; flagged where it matters.

## Inventory (ranked: indexes → MIDI → frames → channels → buffers)

| # | file:line | function | annotation | what breaks outside the range | bounded today? |
|---|---|---|---|---|---|
| **Indexes** | | | | | |
| 1 | `studio/src/projects.ospml:12` | `Projects::required (items, index, complaint)` | `// @bound index in 0..2147483647` | negative → `listGet` Error, reported as the caller's "missing item" text, not a bad index | Yes — no `import` lines (⚠ uses `synth::Outcomes::carried` fully-qualified); in-module callers `trackAt`, `editedNote` pass params (annotate those too) |
| 2 | `studio/src/patch_voices.ospml:206` | `PatchVoices::counts (total, limit)` | `// @bound total in 0..9223372036854775807`<br>`// @bound limit in 1..8192` | **unchecked**: `limit 0` → `intDiv`/`%` divide-by-zero `Arith` fault; negative `total` → negative tail block | Yes — no imports, no in-module callers (`send_renders` passes `(count, 2048)`) |
| 3 | `synth/src/poly_voices.ospml:229` | `PolyVoices::freeVoice (pool, id)` | `// @bound id in 0..15` | **unchecked**: stdlib `replaceAt` outside `pool.voices`; legal slots 0..maxVoices−1 (≤16) | Yes — no imports, no in-module callers |
| 4 | `synth/src/outcomes.ospml:82` | `Outcomes::picked (options, index, message)` | `// @bound index in 0..2147483647` | negative → `InvalidConfiguration` with caller's message | Yes |
| 5 | `synth/src/channels.ospml:263` | `Channels::slice (samples, start, count)` | `// @bound start in 0..2147483647`<br>`// @bound count in 0..2147483647` | **unchecked**: silently zero-pads outside the buffer (the fake zeros AGENTS.md bans) | Yes (no in-module callers found) |
| 6 | `synth/src/channels.ospml:26,37,48,87` | `channel` / `differenceAt` / `gainedAt` / `frameAt (…, index)` | `// @bound index in 0..2147483647` | **unchecked**: silently `[]`, `0.0`, `1.0` | Yes, module has no imports; verify in-module callers pass params |
| 7 | `synth/src/pcm_words.ospml:138` | `PcmWords::read32 (text, at)` | `// @bound at in 0..2147483647` | `at<0` or `at>length−8` → `MissingResource "Truncated PCM word."` | Yes — `sample` passes its own `at` |
| 8 | `synth/src/pcm_words.ospml:160` | `PcmWords::sample (text, at)` | `// @bound at in 0..2147483647` | same, plus non-finite/excessive float refused | Yes |
| 9 | `studio/src/header_view.ospml:25` | `Header::tabPage index` | `// @bound index in 0..2` | ≥3 silently maps to `MixPage` (default arm) | Yes — `ui::Scenes` is a kit; `songAction` passes its `index` param |
| 10 | `studio/src/editor_view.ospml:360` | `EditorView::toolbarAction index` | `// @bound index in 0..5` | ≥6 silently → `tabPage (index−3)` → MixPage | Yes — kits only, no in-module callers |
| 11 | `studio/src/sprite_icons.ospml:10` | `SpriteIcons::icon (box, index)` | `// @bound index in 1..5` | 0 or ≥6 silently draws the monitor icon | Yes — kits only, no in-module callers |
| 12 | `studio/src/daw_session.ospml:31` | `DawSession::pickedAt (editor, index, at)` | `// @bound at in 0..2147483647` | `at<0` silently keeps the previous roll bar | Module yes (kits); **refused today** — `focused` passes `editor.rollBar` (field) |
| 13 | `studio/src/song_layout.ospml:91` | `SongLayout::start (editor, index, x, y)` | `// @bound index in 0..2147483647` | negative → `selectedNote = -1`, drag cancelled silently | Yes |
| **MIDI bytes & notes** | | | | | |
| 14 | `synth/src/midi_clocks.ospml:120` | `MidiClocks::continueFrom (frame, sixteenths, bpm, rate)` | `// @bound frame in 0..9223372036854775807`<br>`// @bound sixteenths in 0..16383` | runtime-refused (`genWhy`); SPP needs 14 bits | Yes — no imports, no in-module callers |
| 15 | `synth/src/midi_clocks.ospml:165` | `generateBlock (prior, bpm, rate, frames)` | `// @bound frames in 0..9223372036854775807` | negative → refused; would move `totalFrames` backwards | Yes |
| 16 | `synth/src/midi_clocks.ospml:101,137` | `start frame`, `stop (prior, frame)` | `// @bound frame in 0..9223372036854775807` | negative → refused (`genWhy`) | Yes |
| 17 | `synth/src/poly_voices.ospml:116` | `noteOn (pool, note, velocity)` | `// @bound note in 0..127` | runtime-refused (`noteWhy`) | Yes |
| 18 | `synth/src/poly_voices.ospml:154` | `noteOff (pool, note)` | `// @bound note in 0..127` | **unchecked**: silently releases nothing | Yes |
| 19 | `synth/src/string_voices.ospml:75` | `noteOn (pool, note, velocity, frequency, seed)` | `// @bound note in 0..127`<br>`// @bound seed in 1..2147483646` | runtime-refused (`InvalidConfiguration`) | Yes |
| 20 | `synth/src/string_voices.ospml:111` | `noteOff (pool, note)` | `// @bound note in 0..127` | **unchecked** silent no-op | Yes |
| 21 | `synth/src/microtonal_tunings.ospml:38` | `equalDivision (steps, periodCents)` | `// @bound steps in 1..128` | runtime-refused (`edoWhy`); `range (0, steps)` empty | **Yes, checks real calls** — `preset` passes literals 12/19/24/31/53/13 |
| 22 | `synth/src/microtonal_tunings.ospml:164,181` | `noteToHz`, `centsFrom12Edo (scale, rootMidi, …, midiNote)` | `// @bound rootMidi in 0..127`<br>`// @bound midiNote in 0..127` | runtime-refused (`noteWhy`) | Yes |
| 23 | `synth/src/beat_slicers.ospml:188` | `sliceToMidi (markers, baseNote, velocityScale)` | `// @bound baseNote in 0..127` | runtime-refused (`midiWhy`); slice pitches clamped at 127 | Yes |
| 24 | `synth/src/pitch_trackers.ospml:233` | `pitchFit (samples, rate, expectedMidi)` | `// @bound expectedMidi in 21..108` | runtime-refused (`corrWhy`); outside piano range | Yes |
| 25 | `synth/src/pitch_trackers.ospml:184` | `quantize (midi, root, intervals)` | `// @bound root in 0..11` | runtime-refused (`quantWhy`) | Yes |
| 26 | `synth/src/ranges.ospml:120` | `Ranges::validSeed seed` (and `grain_distributions.ospml:36 seeded seed`) | `// @bound seed in 1..2147483646` | predicate false; Lehmer PRNG needs 1..m−2 | Yes (both; no imports) |
| 27 | `synth/src/host_packets.ospml:32` | `clipNotes (frames, notes)` | `// @bound frames in 1..65536` | `frames ≤ 0` → every note invalid → false | Yes — passes its `frames` param. (`validNote` :15 same bound but **refused today**: `valid` passes `block.frames`) |
| 28 | `synth/src/osc_inputs.ospml:125,143` | `block (prior, events, frames)`, `releaseAll (prior, frame)` | `// @bound frames in 0..9223372036854775807`<br>`// @bound frame in 0..9223372036854775807` | runtime-refused (`eventWhy`/`releaseWhy`); note `p` 0..127 is a field | Yes |
| 29 | `studio/src/timeline_view.ospml:30` | `TimelineView::noteName pitch` | `// @bound pitch in 0..127` | negative → `?`; >127 → octave ≥ 10, silent wrong label | Module yes (kits); **refused today** — callers pass `note.pitch` fields → move into `ArrangeMath` (pure, no imports) |
| **Frame counts / block sizes** | | | | | |
| 30 | `synth/src/renderer.ospml:136,156,234` | `taps`, `block`, `automated (…, count, …)` | `// @bound count in 0..8192` | runtime-refused (`invalidBlock`); `position + count` overflow guarded | Yes — no in-module callers; `validBlock` stays unannotated |
| 31 | `synth/src/lifecycles.ospml:128` | `block (run, snapshot, count)` | `// @bound count in 1..8192` | runtime-refused: "A block is 1 to the prepared N frames" | Yes |
| 32 | `synth/src/lifecycles.ospml:29` | `prepared (graph, rate, block)` | `// @bound block in 1..8192` | runtime-refused; delay lengths/phase steps sized from it | **Refused today** — `next` passes the `Prepare rate block` pattern var via `reprepared` |
| 33 | `synth/src/graph_clips.ospml:434` | `nextPrepared (plan, held, frames)` | `// @bound frames in 1..2048` | runtime-refused (`layoutError`) | Yes |
| 34 | `synth/src/graph_clips.ospml:419,462,500` | `next`, `start`, `advance (…, frames)` | `// @bound frames in 1..32768` | runtime-refused via `ClipLayouts::bounded` | Yes — `start` passes its param |
| 35 | `synth/src/graph_clips.ospml:387` | `renderSnapshot (plan, rate, snapshot, states, position, frames)` | `// @bound frames in 1..32768` | **`frames ≤ 0` answers empty clips silently, no error** | Yes |
| 36 | `synth/src/clip_layouts.ospml:237` | `bounded (graph, frames)` | `// @bound frames in 1..32768` | predicate; also frames×cacheWidth ≤ 16777216, delay sum ≤ 1920000 | Yes — `validLayout`→`checked`→`next` all pass params |
| 37 | `synth/src/clip_layouts.ospml:256,273` | `validClipAt (graph, first, frames, clip)`, `validClip (graph, frames, clip)` | `// @bound first in 0..2147483647`<br>`// @bound frames in 1..32768` | samples×channels mismatch, >65536 → false | Yes — `validClip` passes `0` + param |
| 38 | `synth/src/host_modulation.ospml:99` | `window (graph, clips, n, first, frames)` | `// @bound first in 0..2147483647`<br>`// @bound frames in 1..32768` | runtime-refused (`InvalidConfiguration`) | Yes — `points` :119 passes `0` + param |
| 39 | `synth/src/clip_inputs.ospml:189,209` | `requestAt`, `request (graph, clips, n, frames)` | same as #38 | same | Yes |
| 40 | `synth/src/midi_clips.ospml:64` | `timeline (n, first, count)` | `// @bound first in 0..2147483647`<br>`// @bound count in 1..65536` | runtime-refused (`invalidWindow`) | Yes — `window` :79 passes params |
| 41 | `synth/src/grains.ospml:346,206` | `scheduled (pool, frames, events)`, `block (pool, frames)` | `// @bound frames in 1..2048` | runtime-refused (`InvalidConfiguration`) | Yes — `block` passes its param |
| 42 | `synth/src/grains.ospml:60` | `prepare (source, capacity)` | `// @bound capacity in 1..256` | runtime-refused ("capacity 1–256") | **Refused today** — line 94 passes `pool.capacity` |
| 43 | `synth/src/grain_scheduler.ospml:43` | `GrainScheduler::block (clock, frames)` | `// @bound frames in 1..2048` | runtime-refused | Yes |
| 44 | `synth/src/envelope_modules.ospml:118` | `block (graph, rate, clips, n, gate, frames)` | `// @bound frames in 1..32768` | runtime-refused ("Invalid envelope state or frame capacity") | Yes |
| 45 | `synth/src/step_sequencers.ospml:69,87` | `block (count, held, s)`, `run (count, s)` | `// @bound count in 0..9223372036854775807` | negative → runtime-refused | Yes |
| 46 | `synth/src/multi_envelopes.ospml:121`, `super_oscillators.ospml:102` | `block (count, …)` | `// @bound count in 0..9223372036854775807` | negative → runtime-refused | Yes |
| 47 | `studio/src/playback.ospml:15,51,54,85,88,91` | `block = 8192`, `step`, `stepUnchanged`, `target`, `repeats`, `crosses (cursor, frames, span)` | `// @bound frames in 1..8192`<br>`// @bound cursor in 0..9223372036854775807` | wrong-size block splits a loop at the wrong sample; negative cursor crosses spans spuriously | **No — `import synth::Outcomes`** → extract pure `daw::Transport` (block, target, repeats, crosses, sealed) |
| **Channel counts** | | | | | |
| 48 | `synth/src/graph.ospml:136` | `Graphs::channelCount count` | `// @bound count in 1..64` | predicate; ports with other counts are invalid nodes | Module yes; **refused today** — `validPort` passes `p.channels` (field) |
| 49 | `synth/src/host_packets.ospml:53` | `packet (channels, block)` | `// @bound channels in 0..64` | runtime-refused ("Invalid VST audio…"); `block.frames ≤ 256` | **Refused today** — `clip`'s fold passes `layout.inputChannels` |
| 50 | `synth/src/host_responses.ospml:59` | `clip (text, layout, frames)` | `// @bound frames in 1..65536` | runtime-refused ("Invalid worker audio header or clip size"); layout channels are fields | Yes — no in-module callers |
| 51 | `synth/src/limiters.ospml:220`, `equalisers.ospml:236`, `crossovers.ospml:79`, `multibands.ospml:112`, `tape_machines.ospml:34`, `gates.ospml:25`, `de_essers.ospml:39` | `streamInitial` / `initial (channelCount, …)` | `// @bound channelCount in 1..64` | ≥1 checked, **no upper bound**: 65 channels allocates 65 states | Yes, each (verify in-module callers) |
| 52 | `synth/src/string_voices.ospml:29` | `prepare (template, excitation, count, release)` | `// @bound count in 1..16` | runtime-refused ("1-16 voices") | Yes |
| 53 | `synth/src/super_oscillators.ospml:33` | `initial (voices, seed)` | `// @bound voices in 1..9` | runtime-refused (`why`) | Yes |
| 54 | `synth/src/wave_files.ospml:63,87,112` | `interleaved (rate, channels, samples)`, `stereoFloat`, `monoFloat (rate, …)` | `// @bound channels in 1..64`<br>`// @bound rate in 8000..384000` | runtime-refused (`badHeader`); count ≤ 1920000 samples | Yes — `monoFloat` passes `(rate, 1, samples)` |
| **Buffer sizes / byte widths** | | | | | |
| 55 | `synth/src/pcm_words.ospml:34` | `byte value` | `// @bound value in 0..255` | **silent**: `bitAnd value 15` keeps low nibbles only | Yes — no in-module callers |
| 56 | `synth/src/pcm_words.ospml:45,57,177` | `le16 value`, `le32 value`, `signed bits` | `// @bound value in 0..65535` / `0..4294967295` / `// @bound bits in 0..4294967295` | **silent**: wrong two's-complement / truncated word | **Refused today** — `le32` passes `shiftRight value 16`; `float32/64` pass nested results; `sample` passes `bits` from `read32` |
| 57 | `synth/src/wave_files.ospml:15` | `mono8 (rate, values)` | `// @bound rate in 8000..384000` | **unchecked**: `le32 rate` truncates; bytes > 255 masked | Yes |
| 58 | `synth/src/host_packets.ospml:72` | `slice (samples, first, count)` | `// @bound first in 0..2147483647`<br>`// @bound count in 0..2147483647` | runtime-refused ("Audio slice is outside its buffer") | **Refused today** — `chunk` passes `satMul` results |
| 59 | `synth/src/host_packets.ospml:85` | `windowed (events, first, count)` | `// @bound first in 0..2147483647`<br>`// @bound count in 0..2147483647` | **unchecked**: negative count → empty; negative first → negative re-timed offsets | **Refused today** — `chunk` passes a match result |
| 60 | `synth/src/midi_clips.ospml:79` | `window (n, first, count)` | `// @bound first in 0..65536`<br>`// @bound count in 0..65536` | runtime-refused (`invalidWindow`) | Yes |
| 61 | `synth/src/ffts.ospml:160` | `inverse (bins, size)` | `// @bound size in 64..4096` (powers of two — range is the envelope) | runtime-refused ("Inverse FFT needs size/2 + 1 bins…") | Yes. (`valid` :17 same bound but **refused today** — `forward` passes `length samples`) |
| 62 | `synth/src/mix_analysis.ospml:84`, `spectra.ospml:61` | `masking`, `bands (…, size, hop, …)` | `// @bound size in 64..4096`<br>`// @bound hop in 1..2147483647` | runtime-refused | Yes. (`auto_tune.ospml:59 shift (…, fftSize)` likely refused — `tuned` passes `c.fftSize`) |
| 63 | `synth/src/grain_distributions.ospml:65`, `grain_spreads.ospml:25` | `events`, `around (…, size, …)` | `// @bound size in 2..1048576` | runtime-refused | Yes |
| 64 | `synth/src/sample_resources.ospml:52` | `monoAt (resource, frame)` | `// @bound frame in 0..2147483647` | negative → `listGet` `{index, length}` Error | Yes |
| 65 | `osc/src/osc.ospml` | `decode bytes`, `encode held` | none possible — ints are list elements / `OscPacket` fields | packet 4..65507 & ×4; bytes 0..255; int 32-bit; time tag 0..2³²−1 | Module boundable (no imports) but nothing to annotate → extract `OscWords`: `// @bound count in 0..4294967295 export aligned count`, `// @bound bits in 0..4294967295 export signed bits`, `// @bound value in 0..4294967295 export stamp value` |

## Range knowledge trapped in record fields or list elements (`bounded/unknown` by design — not expressible today)

| file:line | carrier | known range | 
|---|---|---|
| `host_packets.ospml:15,34`, `envelope_modules.ospml:49`, `midi_oscillators.ospml:45` | `HostNote.kind/offset/pitch/channel/identity`, `HostParameter.identity` | kind 1..2, offset 0..frames−1, pitch 0..127, channel 0..15, identity 0..2147483647 / 0..2³²−1 |
| `host_packets.ospml:53,122`, `host_responses.ospml:59`, `hosted.ospml:36`, `clip_kernels.ospml:97` | `HostLayout.inputChannels/outputChannels`, `HostBlock.frames/notes/parameters`, descriptor latency | inputs 0..64, outputs 1..64, frames ≤ 256 (packet) / frames×outs ≤ 65536 (clip), notes ≤ 128 (block) / 1024 (clip), latency 0..1920000, transport ≤ 1048576 B |
| `midi_clocks.ospml:47,69` | `MidiSongPosition.sixteenths`, `[242, lsb, msb]` | sixteenths 0..16383; lsb/msb 0..127 |
| `graph.ospml:146-156` | processor payloads | Delay 1..1920000, Waveguide/Bowed/StrikeComb 4..96000, FractionalDelay 2..1920000, Granular capacity 1..256 + seed 1..2147483646, External latency 0..1920000, TableOscillator frames 1..64 |
| `poly_voices.ospml:18`, `microtonal_tunings.ospml:149`, `euclidean_rhythms.ospml:78`, `acid_synths.ospml:13` | `PolyConfig.maxVoices`, `GrooveConfig.midiNote`, `AcidStep.midi` | voices 1..16; notes 0..127 |
| `wave_samples.ospml:112,133` | `WaveImport::decode bytes` (list), `header (bytes, total)` | 12..8388608 bytes; bytes 0..255 |
| `wavetables.ospml:48`, `linear_phase_eqs.ospml:32` | `validSize`, `convolveSize taps` | count 1..min(size/4, 256); taps thresholds 127/255/1023/4095 → 256..4096 |

## Highest-value first moves

1. **Annotate now, zero refactor** (literals/params at every in-module call): #21 `equalDivision`, #1 `required`, #2 `counts`, #14–16 `MidiClocks`, #30 `Renderer`, #33–41 `GraphClips`/`ClipLayouts`/`HostModulation`/`MidiClips`/`Grains::scheduled`, #50 `HostResponses::clip`, #54 `WaveFiles`, #61 `Ffts::inverse`.
2. **Annotate the exported wrapper, not the helper** where a field flows in: #27 `clipNotes` (not `validNote`), #41 `block`/`scheduled` (not `prepare`/`controls`), #61 `inverse` (not `valid`).
3. **Extract a pure module**: `daw::Transport` from `playback.ospml` (#47, blocked by `import synth::Outcomes`); `noteName` into `ArrangeMath` (#29); `OscWords` from `osc.ospml` (#65).
4. **Silent-wrong-answer hotspots the discipline would make loud at compile time**: #2, #5, #6, #55–57, #59, and #35's empty-clip success on `frames ≤ 0`.
