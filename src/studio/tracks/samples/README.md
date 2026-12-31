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

## Origin not recorded yet

These were committed without a note of where they came from. Whoever made or found them: move them to the table above.

- `808-boom.wav`, `808-clap.wav`, `808-hat.wav`, `808-kick.wav`, `808-open-hat.wav`, `808-snare.wav`
- `ai-sam.wav`, `ai-whisper.wav`, `airlock-comms.wav`, `cryo-whisper.wav`
- `bc-glitch.wav`, `bc-swell.wav`, `bc-tail.wav`, `elise-motif.wav`
- `ai/`: 11 files. Ten carry a signed C2PA note saying Claude provided the file; `ai/glass-d4.wav` has none
