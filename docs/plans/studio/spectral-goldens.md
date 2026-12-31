# Spectral Goldens plan [DAW-GOLDENS]

Spec: [spectral-goldens.md](../../specs/studio/spectral-goldens.md). Nothing is built yet. The steps are in build order, and each one leaves something that works.

**Blocker for saving:** on 1 January 2027 [TDBIN](https://typediagram.dev/docs/tdbin.html) had a Rust codec and a partial TypeScript one, and none for Osprey. Step 1 does not need it. Step 2 does.

## 1. Measure and compare

- [ ] Declare the four models in `daw.td` and generate their Osprey types [DAW-GOLDENS-STORE]
- [ ] Snapshot grid on the tempo map and band edges, with refusals for settings that cannot be measured [DAW-GOLDENS-CELL] [DAW-GOLDENS-SETTINGS]
- [ ] Measure chosen channels inside the block loop, after gain and pan, reusing `synth::Spectra` and its GPU path; prove with a journey that Master's samples are unchanged [DAW-GOLDENS-CHANNEL] [DAW-GOLDENS-CAPTURE]
- [ ] The comparison, with failing and not-checked cells kept apart [DAW-GOLDENS-RULE]
- [ ] Find a published source for the comparison rule, starting with log spectral distance (Gray and Markel, 1976, to be checked), and cite it beside the theorem [DAW-GOLDENS-PROOFS]
- [ ] Prove the rule, the grid and the byte rounding on the shipped formulas, and run their mutants [DAW-GOLDENS-PROOFS]
- [ ] Journey on signals with known spectra: a tone moved to another band, a lost right side, a level just inside and just outside the tolerance, silence, a tempo change, and each choice of every setting

## 2. Store

- [ ] Ask typeDiagram for an Osprey TDBIN codec: packed frames, schema hash, `Bytes`, checked against its golden vectors. ❌ a private binary format in the meantime
- [ ] `goldens` in the project file, and `<song>/goldens/<hash>.tdbin` beside it [DAW-GOLDENS-STORE]
- [ ] Update [DAW-PROJECT-ROOT] and [DAW-STORE-GIT] in the [Studio spec](../../specs/studio/studio.md), which today allow no `goldens` key and only one file in the history
- [ ] Levels files in the song's git history, with undo, going back and merging [DAW-STORE-MERGE]
- [ ] Journey: save, reopen, rename and delete a channel, undo, go back a version, merge erasures from two copies, and refuse a truncated, altered or missing file

## 3. Check without listening

- [ ] `daw goldens <song.pcp>` with its report, exit status and narrowing options [DAW-GOLDENS-RUN]
- [ ] Capture that runs twice and leaves unrepeatable cells blank [DAW-GOLDENS-REPEATABLE]
- [ ] Tune the default settings on every example song: harmless edits pass, and a muted layer, a 6 dB fader move, a missing side and a wrong note fail. Write the measurements here
- [ ] Capture goldens for the example songs and run them with the mix checks [DAW-ANALYSIS-GATE]

## 4. See it in Studio

- [ ] Capture, settings with the size shown first, and **Check goldens** [DAW-GOLDENS-SETTINGS] [DAW-GOLDENS-RUN]
- [ ] The Golden, Now and Difference map, lined up with the lanes at every zoom [DAW-GOLDENS-EDIT]
- [ ] Live comparison with marks on the Timeline and Routing, **Next** and **Previous**; measure that a song with a golden on every channel plays with no missed block [DAW-GOLDENS-LIVE]
- [ ] Journey: turn a knob while playing and see the right bars, band and difference marked; then stop, seek, loop, start midway, mute and solo

## 5. Edit

- [ ] The eraser, selecting a failing patch, and typed regions [DAW-GOLDENS-ERASE]
- [ ] **Fill blanks**, with the proof that unerased cells keep their bytes [DAW-GOLDENS-PROOFS]
- [ ] **Replace golden** for a channel or selected bars, saying how many failures it accepts
- [ ] Journey: fix the bass and dull the hats in one edit, erase only the bass, fill, and check that the hats still fail; undo and redo each step, by pointer and by keyboard
- [ ] Prompt tools for goldens that act only when asked, and a test that no other command changes one [DAW-GOLDENS-EDIT]
- [ ] Website guide with screenshots of the shipped feature
