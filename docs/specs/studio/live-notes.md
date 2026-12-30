# AI notes [LIVE-NOTES]

AI notes is a module that writes MIDI while the song plays. A musician drags it from the module list onto anything that makes sound, and a note model plays that sound in time with the song, from words.

```mermaid
flowchart LR
    Words[Prompt] --> Conductor
    Song[Tempo, meter, key, the other tracks' notes] --> Conductor
    Conductor <-->|a bar at a time| Model[Note model]
    Conductor -->|plan: notes and control moves by frame| Player[Song renderer]
    Player -->|play head| Conductor
    Player --> Sound[Any sound source]
    Conductor -->|state, bars ahead, late bars| Card[Module's card]
    Player -->|notes heard| Clip[Record to clip]
```

## The module [LIVE-NOTES-CARD]

- **Drag it on.** While it is in hand, every module that makes sound of its own (oscillators, grain clouds, samples, struck, bowed and blown models, plug-in instruments) wears a ring, and the one a drop would snap to says so. A click in the list puts it on the selected sound source, or the first.
- **One to a track.** It belongs to the track, is saved with the song and docks beside its source with a dashed note cable. It is no node of the audio graph, so it never changes the patch's sound. A second drop replaces it.
- **It shows its work.** The card says what the module is doing in words and draws the plan as a piano roll: a bar behind the play head and three ahead. A repeated note is hollow.
- **Words come from the one prompt box.** The card opens it, aimed at this module; it has none of its own.

## Playing in time [LIVE-NOTES-CONDUCTOR]

- **The sound never waits.** The model runs in its own process. The renderer only reads the newest whole plan between blocks ([LIVE-NOTES-RENDER]); a torn or older plan is ignored.
- **Bars land on bar lines.** Each phrase is placed by frame from the project's own tempo and meter, across loop passes and a play that begins inside a bar.
- **Two bars ahead.** The conductor keeps two bars written beyond the one sounding. Before the first phrase arrives the track's own clip plays; from then on it rests.
- **Late.** A bar that misses its line goes into the next open one, and the gap repeats the last phrase, shown hollow and counted as late. Nothing is ever filled in by a rule and shown as the model's. Only two slow bars running make the conductor aim further ahead.
- **A slow start.** The clock reads 0 until the song starts, however long an instrument takes to be made. The model writes on, OSC is heard, and both end with Studio. Once the song has started, a clock that stands still for 20 seconds ends the play, and the card says so. A model that has not answered five seconds after the play ends is stopped.
- **A wrong bar.** A chat model's answer is checked whole against the bar that was asked for. One that is nearly right costs that bar, never the model.
- **Failed.** A model that stops says why on the card, and is started again at the next change or Play.
- **Steering.** The card's prompt opens Studio's one prompt box. With no agent chosen, the words go to the note model as they are. A new prompt, range or density takes effect at the first bar the model can still reach; the bars before it play as planned.

## Models [LIVE-NOTES-MODELS]

A model is one adapter in `src/toolchain/models/midi`, talking lines of JSON; Studio names it by id and knows nothing else about it.

| Id | Model | Runs | Licence |
|----|-------|------|---------|
| `midi-llm` | MIDI-LLM 1B | on this computer | Llama 3.2 Community License |
| `chat` | any chat model behind an OpenAI-style address, Ollama's when none is given | on this computer or hosted | the model's own |

`make _note-models` installs MIDI-LLM. A hosted model's key comes from the environment, never from a project or a log.

**Held to the song.** The model chooses among the notes that fit: the project's key as its notes spell it, the module's range, its shortest note and how many may sound at once. MIDI-LLM may rest a whole bar, but not two running, and a pitch it keeps repeating grows less likely, because a small model that starts repeating a note never stops by itself. The choice among them is the model's own.

## Control moves

The musician ticks which instrument controls the model may turn. A move is the same checked edit as `/track/<n>/instrument/<control>` ([DAW-OSC-ADDRESS]). MIDI-LLM writes notes only; the chat model writes both.

## Edits and tools [LIVE-NOTES-EDITS]

Everything a hand can do to the module is one of the project's typed edits, checked, saved and undone like any other. The agent behind the prompt box has the same edits as tools: `attach_notes`, `detach_notes`, `steer_notes`, `pick_note_model`, `shape_notes`, `switch_notes` and `record_notes`.

## Recording [LIVE-NOTES-RECORD]

Record keeps the last pass the module played as the track's own notes, over the beats it played, and switches the module off so each note is heard once. One undo brings it back. Render Song plays clips, never a model, and says so while a module is on.

## Other apps over OSC [DAW-OSC-PEERS]

While the song plays, a small process beside the conductor holds the UDP sockets, because Osprey has none yet ([osprey#461](https://github.com/Nimblesite/osprey/issues/461)).

- **In**, on this computer only, port 9000: the project addresses, and `/track/<n>/notes/prompt <words>` and `/track/<n>/notes/on <0 or 1>`. The newest message for each address is applied once a display frame; a run of messages is one undo step.
- **Out**, to `NOTES_OSC_TO`: `/track/<n>/note <pitch> <velocity> <seconds>` and `/track/<n>/instrument/<control> <value>`, in bundles sent a quarter of a second early and stamped with the time they sound.
- A port in use, an address that cannot be reached or a conductor that fails is said in Studio, once; the other direction goes on.

## Measuring [LIVE-NOTES-MEASURE]

`scripts/make/notes-take.mjs` plays a project at a sound card's pace and writes the audio, a MIDI file for each module and a report: distance from the grid, share of notes in key, late bars and speed against real time.
