# Spectral Goldens [DAW-GOLDENS]

A Spectral Golden is a stored picture of how a channel should sound: its level in each frequency band, at regular points through the song. Studio compares the channel with it and shows where the sound has changed. A song can be checked this way without anyone listening to it.

**Not built yet.** Delivery: [plan](../../plans/studio/spectral-goldens.md). Analysis itself is specified under [DAW-ANALYSIS](studio.md#spectral-analysis-and-mix-advice-daw-analysis).

**The name is Spectral Goldens**, in the app, the docs and the commands. They are never called unit tests. They are also not the [screenshot goldens](package.md) that test Studio's own windows.

**A golden detects change. It does not say what is good.** It may have captured a fault. That is why editing one is a normal part of the work: [erase what was wrong](#erase-then-fill-daw-goldens-erase), keep the rest.

## Snapshots [DAW-GOLDENS-SNAPSHOT]

- **Channels ([DAW-GOLDENS-CHANNEL]).** Any track with an audio output, any bus, and Master can have one golden each. A channel is measured after its patch or effects, its gain and its pan, and before its output cables ([DAW-MIX-CABLES]). A changed cable level therefore shows on the bus or Master it feeds. Left and right are kept separately, so a lost side is caught.
- **Cells ([DAW-GOLDENS-CELL]).** A snapshot covers a stretch of beats and holds one level per band and side: the mean power of every STFT frame centred in that stretch, in dBFS. One level is one cell. Sound below the lowest band counts in the lowest, and sound above the highest counts in the highest, so nothing is missed.
- **Beats, not seconds.** Snapshots follow the tempo map ([DAW-TEMPO-CHANGES]). A tempo change alone does not move them off the music.
- **Inside the running graph ([DAW-GOLDENS-CAPTURE]).** Capture runs the whole graph from the start of the song, faster than real time where it can, and measures the chosen channels as they pass. Several channels are captured in one run. Only levels are kept: no channel's audio is rendered, stored or exported, so [DAW-RENDER-MASTER] holds.
- **Repeatable or blank ([DAW-GOLDENS-REPEATABLE]).** Capture measures the song twice. A cell that differs by more than the tolerance between the two runs is left blank and reported, because a golden there would fail at random.

## Settings [DAW-GOLDENS-SETTINGS]

Each golden has its own settings. Coarse is the default: a golden should survive small changes and catch real ones. The defaults are starting values, to be tuned on real songs.

| Setting | Default | Choices |
|---|---|---|
| Snapshot length | 1 beat | ¼, ½, 1, 2 or 4 beats, or 1 bar |
| Bands per octave | 2 | 1, 2, 3 or 6 |
| Lowest and highest frequency | 35 Hz and 17,920 Hz (18 bands) | Within 20 Hz and half the sample rate |
| Part of the song | All of it | Any range of beats |
| Analysis frame and hop | 4,096 and 1,024 samples | Sizes the synth's analyser accepts ([SYNTH-ADVANCED-SPECTRAL]) |
| Tolerance | 3 dB | 1 to 24 dB |
| Silence floor | −70 dBFS | −100 to −40 dBFS |

- A band narrower than one step of the analysis frame cannot be measured. That combination is refused with the reason.
- Tolerance and floor can change at any time, and the comparison updates without a new capture. The other settings change what was measured: the golden stays as it was until the user captures again.
- The settings panel shows how many cells and bytes a choice makes before anything is captured.

## Comparing [DAW-GOLDENS-COMPARE]

- **The rule ([DAW-GOLDENS-RULE]).** Raise both levels to the silence floor if they are below it. The cell fails when they then differ by more than the tolerance, louder or quieter. A snapshot fails when any of its cells fails.
- **Three results, never two.** A cell passes, fails or is **not checked**. Blank cells, cells outside the golden's range and cells of a muted or soloed-out channel are not checked. They never count as passed, and every result says how much was checked: "Jaw: 3 of 412 snapshots fail, 92% checked".
- **Mute and Solo.** When a bus or Master fails while something feeding it is muted or soloed out, the result names that channel as a likely cause.
- **Stale results.** An edit that can change a channel's sound turns its earlier result grey, and it is no longer shown as passed.

### While playing [DAW-GOLDENS-LIVE]

- Every channel with a golden is compared as it plays, whatever is selected. The comparison uses the frames being heard, so a knob turned during playback counts.
- A failing stretch is marked in red on the channel's Timeline row and on its Routing node, within one snapshot of being heard. The mark stays after the playhead has passed.
- The mark says where, what and by how much: "Jaw, bar 17 beat 3, 60–85 Hz, 9 dB quieter than the golden". The bars and words carry the meaning as well as the colour ([DAW-ACCESS]). Selecting the mark opens the golden there. **Next** and **Previous** step through the failures.
- Stop, seek and a loop restart discard the snapshot in progress. A start partway through skips the snapshot it begins in. Notes let go before the start may lack their ringing tails, so failures there say **Started midway** until the next full check.
- Comparing never delays or changes a sample. When the computer cannot keep up, snapshots are left not checked ([DAW-PERF]).

### Without playing [DAW-GOLDENS-RUN]

- **Check goldens** runs the whole song silently and marks the Timeline in the same way. Nothing goes to the speakers and no audio file is written.
- `daw goldens <song.pcp>` does the same outside the app. It lists each failure by channel, bars, band, level now, golden level and tolerance. It exits with an error if any cell fails, or if a golden is missing or unreadable. `--channel` and `--from`/`--to` narrow it. It never changes a golden: there is no option to accept.
- The example songs' goldens run with their mix checks in one pass of the graph ([DAW-ANALYSIS-GATE]).

## Seeing and editing a golden [DAW-GOLDENS-EDIT]

The golden opens below the lanes as a map lined up with them: beats across, bands up, brightness for level. It switches between **Golden**, **Now** and **Difference**. Difference shows louder and quieter apart, outlines failing cells and hatches blank ones. Pointing at a cell gives both levels in dB.

### Erase, then fill [DAW-GOLDENS-ERASE]

This is the way to update a golden, and the one Studio offers first.

1. **Erase.** Drag the eraser over the part that was wrong: some beats, some bands, one side or both. Clicking a failing patch selects just that patch, and Delete erases it. Erased cells are blank and not checked.
2. **Fill.** **Fill blanks** measures the song as it now is and writes the blank cells only. A cell that was not erased cannot change.

Erasing makes the user say which part of the old sound was wrong. Everything left still guards the song. If a fix to the bass at bar 17 also dulled the hats, erasing the bass leaves the hats failing.

- **Replace.** **Replace golden** captures the whole channel again, or just the selected bars. It takes one step. It first says how many failing cells it would accept. It is never offered as the fix on a failure mark.
- **Never automatic.** No save, render, check, prompt or agent updates a golden as a side effect. An agent may erase or replace only when the user asks for it, as an edit named in the history ([PROMPT-EDITS]).
- **One undo each.** Every erase, fill, replace, settings change and delete is one step of Undo and one line of the song's history: "Jaw golden: erased bars 17–18, 35–99 Hz" ([DAW-STORE-GIT-MESSAGE]).
- Every action works from the keyboard and by screen reader. A region can be typed as beats and hertz ([DAW-ACCESS]).

## Where goldens are kept [DAW-GOLDENS-STORE]

The project file holds what a person decides. The measured levels are bulk data and go in a binary file beside it, as recordings do.

```typediagram
typeDiagram

type GoldenShape { fromBeat: Float toBeat: Float everyBeats: Float bandsPerOctave: Int lowHz: Float highHz: Float frameSize: Int hop: Int }
type GoldenErasure { fromBeat: Float toBeat: Float lowHz: Float highHz: Float left: Bool right: Bool }
type SpectralGolden { ofBus: Bool channel: String shape: GoldenShape tolerance: Float floor: Float erased: List<GoldenErasure> levelsFile: String }
type GoldenLevels { shape: GoldenShape snapshots: Int bands: Int left: Bytes right: Bytes }
```

- **In the project file.** A `goldens` list at the root ([DAW-PROJECT-ROOT]) of `SpectralGolden`. Renaming a channel renames its golden's channel, and deleting a channel deletes its golden.
- **Beside it.** `<song>/goldens/<hash>.tdbin` holds one `GoldenLevels`, encoded with [TDBIN](https://typediagram.dev/docs/tdbin.html) as a packed frame with its schema hash. A cell is one byte in steps of 0.5 dB, with one value kept for blank. With the default settings a song of 700 beats takes about 25 KB per channel, before packing. As JSON it would be about five times that, copied into the journal at every edit ([DAW-STORE-GIT-JOURNAL]).
- **Named by its contents.** A levels file is never changed. Fill and Replace write a new one, and the project then points to it. Undo, going back in the history and merging two people's edits only change which file is named and what is erased.
- **In the history.** The song's git history keeps the levels files with the version that names them. Studio deletes one from the folder once neither the song nor Undo uses it.
- **Checked on reading.** A file with the wrong hash, schema or size is refused with the reason. A missing or refused file shows **Golden missing** and fails `daw goldens`. The song still opens and plays, and Studio never captures a replacement by itself.

## What must be proven [DAW-GOLDENS-PROOFS]

The rules of [SYNTH-DSP-PROOFS-RULES] apply. The formulas run in the app and the proofs are about those same formulas.

- **The rule:** a level compared with itself passes, louder and quieter are treated alike, a wider tolerance never adds a failure, and two levels below the floor always pass.
- **The grid:** snapshots cover the chosen beats with no gap or overlap, and bands cover the chosen frequencies the same way.
- **Fill:** a cell that was not erased keeps its byte.
- **Storage:** rounding to a byte moves a level by at most 0.25 dB inside the stored range, and decoding an encoded file returns the same levels.
