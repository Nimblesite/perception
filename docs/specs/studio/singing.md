# Singing: say a line, hear it sung

Speak or type a line and Perception sings those words in the song's key, meter and tempo, on a track of its own. The vocal is an ordinary sample patch, so effects, the mix, recording and grain clouds take it like any other sound.

## The box sings [SINGING-DESK]

Singing is a target of the one prompt box, not a second input. **Sing…** in the View menu, or **Sing** beside Prompt and Agent in the box, aims it. Aimed at singing:

- the words in the box are the lyrics. They go straight to the singing model, so no agent is needed.
- three choices show: voice, melody and model.
- the line starts at the song's start marker.

The model runs as its own process. The window, the render clock and the audio device never wait for it. **Stop** ends it, also when an agent asked for the line. One line is sung at a time. When it is ready it lands as one edit with one Undo. A line is refused, and the song left alone, when the model fails, when the tempo changed meanwhile or when another song was opened. A song that is already playing plays the new vocal from its next Play.

An agent sings through the `sing` tool, with the same four choices stated: words, melody, voice and model [SINGING-TOOL].

## The melody [SINGING-MELODY]

| Source | What is sung |
| --- | --- |
| A track | Its tune from the start marker, one note a syllable: the highest of notes struck together, ending at any rest longer than four beats |
| Made up | Chord tones on the beat and scale steps between, in the key and chords the song's own notes spell ([SYNTH-ADVANCED-NEURAL]) |

A note module's melody ([LIVE-NOTES-MODULE]) is sung once its notes are recorded to its track. Spare notes slur onto the syllable before, and missing notes split the longest. The melody moves by whole octaves to sit near the singer's speaking voice.

One line lasts at most 18 seconds [SINGING-LENGTH], because the renderer holds a note, with its ring, for 20.

## The vocal's track [SINGING-TRACK]

The first line adds a track called Vocal, cabled to Master, whose patch plays the clip through a small stereo room. Singing again from the same beat gives that track the new take and keeps its patch, gain and pan. Another beat gets another track. Clips are kept in `<song>/vocals/`, one file each, because Undo can bring an older one back.

## Your recording [SINGING-TAKE]

While the box is aimed at singing, the microphone's take is kept in the same folder, on this machine only. Aimed anywhere else, nothing is recorded to a file. **My voice** sings from the stretch of that take the words are in. Correcting a misheard word keeps the recording. Typing a different line does not, and a stock voice sings instead.

## Voices [SINGING-VOICES]

My voice is whoever spoke the line. The four stock voices (Heart, Emma, Michael, George) are synthetic ones from Kokoro 82M, Apache 2.0. There are no singers, celebrities or other people's recordings to choose, and none is to be added.

## The models [SINGING-MODELS]

| | Quick (`own-voice`) | SoulX-Singer (`soulx-singer`) |
| --- | --- | --- |
| How | Finds each sound in the recording, holds the vowels for their notes and gives them the melody's pitch | Sings the text from the melody in the voice of a short sample |
| Keeps | The speaker's own sounds and accent | The speaker's timbre |
| Licence | WORLD: modified BSD. Charsiu aligner: MIT | Apache 2.0, code and weights. Its authors do not say where the training vocals came from |
| A 12.2 s line, from a cold start, on a 4-core cloud Xeon with no GPU | 8 to 10 s | 95 s |
| Median pitch error against the melody | 0.3 to 0.8 cents | 2.7 to 8.3 cents |
| Median onset error against the notes | 10 to 26 ms | 20 to 34 ms |
| Words a recogniser got wrong | 0 with Michael, 25% with Heart | 0 to 12.5% |

Measured with `measure.py` on one eight-word line in A minor and C minor: two stock voices for each (Michael and Heart). Onsets come from the aligner, which sometimes misplaces a nasal such as the end of "morning", so its worst cases are not reliable. With Heart, the recogniser hears Quick's last words, "finds us", as "finds the last". Michael is the default stock voice for that reason. No Mac or graphics card has been measured.

Neither model sings live. Quick is faster than the line lasts, so a line sung ahead of the playhead is ready in time.

Looked at and left out: YingMusic-Singer-Plus, whose repository includes an autoencoder under the Stability AI Community License, and YingMusic-Singer, whose weights are non-commercial. No released model with clear licences was found that turns speech into singing in one step.

## The adapter [SINGING-ADAPTER]

`src/toolchain/models/singing/sing.sh <model> <events file> <out.wav>` reads the protocol of `events.py`: `context`, whose notes are the melody, `lyrics` {text}, `voice` {id} or {recording, words, from, until}, and `prompt` {seed}. It writes a mono 48 kHz WAV and prints one `clip` line with the beat it starts on. A refusal is one plain line on standard error. `install.sh` fetches the aligner and stock voices at pinned hashes, and `install.sh soulx` SoulX-Singer too. `--singer <program>` points Studio at another adapter that answers the same way, which is also how a hosted model joins.
