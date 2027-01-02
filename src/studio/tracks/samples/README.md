# Sample credits

This repository is public, so every recording in it needs an origin and a licence that allows sharing the file itself. Add the row here in the same commit as the file.

## What may be committed

| Where the sound comes from | Commit it? |
| --- | --- |
| Ripped or cut from someone else's song, stems included | ❌ Never. Editing it doesn't change that |
| Sounds that ship with a DAW or a sample pack, such as Ableton Live's Core Library | ❌ No. [Ableton's licence](https://www.ableton.com/en/legal/end-user-license-agreement/) allows them inside your music, not as files to pass on |
| CC0 or public domain | ✅ With a row below |
| CC BY | ✅ With a row below that names the author, links the licence and says what changed |
| CC BY-NC, CC BY-ND, "free download" or no licence stated | ❌ No |
| Made here, by the synth or a model | ✅ With a row below that says how |

Git ignores all new audio, so nothing gets in by accident. Once a recording has its row, add it with `git add -f`.

Recordings that can't be shared stay outside the repository, in `~/Music/Perception/<song>/Media`, with a `CREDITS.md` beside them.

## Credits

| File | Origin | Licence |
| --- | --- | --- |
| `dubstep-kick.wav` | [Dubstep Kick 1](https://freesound.org/people/mrbossosity/sounds/773544/) by mrbossosity on Freesound. Ogg preview converted to mono 48 kHz WAV, with EQ and short fades | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `dubstep-snare.wav` | [Dubstep Snare #2 - Beefy](https://freesound.org/people/mrbossosity/sounds/774955/) by mrbossosity on Freesound. Ogg preview converted to mono 48 kHz WAV, with EQ and short fades | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `airlock-comms.wav` | Made here on 2026-12-08: [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) text to speech, run on this Mac, voice `bf_emma`, saying "Airlock nine depressurizing. Hull resonance nominal. Engaging spectral lock.", then a high-pass, compressor and loudness pass | The model is [Apache 2.0](https://www.apache.org/licenses/LICENSE-2.0) |
| `cryo-whisper.wav` | Made here on 2026-12-08: [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) text to speech, run on this Mac, voice `af_nicole`, saying "Sector nine... cryogenic seal open... drifting past the outer hull...", then a high-pass, compressor and loudness pass | The model is [Apache 2.0](https://www.apache.org/licenses/LICENSE-2.0) |

## Origin not recorded yet

These were committed without a note of where they came from. Whoever made or found them: move them to the table above.

- `808-boom.wav`, `808-clap.wav`, `808-hat.wav`, `808-kick.wav`, `808-open-hat.wav`, `808-snare.wav`
- `ai-sam.wav`, `ai-whisper.wav`
- `bc-glitch.wav`, `bc-swell.wav`, `bc-tail.wav`, `elise-motif.wav`
- `ai/scrap-2.wav`, `ai/stutter-4.wav`, `ai/zap-6.wav`, each with a signed C2PA note saying Claude provided the file, and `ai/glass-d4.wav`, which has none
- `../takes/`: 6 recordings of a model playing a track's notes, made by [prompt-take.sh](../../../../scripts/make/prompt-take.sh) and named after the prompt. Which model played each one wasn't noted
