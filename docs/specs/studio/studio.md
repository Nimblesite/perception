# Perception Studio [DAW]

## 🚨 CRITICAL: SYNTH TRANSPARENCY [DAW-TRANSPARENCY] 🚨

**ABSOLUTE INVARIANT. THE USER CAN SEE EVERYTHING THAT MANIPULATES A SIGNAL, IN THE UI.**

- **Every stage that changes audio is a node or a control the user can see** on the Timeline, the Routing page or a Track patch: every module, cable, gain, pan, EQ, compressor, limiter, reverb and effect. If it touches the signal, the user can see it, select it, change it and remove it.
- **There is no hidden processing. None.** The engine adds no limiter, no clipper, no soft clip, no tanh, no normalisation, no automatic gain, no ceiling, no dither and no make-up gain of its own, anywhere: not on a track, not on a bus, not on Master, not on Play and not on Render.
- **Master passes exactly what reaches it.** Master has no processing unless the user puts it there. A user who wants a limiter on Master adds a limiter module to Master, where it is shown like any other module.
- **What the user hears and what is exported is the graph's own output, untouched.** Code that alters the signal anywhere the UI does not show breaks this invariant. It is a defect. Remove it from the code, and never document it as a feature.

## 🚨 CRITICAL: PLAYING AND RENDERING BOTH RUN THE ENTIRE AUDIO GRAPH, AND ITS OUTPUT IS MASTER [DAW-GRAPH-OUTPUT] 🚨

- **Playing and rendering both spin up the entire audio graph:** every track with its patch, every cable, every bus and Master, running together block by block ([DAW-RENDER-PLAY]).
- **That graph has exactly one output, and it is the Master channel.** Nothing else ever leaves the graph.
- **Playing** sends Master's output to the speakers. It writes no file ([DAW-TRANSPORT-LIVE]).
- **Rendering** dumps Master's output to the export file. It plays nothing ([DAW-RENDER-MASTER]).
- No track, note, bus or stem is ever played, rendered or exported on its own.

## 🚨 CRITICAL: A TRACK IS NOT A CHANNEL [DAW-TERMS] 🚨

These words mean exactly this in the app, the specs, the designs and the code. Never use one for another.

- **Track ([DAW-TERMS-TRACK]).** A row on the Timeline, holding its notes if it has any. Tracks run **top to bottom**, and each track's roll runs **left to right** in time.
- **MIDI clip ([DAW-TERMS-CLIP]).** A named stretch of notes and envelopes. A track places clips along its row, and one clip can be placed many times ([DAW-CLIPS]).
- **Patch ([DAW-TERMS-PATCH]).** What makes a track's sound. **A track and a patch are one to one:** every track has exactly one patch, and every patch in a project belongs to exactly one track. The patch generates the sound on its track and sends the audio out of its output, the **Audio Output**. **A patch never has more than one audio output. It can also have one MIDI output**, the **MIDI Output**, which is optional and which most patches leave out ([STUDIO-PATCH-OUTPUT]). A patch that makes only MIDI has no audio output, so its track has no channel.
- **A patch is also a plug-in ([DAW-TERMS-PLUGIN]).** **The same patch works by itself as a self-contained VST3** in another DAW, with no track, bus, song or Studio around it ([STUDIO-VST](vst3-instrument.md)). So nothing in a patch may depend on the project it sits in.
- **Channel ([DAW-TERMS-CHANNEL]).** **An audio stream.** Inside, one channel holds two **signals**, left and right, or more: stereo is one channel, not two. A track's audio output is a channel, a bus is a channel and Master is a channel. The synth library and audio file formats count the signals and call that number a channel count: a "two-channel" WAV is one stereo channel here ([SYNTH-GRAPH-CHANNELS]).
- **Bus ([DAW-TERMS-BUS]).** **A channel with no track.** It carries signal from one channel to another. It has no row on the Timeline, no notes and no patch. Buses are how signal is split and joined across tracks. A bus can hold effects, such as an EQ, a compressor or a reverb. They are modules on the bus, not a patch. Never call a bus a group or a return.
- **Master ([DAW-TERMS-MASTER]).** **The last channel.** Every path ends there, and it is what the user hears and exports ([DAW-GRAPH-OUTPUT]). A project has exactly one. It has no track and no patch, and it can hold effects as a bus can.
- **Cable ([DAW-TERMS-CABLE]).** **What joins one channel to another**, from an output jack to an input jack, with its own level. A **send** is only a second cable from the same output. It is not a separate kind of thing ([DAW-MIX-CABLES]).

```mermaid
flowchart LR
    subgraph Timeline["Timeline: tracks, top to bottom"]
        T1["Track 1 = patch 1"]
        T2["Track 2 = patch 2"]
        T3["Track 3 = patch 3"]
    end
    T1 -- cable --> B1["Bus: no track"]
    T2 -- cable --> B1
    T2 -- cable --> B2["Bus: no track"]
    B1 -- cable --> M["Master"]
    B2 -- cable --> M
    T3 -- cable --> M
```

Track 1 and track 2 are joined on the first bus. Track 2 is split between two buses.

| Say | Never say |
| --- | --- |
| A song has 19 tracks, 3 buses and Master, so 23 channels | A song has 23 tracks |
| A bus | A bus track, a group, a return |
| A second cable to the reverb bus | A send object, a send slot |
| The left and right of a channel | The two channels of a track |
| Open the track's patch | Open one of the track's patches |
| The patch's audio output | One of the patch's audio outputs |

**Songs get big ([DAW-TERMS-SCALE]).** Expect 30 or more channels. Every page that shows tracks, buses or cables must stay readable and quick with 40 tracks and 8 buses, and work at the engine's limit of 64 tracks.

**What the app does not do yet ([DAW-TERMS-GAPS]).** The rest of this document describes the target. Until the [plan's steps](../../plans/studio/studio.md#agreed-designs-design-critique-decisions) land, the app differs in these ways, and nothing new may be built on them:

- A track feeds one bus or Master, stored in its `bus` field, instead of any number of cables. A bus feeds one `output`.
- **The Space** is a built-in reverb with its own send on every track. It becomes an ordinary bus holding a reverb.
- A patch's inner outlets can feed buses directly ([DAW-MIX-BUS-TAP]).
- The Routing page is labelled **Mix** and draws one selected track's path instead of every channel.
- Some tracks play a built-in instrument that is not a patch.
- A clip ([DAW-CLIPS]) cannot be selected, copied and pasted, dragged to another track, resized by its edge or renamed in Studio, and Make Unique and the clip bar are missing. An older project opens with one clip for each track; Split Clip divides it.
- The patch editor offers two Audio Output modules, mono and stereo, and does not refuse a second one. There is no MIDI Output module.

## 🚨 CRITICAL: FERROUI ONLY, FROM RELEASED OSPREY BINARIES [DAW-HOST-FERROUI] 🚨

- **Perception Studio and Perception Modular run on the FerroUI host only.** GPUI is banned: no GPUI host, no GPUI build, no GPUI test, no GPUI fallback.
- **The synth package (`src/synth`) knows nothing about any UI host.** It is UI-agnostic.
- **Every Osprey binary is a released one** ([REPO-SPLIT]): the compiler and its runtimes from brew, scoop, the VS Code extension or the Osprey GitHub release, and FerroUI from the osprey-native release. Nothing is built from or copied out of the ospreylang or osprey-native sources.

Status: in progress. The daw runs on the FerroUI host. It opens a project, shows the Timeline, Mix and patch pages, saves edits into the project file, and plays bars through the engine. The [delivery plan](../../plans/studio/studio.md) records what is verified.

The daw is the [Perception](https://perceptionsynth.studio/) patch studio with a song around it. It opens a project, lets you edit each track's notes, mix and patch, plays it and saves it back to the same file.

## Install on Windows [DAW-WINDOWS-INSTALL]

The [Windows installer](../ci/ci.md) puts Perception Studio in the user's own programs folder, without an administrator, and adds it to the Start menu. It installs no song ([DAW-PROJECT-START]), and installing again or uninstalling leaves the user's songs alone. Studio runs in the FerroUI host. It opens, edits and saves songs and renders them to WAV with nothing else installed. Not on Windows yet: live Play, VST3 plug-ins, AI instruments, singing and the prompt box's microphone, whose helpers run only on macOS.

## Install on macOS [DAW-MACOS-INSTALL]

The [Mac installer](../ci/ci.md) is a disk image: drag **Perception Studio** to Applications and open it from Spotlight. From a checkout, `make studio` builds the same app and installs it. It installs no song ([DAW-PROJECT-START]). Set `SONG=<project.pcp>` to open a project after installation.

## Install on Linux [DAW-LINUX-INSTALL]

The [Linux installer](../ci/ci.md) is a `.deb` package for 64-bit x86_64 Debian and Ubuntu (`sudo apt install ./Perception-Studio-linux-x64.deb`). It installs Perception Studio under `/opt/perception-studio`, links `/usr/bin/perception-studio`, and adds a desktop entry and application icon. It installs no song ([DAW-PROJECT-START]), and upgrading or uninstalling leaves the user's songs alone. Studio runs in the FerroUI host, opens, edits and saves songs and renders them to WAV with nothing else installed. Not on Linux yet: live Play, VST3 plug-ins, AI instruments, singing and the prompt box's microphone, whose helpers run only on macOS.

## Built around the person using it [DAW-HUMAN]

Each screen serves one task: writing a part, hearing it, mixing it or routing it. Each rule below is checked in the app.

- **A screen holds what its task needs.** Timeline is for notes, Routing for the mix and where sound goes, Track patch for the sound itself. An element stays only if it does something or tells the user something they act on. Captions that repeat a title, controls that do nothing yet and pointers to another panel are removed.
- **A value is changed where it is shown.** A slider, a note or a cable is edited in place. No screen asks the user to go somewhere else to change what it displays ([DAW-INSPECTOR]).
- **Every command is in the menu bar, with a shortcut** ([DAW-KEYS]). The canvas keeps only what is used all the time: the page tabs and the transport. Nothing can be done with the pointer only.
- **The user's habits come first.** Shortcuts follow a keymap the user chooses or writes, so hands trained on another studio keep working ([DAW-KEYS]).
- **Targets fit a hand.** A socket, a fader or a key is large enough to hit without aiming, and a control under the pointer wins over artwork that overlaps it.
- **The app says what it is doing.** The footer names what is sounding and the last thing that happened. A failure says what failed in the user's terms and leaves the work as it was.
- **Nothing is lost by exploring.** A page with nothing to show says so. Leaving a page saves what changed, or keeps the page open and says why.
- **One look, one set of controls.** Every control is drawn in the Perception skin on a dark canvas, whatever the system's appearance, and every panel uses the controls of [DAW-CONTROLS]. A control that looks like it came from another app is a defect.
- **Everything undoes.** Undo and Redo are standard editor commands and reach every edit on every page: notes, mix, routing, patch modules, cables and parameters. One user action is one undo step.

## Infinitely modular [DAW-MODULAR]

A patch holds any number of modules and cables, a track has exactly one patch ([DAW-TERMS-TRACK]), and a project has any number of tracks, buses and cables between them. A bus can feed another bus.

- **A module has fixed ports ([DAW-MODULAR-PORTS]).** Each module has a fixed set of inputs (audio, MIDI, control) and a single audio output, plus MIDI or OSC outputs where it makes them. The number of modules and cables is unbounded; a module's ports are not.
- **An output fans out by itself ([DAW-MODULAR-FANOUT]).** A single output can feed any number of inputs. The user drags cables from the same output to each input they want, and every one receives the same signal. Splitting a signal needs no Split module, no extra step and no loss of level.
- **Only what reaches the Audio Output sounds ([DAW-PATCH-HEARD]).** A patch can hold any number of modules, but none of them does anything until its audio is cabled, directly or through other modules, to the patch's Audio Output. Unwired modules are silent and cost nothing.
- **Every channel has the project's layout ([DAW-MODULAR-LAYOUT]).** Every channel ([DAW-TERMS-CHANNEL]: a track's audio output, a bus or Master) holds as many signals as the project's layout sets: two for stereo (the default), and more for 5.1, 7.1 or any other. Changing the layout changes it everywhere. A feature is a module, a command or a store, never a special case in one screen.

### The project is a graph [DAW-GRAPH]

**The project is one graph of cables. A patch is a subgraph.** Its nodes are tracks, buses, Master, the modules inside every patch and the effects on buses and Master. Its cables carry audio, MIDI and OSC. A patch is a graph of the same kind nested inside a track node: its inputs are the track's inputs, and its Audio Output is the track's output. There is no fixed mixer strip and no per-track pipeline.

```mermaid
flowchart LR
    subgraph Keys["Track: Keys (its patch is a subgraph)"]
        direction LR
        KIn["MIDI input"] --> Osc["Oscillator"] --> Flt["Filter"] --> KOut["Audio Output"]
        Osc --> Flt2["Delay"] --> KOut
    end
    subgraph Kick["Track: Kick (its patch is a subgraph)"]
        direction LR
        DIn["MIDI input"] --> Hit["Drum"] --> DOut["Audio Output"]
    end
    KOut --> Pads["Bus: Pads"]
    KOut -- "second cable, −6 dB" --> Reverb["Bus: Reverb"]
    DOut --> Master["Master (project layout)"]
    DOut -. sidechain key .-> Pads
    Pads --> Master
    Reverb --> Master
```

- **Tracks are where sound starts.** A track originates audio from its patch. It can also take inputs: MIDI (its own notes, another track's MIDI, a live keyboard or OSC control) and audio (another track's output, a sidechain, a live instrument).
- **Every track can go anywhere.** Audio and MIDI tracks alike can be cabled to any other node that accepts them: a bus, another track's input, a sidechain or Master. A track is not tied to a fixed strip.
- **Master is the graph's one output ([DAW-GRAPH-OUTPUT], [DAW-MIX-MASTER]).** Every route ends there. Master carries the project's channel layout (stereo by default) and processes nothing unless the user adds modules to it ([DAW-TRANSPARENCY]).
- **A patch is a subgraph ([DAW-GRAPH-SUBGRAPH]).** Its modules run in the same block loop as every bus and Master. A patch is never run on its own and mixed in later.

- **A patch has an Audio Output, not a master.** A patch's sound ends in one **Audio Output** module ([STUDIO-PATCH-OUTPUT]). There is no "Master" module inside a patch. A new track starts with a cable to Master. The user can unplug it and cable the track to any buses instead ([DAW-MIX-CABLES]).
- **A patch has inputs.** A patch can declare audio inputs and MIDI inputs as modules of its own. What arrives on them (the track's notes, another track's audio, a sidechain, a live instrument) is whatever is routed to them, and the patch decides what to do with it by its cables. A patch that ignores an input simply leaves it unwired.
- **Routing is cables.** Sound and control go only where a cable takes them, and every cable is shown, including a new track's first one to Master.

## Controls [DAW-CONTROLS]

Every panel uses the same small set of controls, drawn as the design draws them: the toggle, the dial, the slider, the menu and the button. A parameter looks and behaves the same in a module's card, in the inspector and in the Patch Controls panel.

- **Dial ([DAW-CONTROLS-DIAL]).** A number is a round dial with its value beside it. Press on the dial or the number, hold, and move the pointer up to raise the value or down to lower it. The pointer's sideways movement does nothing, so the hand can drift. Holding Shift moves in fine steps. Double-press returns the default. The number can be typed. The arrow keys step it when the dial has focus. The dial shows its value as an arc from the minimum, and its unit beside the number.
- **Slider.** A number can instead be a horizontal or vertical slider where a length reads better than an angle: a fader in the mixer, a cable's level, a position in time. It is set by a press or a drag along its length and has the same fine step, default, typing and arrow keys as the dial.
- **Toggle, menu, button.** An on/off value is a toggle. One choice from a few names is a menu showing the current name. An action is a button named for what it does.

A text box that reformats while the user types, a control that only points at another panel, and a platform-styled widget in place of one of these are defects.

## Accessibility [DAW-ACCESS]

Every command and every control can be used without a pointer, without sight and without sound.

- **Keyboard.** Every control takes focus, shows that it has it, and is operated by the keyboard. Tab order follows reading order. Every command has a shortcut and is in the command palette ([DAW-COMMANDS]).
- **Assistive technology.** Every control reports its role, its name, its value with its unit, and its state to the platform's accessibility interface, and every change is announced. A control drawn on the canvas reports the same as a platform control would.
- **Seeing.** Text and controls keep a contrast of at least 4.5 to 1. Nothing is told by colour alone: a cable's kind, a selected track and a playing transport each also have a shape, a label or a position. The app follows the system's larger-text and reduced-motion settings.
- **Hearing.** What is sounding is always shown as well as heard: the transport state, the position and the meters.
- **Targets.** A target is at least 24 points across.

## Commands [DAW-COMMANDS]

Everything the daw can do is a **command**: a stable name, a title, its arguments and whether it can run now. One list of commands feeds the menus, the shortcuts ([DAW-KEYS]), the command palette and automation, so a command added once appears in all four.

- **Command palette.** A shortcut opens a box in the middle of the window, as in VS Code. Typing filters the commands by any part of their title, Return runs the highlighted one, and Escape closes it. Each row shows the command's shortcut. A command that needs an argument asks for it in the same box (a track, a bus, a number). A command that cannot run now is listed but not on offer, and running a command closes the box. Built so far: the list (`StudioCommands`, the only one: the menu bar and the Perception Studio keymap are made from it), and the palette under View → Command Palette… (Cmd+Shift+P) with filtering, keys on every row and the first match highlighted. Not yet: arguments asked for in the box, and Return on the highlighted row confirmed in the window.
- **Stacks.** A stack is a command made of other commands: a name, a title, its own parameters and an ordered list of steps, each a command with its arguments. A step's argument is a fixed value or one of the stack's parameters, so "New bus, cable the selected track to it" is one command that asks for a level. A stack may contain stacks; one that would contain itself is refused when it is defined, with the reason. A stack is one step of undo. It stops at the first step that is refused, says which step and why, and leaves the project as it was before the stack began. Stacks are kept in a file the user can edit, checked on loading the way a keymap is, and they appear in the palette, in the menus and to an agent like any other command.
- **Shortcuts.** A shortcut runs a command, plain or stacked, with or without arguments ([DAW-KEYS]). So one key can run one command, one command with a fixed argument (cable level to −6 dB), or a whole stack.
- **For an AI agent.** The same commands run from outside the window: by name with their arguments, one line in and one line out saying what happened or why it was refused. The list of commands with their arguments and current availability can be read the same way, so an agent can discover what it may do. A command run this way goes through the same checks and the same undo history as one run by hand.

## Errors [DAW-ERRORS]
- **One list.** Every failure in the app goes on one list: opening, saving, playing, rendering, plug-ins, AI, voice, the clipboard. Each entry says where it came from, its whole text, when it last happened and how many times. A repeat is counted and moves to the top. The list keeps the newest 100 and starts empty each session.
- **Always in reach.** While the list has entries, a red button beside Prompt says how many; the **Errors…** command (View menu, palette, shortcut) opens the list from any page, and from a track's patch window. The status line shows a failure in red.
- **Copy.** Each entry opens to its whole text with a Copy button, and Copy All takes the list. Copied text holds the time, the source, the message and the platform. The home folder is written `~`.
- **Clear** empties the list.

## Storage [DAW-STORE]

Where a project is kept is a pluggable layer behind one interface: open, save, list and history. The project model does not know which store is in use.

**Persistence is an abstraction ([DAW-STORE-ABSTRACT]).** Nothing outside the store reads or writes a project directly. The editor, the engine and the commands open and save through the store interface. The store is an effect, so a test or the app can swap it. **Not built yet:** today the daw calls `SongFiles` and the background saver directly. Putting them behind the store interface comes before any second store is added; the git history below is a log of the JSON store, not a second store.

- **JSON file.** One project file on disk ([DAW-PROJECT]). This is what ships today.
- **Database.** The project as rows, for large projects and shared libraries.
- **Git.** Every edit is logged to the song's own git history ([DAW-STORE-GIT]). It is seen and gone back through on the History page ([DAW-STORE-GIT-BROWSE]). Branches are not built yet.

### Git history [DAW-STORE-GIT]

Every finished edit in Studio ends up in a git repository that belongs to that song alone, with no button to press. What is in memory is the song; the disk and git follow behind it, and neither the window nor the player waits for them.

- **Where it is.** Beside `My song.pcp`, in the song's own folder: `My song/history/song.git`. It is a bare repository with no remote, holding one file, `song.json`. Studio names that repository in every git command, so a repository around the song is never read or changed, and the history folder tells it to ignore the history. Studio never pushes.
- **Reading it.** `git --git-dir "My song/history/song.git" log -p` shows every change with its diff.
- **History page ([DAW-STORE-GIT-BROWSE]).** The fourth tab (Cmd+4) shows how the song changed over time, from its newest 1,000 versions.
  - **All versions.** One bar for each along the top, as tall as it changed much, coloured by how it came about: by hand, by a prompt, outside Studio, or by Undo, Redo or going back. A press on a bar goes to that version.
  - **Tracks.** Below, a column for each version in view and a row for the song and each track or bus that ever changed. A lit square means that version changed that track; more changes fill more of it. Each day is named where it begins.
  - **One version.** Press a column, or walk with Left, Right, Home and End or Older and Newer. The panel says when it was made, how, the prompt behind it word for word, and what it changed. Looking changes nothing.
  - **Going back.** "Go back to this version" (Cmd+Shift+B) puts the whole song as it was then. It is an edit like any other: one step of undo, logged as `Went back: …` on top, so no version is ever lost.
  - **Kept current.** `daw history` commits waiting edits and prints the log, `daw version` prints one version's project, each in a process of its own. The page reads again after every edit the saver takes.
- **Handing over ([DAW-STORE-GIT-HAND-OVER]).** A finished edit (a dial let go, a note moved, an undo, a patch change, a prompt's edit) goes on a queue in memory. One delivery at a time takes the queue to `daw keep`, a process of its own, which writes the project file and logs the edits. A slow disk makes the queue longer and nothing else. If the saver cannot take an edit, Studio writes the project itself and says that the edit is not in the history.
- **Journal ([DAW-STORE-GIT-JOURNAL]).** Each edit is a complete file on disk before git is involved. If Studio, the saver or git is killed at any point after that, the next saver, at the latest when the song is next opened, commits what was left. The last line of a commit message (`Edits: 12-18`) names the edits it holds, so none is logged twice.
- **Debounce ([DAW-STORE-GIT-DEBOUNCE]).** A commit is made 1.5 seconds after the last edit, or 10 seconds after the first when edits keep coming. It runs at the lowest priority in a process that outlives Studio, so quitting loses nothing already handed over. [debounce.mjs](../../../scripts/make/debounce.mjs) proves the times by the clock with the real saver and git: one edit, eleven quick presses of a mute, edits that never pause, and another program writing between them. Edits by hand in one pause share a commit; so do the edits of one prompt. What another program changed is logged alone, when the song is opened.
- **Messages ([DAW-STORE-GIT-MESSAGE]).** The message is worked out from the song before and after each edit, never by an AI: `Bass: cutoff 400 Hz to 1.2 kHz`, `Keys: C4 at beat 3 moved to beat 3.5`, `Undo: Tempo 128 to 120 BPM`.
- **Prompts ([DAW-STORE-GIT-PROMPT]).** Every prompt sent, to the agent, to AI notes or to be sung, is in the history, word for word as it was typed or spoken, in the message of the commit that holds its edits. A prompt that changes nothing, fails, is refused or is stopped gets a commit of its own that says so. The words are kept as they are, so a password typed into a prompt is in the history too; Studio's own agent key never is.
- **Layout ([DAW-STORE-GIT-TEXT]).** The copy in git has one note, dial, cable or field on each line, so a diff shows what changed and two edits to different things touch different lines. Tracks and buses are known by their names and modules by their numbers, which is what a later merge will match on. It decodes to exactly the same project.
- **Audio.** A sample is a path in the project, so the history holds the path and never the audio. Recordings will follow the same rule: files beside the song, named in the project.
- **Changed elsewhere ([DAW-STORE-MERGE]).** Another program, such as an AI agent, may write an open song. Before saving, the saver compares the file with what Studio last wrote. If someone else changed it, their version goes into the history first ("Found on opening"), and Studio's edit is then put onto it. Changes to different things are both kept: tracks, buses, modules, dials, clips and envelopes are matched by name or number, and notes and cables one by one. Where both changed the same thing, the file has Studio's, the other is in the history, and the status line names it. Save never writes over a change it has not seen. A file that is no longer a song is copied into the history folder before it is replaced.
- **Old copies ([DAW-STORE-MERGE-BASE]).** Another program may read the song, take its time and write its copy back after Studio has saved more. What the copy still says of the older song is not a change: its changes are counted from the version in the history, waiting edits and the last 12 commits, that differs from it least. So a track heard again stays heard when a program that read the song while it was muted writes a new tempo. The file is put right before Studio reads it, and the copy stays in the history as it was written. A copy with one difference from the song as it is now, or an old version written back exactly, is taken as meant.
- **Shown as they happen ([DAW-STORE-WATCH]).** `daw watch`, a process of its own, looks at the open song's file every 0.7 seconds and ends when another program has changed it, or after a minute, when Studio starts the next. Studio then takes the changes in without opening the song again: the page, zoom, scroll, chosen track and patch window stay, a playing song goes on with its new settings, and the status line says what changed. Renaming, removing, adding or moving a track or bus never stops it: a renamed track sounds on, a removed one falls silent until an undo brings it back, and an added one joins at the next Play. It is one step of undo, and nothing is written back to the file. A half-written file is left until it is whole. While something is being dragged or saved, the changes wait for the next look. Neither Osprey nor the host has a file-change event, so the watcher polls.
  - Only Studio can acknowledge what the window has seen. A separate `daw keep` updates the file and history while leaving the window’s previous version available for merging. If the user moves a marker or presses Save before the next watch, keep both the external notes and the marker. Show both in the open window without a reload.
- **Trouble ([DAW-STORE-GIT-FAULT]).** With no git installed, a locked repository or a full disk, the song still saves. The edits wait in the journal, each a whole copy of the project however many there are, Studio's status line says why once, and they are committed when git works again.
- **Playback ([DAW-STORE-GIT-PLAYBACK]).** Logging changes no sample and misses no block. `make _daw-history-playback` plays a song in real time alone and again while it is edited with a slowed git and a busy disk, and fails if the two differ.

Not covered: macOS and Linux only, because the Windows host cannot hand a process its input yet. A project over 2 MB of JSON is saved by the window itself and not logged. An edit still queued in memory behind a stalled disk is lost if Studio is killed at that moment, and a power cut can lose what the system had not yet written. Renaming or copying a song file starts a new history.

## Keyboard [DAW-KEYS]

Every command has a name, a place in the menu bar and a shortcut. The menus are File (open, save, render), Edit (undo, redo), View (the four pages, Modules, Patch Controls) and Transport (return to start, play and stop the song, loop, previous and next track and bar). There is no command that plays a patch, a track or a note on its own: everything heard is Master ([DAW-GRAPH-OUTPUT]). Plain Space runs the command the keymap gives it, Play and Stop as shipped, on every page and in a patch window, once a press however long it is held. A box that takes text keeps it for typing. A menu shows each command's shortcut beside it, so the menu bar is also the list of shortcuts.

A **keymap** assigns the shortcuts. The daw ships three: **Perception**, **Ableton style** and **Logic style**, the last two following those studios' habits where the daw has the same command (Space plays and stops, Tab or a single letter changes view). The user picks one from the menu, and the choice is kept for the next launch. A keymap is also a file the user can edit: a name and one line per command with its keys. Loading a file checks it first: an unknown command or two commands on one shortcut is refused with the reason, and the keymap in use stays. A command the file leaves out keeps its Perception shortcut, so no command is ever without one. A line may name a stack as well as a plain command, and may give arguments after the name, so the same command can sit on several keys with a different argument on each ([DAW-COMMANDS]).

## One project file [DAW-PROJECT]

A song is one JSON file, and nothing about a song lives anywhere else. Its root holds exactly these ([DAW-PROJECT-ROOT]): `title`, `tempo`, its changes (`tempos`, [DAW-TEMPO-CHANGES]), the time signature (`meterTop`, `meterBottom`), `sampleRate`, the markers (`playhead`, `endBeat`, `loops`, [DAW-TRANSPORT-PLAYHEAD]), `buses`, `tracks` and the shared MIDI clips (`clips`, [DAW-CLIPS-STORE]). Nothing else belongs at the root: there is no master drive, no shared reverb, no intro recording and no sustains. Drive and reverb are modules a user puts in a patch or on a bus. Each track stores its clip placements, gain, pan, the cables from its output and the complete patch it plays. Today those cables are a `bus` name and a `sends` list, and each track stores its own notes instead of placements ([DAW-TERMS-GAPS]). The JSON file is the project; its git history ([DAW-STORE-GIT]) is a record beside it, and deleting that history loses nothing of the song. The project reaches it through the persistence abstraction ([DAW-STORE-ABSTRACT]).

- **Starting ([DAW-PROJECT-START]).** Studio never opens a song the user didn't choose, and no installer carries one. Started without a song, it shows the Timeline with **No song open** and **Open Song…**.
- **Refused project ([DAW-PROJECT]).** A project that cannot be read or fails validation keeps the previous song and is named with its path and validation error in an accessible dialog with **Open Song…** (choose another project) and **Dismiss** recovery action; it never falls back silently to the empty studio patch.
- **One model ([DAW-PROJECT-MODEL]).** [daw.td](https://perceptionsynth.studio/) declares the project. The Osprey types are generated from it. The JSON keys are the typeDiagram field names. The editor and the file both follow this model; neither keeps a parallel format.
- **Patches in the project ([DAW-PROJECT-PATCH]).** Every track has its own patch ([DAW-TERMS-PATCH]). A track still on a built-in instrument ([DAW-TERMS-GAPS]) opens in Perception as one voice node wired to the output. A routed patch opens as its own graph. A patch edited in Perception is written back into its track in the project file. Opening the file again restores the same graph, its pitch and velocity bindings, its cables and its instrument controls ([STUDIO-INSTRUMENT-CONTROLS]).
- **Lossless round trip ([DAW-PROJECT-ROUNDTRIP]).** `SongFiles::encode` writes every key that `SongFiles::decode` reads. A decoded project re-encodes to identical text. A JSON encoding failure is an error, never a `"null"` file.
- **Checked edits ([DAW-PROJECT-EDIT]).** Gain must be 0–4 and pan −1 (left) to 1 (right). A refused edit, or an edit to a track that does not exist, leaves the project unchanged and says why.
- **Saving ([DAW-PROJECT-SAVE]).** Save writes the project at once and says "Saved" only when the file holds it; every other edit is left to the background saver. Save reads its own encoded text back before writing. A project that would not reopen is never written over the old file. A path containing a quote is refused. Studio's background saver ([DAW-STORE-GIT-HAND-OVER]) writes a new file beside the old one and swaps it in, so a crash leaves one whole project or the other. A link, or a file with its own permissions, is written in place.

### Reference audio [DAW-REFERENCE]

A comparison track stores a local WAV path in `audioFile` and a nonnegative starting frame in `audioOffset`. It has no MIDI notes or sends. The reader accepts stereo PCM16 at the project rate with a 44-byte WAV header. A missing file or rejected format stops playback with a reason [DAW-TRANSPORT-REFUSAL].

The recording plays through the track's own patch, so its Gain, filters, switches and envelopes are heard. It enters every module that has an audio input and no cable in any of them, at the first audio input. Audio Output takes it directly only when it is the whole patch, so a pulled cable is silence. A patch with a mono output plays once for the left side and once for the right; a stereo output plays both. The recording has no gate or fade, and notes on its track are not played. A turned knob takes effect at the next block. A rewired patch starts afresh at the song's place [DAW-TRANSPORT-LIVE]. `ReferenceVoice` in [send_renders.ospml](../../../src/studio/src/send_renders.ospml) does this, and the [reference patch journey](../../../src/studio/test/reference_patch.ospml) checks it sample by sample.

Seeking adds the frames elapsed through the tempo map to the stored offset [DAW-TEMPO-CHANGES]. The track keeps its own fader and routing. Compare a reconstruction with this track muted or absent. A mix that includes the reference measures both signals together.

The [tempo journey](../../../src/studio/test/tempo_changes.ospml) checks two successive seeks and a nonzero trim. The [Studio plan](../../plans/studio/studio.md#reference-mix-checks-daw-reference) records a comparison with the source audio.

## Transport [DAW-TRANSPORT]

**Play is real time ([DAW-TRANSPORT-LIVE]).** This is the daw's first requirement: an app that makes the user wait for a render before hearing the song is not usable. Play makes sound at once and keeps making it at the speed the music is written, and the playhead moves with what is heard. Play never renders the range to a file first and plays the file afterwards. Play from the middle of a held note sounds it as it stands there: its age, envelopes and LFO go on, with no new attack. Not yet: the tail of a note let go before the start, held notes behind a note module or an AI instrument, and a free-running LFO, which counts from the start marker.

1. **Range ([DAW-TRANSPORT-RANGE]).** Play runs from the start marker to the end marker. The start marker is the playhead's bar. The end marker is the song's end until the user moves it. Both markers are lines down the lanes with handles on the ruler, and the user drags either one left or right. The end marker is always after the start marker: an end at or before the start counts as the song's end. The markers and the song overview ([DAW-HEADER]) move while the song plays too: taking hold of one silences the song, and letting go plays the new range from the start marker, looping it with Loop on. A whole-song render in progress is left alone.
2. **Loop ([DAW-TRANSPORT-LOOP]).** A Loop toggle in the transport. With Loop on, Play repeats the range from the start marker to the end marker until Stop. With Loop off, Play runs once and rings out. Loop switches while the song plays, without stopping it: switched on, the pass in flight ends at the end marker and the range repeats; switched off, the pass in flight runs past the end marker and rings out. Loop switched on after the last pass has passed its end marker waits for the next Play. Every repeated pass and the last pass equal a single play sample for sample, and the playhead follows what the renderer plays, not the switch.
3. **Live stream.** The app encodes the current project, unsaved edits included, to `<song>/live/project.pcp` beside the engine and runs `daw <project.pcp> <folder> <from-beat> <beats> live|loop`. The engine runs the graph forward block by block ([DAW-RENDER-PLAY]) and prints each block of Master as soon as it is made; the blocks go straight into the audio device adapter (`osprey-vst-worker audio-device`). Nothing is written to a WAV and nothing waits for the range to finish.
4. **Following ([DAW-TRANSPORT-FOLLOW]).** The device answers every block with the frames it has accepted and the frames it has finished playing. While the song plays, every display frame moves the playhead to the beat being heard: the frame clock, held between those two counts ([timeline_geometry.ospml](../../../src/studio/src/timeline_geometry.ospml), `heardSeconds`). The lanes scroll to keep the playhead in view, the piano roll turns its page every two bars, and the position readout shows `bar.beat`. When sound waits, the playhead waits.
5. **Stop** cancels the stream's whole process group at once and puts the playhead back on the start marker. While anything is in flight, Play refuses with "The song is already playing; Stop first."
6. **Refusals ([DAW-TRANSPORT-REFUSAL]).** A refused project never reaches the device: each refusal names its own cause (already playing, no song open, missing renderer, or failing module by card name) and keeps the project; the engine writes its reason to `<folder>/fault.txt` and the app shows it as "Playback failed: …".
7. **Live controls ([DAW-TRANSPORT-LIVE-CONTROLS]).** Each accepted dial or fader movement updates its displayed value and publishes the same value to the playing song. The producer reads the latest complete revision between device blocks. A held note keeps its clock, envelope and compatible processor state through a parameter change.
8. **No hidden level control ([DAW-TRANSPARENCY]).** Play sends Master's output to the device exactly as the graph makes it. Nothing clips, limits or scales it on the way.
9. **Level never stops Play ([DAW-TRANSPORT-OVERLOAD]).** A track, bus or Master that goes past full scale (0 dBFS, a sample beyond ±1) keeps playing. The output clips it the way any audio interface clips, and the meters show it: every track, bus and Master has a level meter, and a meter that passes 0 dBFS turns red and holds red until it is clicked. A loud mix is the user's to see and fix, never a fault, a refusal or a stopped song. The meters are on the Mix page: one in every track's row, every bus's at once in a strip above Master (whichever track is selected, even one routed straight to Master; up to six rows 44 units tall; more share the 290 units above Master, each rail, lamp and click area inside its own row), Master's beside its card and the selected track's bus in the bus inspector. Each shows its level since the last reading, with full scale marked four fifths along its rail. The playing renderer measures every track after its fader and pan, every bus after its EQ, compressor and gain, and Master's two sides, block by block (`Meters`, `Playback::step`), and writes them beside its live controls at the first packet boundary after each 20 ms of audio (`controls.levels`: level, blocks past full scale and name per line, then `end`, so a half-written file is never read); Studio reads them each display frame. A meter turns red when its count of blocks past full scale rises, stays red after Stop and into the next Play, and clears on a click on that meter alone.

**The engine must be faster than real time ([DAW-TRANSPORT-LIVE-SPEED]).** This is not negotiable. Real-time play needs the engine to make every block faster than it plays, with room to spare: at least 1.5× real time on the reference song (17 tracks) on one performance core. On Osprey v0.49.0 with ARC (`fast_span` flat list cursors and chunked delay lines), every project in `src/studio/tracks/` meets this target: `codex-version.json` runs at 11.77× real time live (7.39× minimum headroom, 0.0 ms late) and renders to WAV at 10.96× real time; all 11 tracks run at 2.55×–20.19× live with 0.0 ms late and 2.47×–18.12× WAV export ([every-project-real-time.md](../../reports/every-project-real-time.md)). Any regression below real time is a defect enforced by `make _daw-playback-rate`.

**Playback buffers ahead ([DAW-TRANSPORT-LIVE-SPEED]).** Play never waits on a note it could have made earlier. Notes are made ahead of the playhead, at low priority, and kept on disk (`render/note_cache.ospml`); the live stream joins a prepared note at its current sample, so a note published mid-play changes neither its attack nor its handoff. A truncated or unreadable prepared note is made again, never played.

**Synthesis lookahead and start latency ([DAW-TRANSPORT-LIVE-LATENCY], [DAW-TRANSPORT-LOOKAHEAD]).** Real-time synthesis requires a bounded lookahead buffer ahead of the audio device so the graph can compute blocks without starving the hardware callback. Perception targets **no more than ~5 ms** of lookahead by default (≤ 240 frames at 48 kHz), **and the lookahead is user-adjustable** in Settings: tighten it for responsive live playing on a fast machine, or widen it for heavy patches, spectral/FFT modules, or slower hardware. The first sound follows Play by the configured lookahead buffer plus the device's own output latency (and any module's declared algorithmic lookahead, such as a true-peak limiter or FFT pitch effect). Interactive song playback currently primes the adapter with two Master packets of up to 8,192 frames each (341.33 ms of audio at 48 kHz), flushing each packet and waiting for its receipt before sending another; project loading, rendering and device startup also contribute to the measured Play-to-sound time, and exposing the adjustable setting alongside the ≤ 5 ms default is tracked in the [plan](../../plans/studio/studio.md).

**Faster live playback is deferred ([DAW-TRANSPORT-LIVE-LATENCY]).** Live playback (the device cadence, queue latency and producer priority) must get faster, but that work is not scheduled yet. The VST3 worker's `audio_device_cadence` journey fails on shared runners because its producer stalls past the 20 ms queue; that is recorded here, not tuned, so it carries the `live-latency` label, CI's VST3 job leaves it out, and `build.py --live-latency` runs it alone. New code for it is Osprey, never C++.

**MIDI clock ([DAW-TRANSPORT-MIDI-CLOCK]).** Playing is synchronised with the MIDI clock. The transport is one clock in beats, and audio, the playhead and MIDI all read it.

1. **Sending.** While the song plays, the daw sends MIDI timing clock (0xF8, 24 per quarter note) from the same sample clock that drives the audio, so an external sequencer, drum machine or arpeggiator stays in time with what is heard. Play from the song's first beat sends Start (0xFA); Play from any other start marker sends Song Position Pointer (0xF2, in sixteenth notes) and then Continue (0xFB); Stop sends Stop (0xFC). A loop sends Song Position Pointer at each return to the start marker.
2. **Following.** With external sync on, the daw follows an incoming MIDI clock: Start, Continue, Stop and Song Position Pointer move the transport, and the tempo follows the incoming clock's rate. The tempo shown is the tempo heard.
3. Clock messages are scheduled against the audio device's played-frame count, not against the display or a wall-clock timer, so they do not drift from the audio.
4. The clock source (internal or external) and the MIDI ports are project settings in [daw.td](../../../src/studio/daw.td).

Not built: the daw has no MIDI port access yet.

## Rendering the song [DAW-RENDER]

**Render song** runs the whole project graph, as it currently stands, and writes Master's output to the export file `<song>/song/song.wav`. That is all rendering is: Master, dumped to the export file. Rendering is not playing. A render sends nothing to the speakers, and Play writes no file. Both run the same engine on the same project snapshot ([DAW-RENDER-PLAY]).

1. The app encodes the current project to `<song>/song/project.pcp` and empties the old `song.wav`, then runs `daw <project.pcp> <folder>` (no beats: the whole song, intro and sustains included) with a two-hour limit.
2. Only a WAV longer than its header counts. A refusal shows the engine's message: "Rendering failed: …". A finished render says "Rendered <path>." and plays nothing.
3. An unchanged project keeps its audio and says it "is already this project" without rendering.
4. Play and Render song share one transport: while either is in flight, both refuse with "The song is already playing; Stop first." Stop cancels either one.

Outside the app, `make _daw-render SONG=<project.pcp>` renders the same Master to `target/daw/<project>/song.wav`.

**Rendering exports Master and nothing else ([DAW-RENDER-MASTER]).** To render is to run the entire project graph and write the output of the Master channel to the export file. Render song and `daw-render` render. Play does not ([DAW-TRANSPORT-LIVE]). A render produces exactly one audio result: Master, in the project's channel layout (stereo by default). **Exporting anything other than Master is banned.** No note, track, patch, bus or cable is ever rendered or exported on its own, whether whole, ahead of the playhead, into a cache, as a stem, to memory or to a file. Each one only produces the current block inside the running graph, and that block is summed toward Master. Every file a render writes holds only Master frames. The `part-N.wav`, `piece.wav` and `tail.wav` files beside `song.wav` are consecutive stretches of that one Master, joined into it. There are no stems, there is no stem export, and no option asks for one. Code or a document that renders or exports anything except Master is a defect. The code gets fixed, and this rule is never relaxed.

**Playing and rendering run the same graph ([DAW-RENDER-PLAY]).** Playing and rendering are different jobs that run the graph the same way: the whole graph forward in time, one block of frames at a time. Each block, every source produces that block, every cable carries it, every node (every patch module, and every EQ, compressor, reverb and other effect on a bus or Master) processes it and keeps its state for the next block, and Master receives the sum. Only Master's output leaves the graph. Playing sends it to the speakers. Rendering writes it to the export file. Nothing runs track by track: no note and no track is made whole on its own or ahead of its block, and nothing is mixed afterwards. Master's output is the same for any block size and any track order. The engine reports progress through the song in time, never per track.

## MIDI clips [DAW-CLIPS]

A copy of a MIDI clip is either a **duplicate** or **shared**. The user always chooses which, and can always see which it is:

| | **Duplicate** ([DAW-CLIPS-DUPLICATE]) | **Shared** ([DAW-CLIPS-SHARED]) |
| --- | --- | --- |
| What is made | A new clip holding a copy of all the notes and envelopes | Another instance of the same clip |
| Where the notes and envelopes live | In the new clip | In the one stored clip that every instance feeds from |
| Editing one copy | Changes that copy only | Changes every instance at once |

- **One central store ([DAW-CLIPS-STORE]).** The project holds every clip once, in `clips` at its root: an identity, a name, a length in beats, its notes and its envelopes, all timed from the clip's own start. A track holds only placements: a clip's identity and the beat it starts on. Notes and envelopes are never written into a placement, so shared instances cannot drift apart.
- **Every edit reaches every instance ([DAW-CLIPS-EDIT]).** Moving, adding or deleting a note, changing a velocity, drawing an envelope, renaming the clip or changing its length edits the stored clip. Every instance shows and plays the change, whichever one was open. It is one edit and one undo step.
- **A placement owns only where it is ([DAW-CLIPS-PLACE]).** Moving or deleting one instance leaves the others alone. Deleting a clip's last placement removes the clip from the store, and Undo brings both back.
- **Select a clip ([DAW-CLIPS-SELECT]).** A click on a clip selects it, outlines it and opens it in the piano roll and envelope lane. Clip commands act on the selected clip, or with none selected on the selected track's clip at the start marker.
- **Copy and paste whole clips ([DAW-CLIPS-COPY]).** Copy (Cmd+C) and Cut (Cmd+X) take the whole clip: name, length, notes and every envelope. **Paste (Cmd+V)** makes a duplicate. **Paste Shared (Cmd+Shift+V)** makes a shared instance. Both paste on the selected track, which may be a different one, at the start marker, or in the first gap after it that the clip fits. So pasting again fills the next gap, and nothing is ever overwritten. The pasted clip is selected. A shared paste of a clip that has since been cut or deleted everywhere puts it back in the store. In a text field these keys keep their usual meaning.
- **Make Unique ([DAW-CLIPS-UNIQUE]).** Turns one shared instance into a duplicate: it gets its own clip with the same contents, in the same place, and the others stay shared. The song sounds the same before and after.
- **Shared is visible ([DAW-CLIPS-SHOWN]).** On the Timeline every clip shows its name and its envelopes' curves. A shared clip also carries a link mark and its number of instances, and selecting one instance outlines all the others. The mark never relies on colour alone ([DAW-ACCESS]).
- **The clip bar ([DAW-CLIPS-BAR]).** A bar above the piano roll always answers "what am I editing, and what else will change?": the clip's name, its bars, and either "Shared · edits all 3 instances" with a **Make Unique** button, or "Only this clip changes".
- **Commands ([DAW-CLIPS-COMMANDS]).** Copy, Cut, Paste, Paste Shared, Duplicate (Cmd+D), Duplicate Shared (Cmd+Shift+D), Make Unique, Split and Delete are in the Edit menu, the palette ([DAW-COMMANDS]) and every keymap ([DAW-KEYS]). Both Duplicates land straight after the original, or in the first gap after it that fits. No command silently picks one kind for the other.
- **Other tracks ([DAW-CLIPS-TRACKS]).** A clip can be placed on another track and plays through that track's patch. An envelope for a control that patch does not have stays in the clip, changes nothing on that track and is marked there as missing.
- **Checked ([DAW-CLIPS-CHECKED]).** A project is refused, with the reason, if two clips share an identity, a placement names a clip that is not in the store, a stored clip has no placement, or two placements on one track overlap.

### Clips in the project file [DAW-CLIPS-FORMAT]

`clips` sits at the root and each track has `placements`. A track no longer has `notes` or `envelopes`. All beats in a clip count from the clip's own start.

```json
{
  "clips": [
    { "clipId": 1, "clipName": "Growl A", "clipBeats": 16,
      "clipNotes": [{ "pitch": 36, "start": 0, "length": 4, "velocity": 0.9 }],
      "clipEnvelopes": [
        { "slot": -1, "off": false, "points": [
          { "beat": 0, "amount": 1, "shape": { "kind": "ShapeWobble", "wave": "WobbleSine", "depth": 0.6, "fromRate": 1, "toRate": 6, "phase": 0, "carries": true } },
          { "beat": 16, "amount": 1 } ] } ] }
  ],
  "tracks": [{ "name": "Growl", "placements": [{ "placedClip": 1, "placedAt": 208 }, { "placedClip": 1, "placedAt": 224 }] }]
}
```

- `slot` is -1 for the track's level, or the number of one of its instrument's controls. `control` is that control's label and decides which one it is; a file with only a `slot` gets the label when it opens [DAW-MIDI-ENVELOPES-CONTROL]. `amount` runs from 0 to 1.
- `shape` is `ShapeLine` (the default), `ShapeBend` (`bend`, -0.98 to 0.98), `ShapeEase` (`easeFrom`, `easeUntil`), `ShapeHold` or `ShapeWobble`. A wobble's rates are cycles for each beat, from 0.125 to 16, and glide from `fromRate` to `toRate`.
- Placing one clip twice shares it: an edit to either instance changes both. A copy with its own `clipId` changes on its own.
- A project from before clips still opens: each track's notes and envelopes become one clip, saved that way from then on.

## Timeline transport [DAW-TRANSPORT-TIMELINE]

The Timeline carries the transport, and its state is in the project model ([daw.td](https://perceptionsynth.studio/)), not in the view.

- **Playhead ([DAW-TRANSPORT-PLAYHEAD]).** A position in beats, shown as `bar.beat` and as a line across the lanes and the piano roll. Tapping the ruler sets it. It is saved with the project, with the end marker and Loop, in beats (`playhead`, `endBeat` where 0 is the song's end, and `loops` in the project file): a project opens with its markers where they were left, and one written before they were saved opens at the start with no end marker and Loop off. They are written at every save point (Save, Play, Render, a committed edit) and are never part of what is heard: moving one leaves rendered audio current. A project whose playhead or end marker is before the song's start is refused. Built so far: whole bars and a line down the lanes.
- **Start and Stop ([DAW-TRANSPORT-START]).** Start plays in real time from the start marker to the end marker ([DAW-TRANSPORT-LIVE]). Stop halts and leaves the playhead where playback began. While idle, Stop is disabled and leaves the playhead and selection in place ([DAW-TRANSPORT-STOP-IDLE]). Use Return to Start to move to the start of the song.
- **Range, Loop and Following** are defined under [Transport](#transport-daw-transport): [DAW-TRANSPORT-RANGE], [DAW-TRANSPORT-LOOP] and [DAW-TRANSPORT-FOLLOW].

## Timeline zoom [DAW-TIMELINE-ZOOM]

The Timeline zooms in time, and zooming is one gesture from wherever the hand already is. The same rules hold for the lanes and for the piano roll.

- **Range.** From the whole song in the window down to one beat across it. The song strip always shows the whole song with the visible part framed, so the person never loses their place.
- **Pinch and scroll.** A trackpad pinch zooms. Cmd with the scroll wheel zooms. Both zoom about the pointer: the bar under the pointer stays under it. A plain horizontal scroll, or Shift with the wheel, moves along the song.
- **Keys.** Zoom In and Zoom Out are commands with shortcuts in every keymap ([DAW-KEYS]), in the View menu and in the palette ([DAW-COMMANDS]). So are Zoom to Fit (the whole song) and Zoom to Selection (the selected bars, notes or track's clips). From the keyboard and the zoom bar, zoom is about the playhead, or the middle of the view when the playhead is out of it.
- **Strip.** Dragging the frame in the song strip moves the view; dragging an edge of the frame zooms it. Double-pressing the strip zooms to fit.
- **Height.** Track rows grow and shrink the same way with Alt held (Alt with pinch or wheel, and their own two commands), so a dense arrangement or one detailed track both fit.
- **What stays.** The ruler changes its divisions with the zoom (bars, then beats, then sixteenths) so labels never crowd or thin out. Zoom changes only the view: it is not an edit, it is not in the undo history, and it never moves the playhead or the selection. Each project remembers its zoom and position.
- **Feel.** Zoom is continuous, not stepped: one notch of the wheel is a small, even change, and the view answers within one display frame ([DAW-PERF]).

## Dynamics [DAW-DYNAMICS]

The compressor and the limiter are modules the user adds to a track's patch, a bus or Master, where the UI shows them like any other module. Nothing adds them by default, and Master has neither unless the user puts it there ([DAW-TRANSPARENCY]). Their formulas are [dynamics_math.ospml](../../../src/synth/src/dynamics_math.ospml) ([SYNTH-DYNAMICS]). The components hold only state. A NaN or infinite sample in any signal of a channel is a numerical failure, never a gain.

- **Compressor ([DAW-DYNAMICS-COMPRESSOR], [SYNTH-DYNAMICS-COMPRESSOR]).** Feed-forward in the log domain (Giannoulis, Massberg and Reiss, JAES 2012). Threshold, ratio and a soft knee with a continuous slope. A detector blended between peak and RMS. Attack and release smooth the gain reduction, not the signal. The release is program-dependent: a fast and a slow detector run together and the deeper wins. A sidechain input with its own high-pass, a make-up gain control and a dry/wet mix. The signals inside a channel are linked: left, right and any others all take the reduction of the loudest.
- **Limiter ([DAW-DYNAMICS-LIMITER], [SYNTH-DYNAMICS-LIMITER]).** A true-peak brickwall. The detector oversamples sixteen times with 24 taps per phase, past ITU-R BS.1770-4's four (which reads up to 5% low near 20 kHz), so peaks between samples count: a tone up to 0.42 of the rate leaves within 0.5% of the ceiling by its continuous true peak. Outside a buffer is silence, so a buffer that stops mid-wave counts its overshoot into that silence. The lowest required gain is held across the lookahead and averaged over the same window, so the gain has arrived when the peak leaves the delay: no overshoot and no clipping. The release is program-dependent like the compressor's. The output never exceeds the ceiling (default −1 dBTP).
- **Multiband dynamics and EQ ([DAW-DYNAMICS-MULTIBAND]).** A multiband compressor and a multiband limiter split the signal with Linkwitz–Riley crossovers (3 to 5 bands, movable crossover points), which sum back flat when every band is left alone. Each band has its own threshold, ratio, knee, attack, release, make-up and solo/bypass. The multiband limiter holds each band under its own ceiling before the full-band true-peak limiter. They are modules the user adds to a patch, a bus or Master. There is no built-in Master chain. The EQ is the daw's parametric EQ ([DAW-EQ]). The synth package owns the native Osprey crossover and gain formulas. Acceptance: the crossovers sum flat within 0.01 dB, each band compresses only its own range, and a band limiter keeps its band under its own ceiling.
- **Pitch effects ([DAW-PITCH-EFFECTS]).** The FFT pitch shifter ([SYNTH-SPECTRAL-PITCH-EFFECT], semitones ±12 and cents ±100) and autotune ([SYNTH-SPECTRAL-AUTOTUNE]) are effects on a track's audio, in its patch or on a bus. Autotune can follow the key and scale or the timeline's notes. The engine compensates each one's declared latency, so a shifted or corrected track stays in time with the rest of the song.
- **Meters ([DAW-DYNAMICS-METER]).** Both report gain reduction in dB, and the limiter reports true peak, in the Mix page. A bus's own compressor ([DAW-MIX-BUS]) reports too: while the song plays, the bus inspector says how many decibels the compressor is holding the selected track's bus down, to a tenth, read as each block ends from the same levels the renderer writes for the level meters ([DAW-TRANSPORT-OVERLOAD]). A reduction is never an overload and never turns a meter red.
- **Proof ([DAW-DYNAMICS-PROOF]).** Tests hold a sine above the threshold to the curve within 0.01 dB, and hold full-scale inter-sample peaks under the ceiling.

### Final bus peak limiter [DAW-MASTER-LIMITER]

The user can route the mix through a bus with a visible limiter drive. A positive `limiterCeiling` up to 1 sets the sample ceiling after bus gain. Zero bypasses the insert. Both channels share the same gain reduction, which carries across blocks and recovers over the bus release time. A track routed straight to Master bypasses this bus.

The [playback journey](../../../src/studio/test/room.ospml) checks persistence, the sample ceiling and identical output across unequal block sizes. Inter-sample peaks require a separate oversampled check [DAW-DYNAMICS-LIMITER].

## Buses and sidechain [DAW-MIX-BUS]

A bus is a channel with no track ([DAW-TERMS-BUS]). A project declares its buses beside its tracks ([daw.td](https://perceptionsynth.studio/): `Bus`, `Equaliser`, `Compressor`). Tracks reach buses by cable ([DAW-MIX-CABLES]). Today ([DAW-TERMS-GAPS]) a track with `bus` set feeds that one bus instead of Master, and an empty `bus` goes straight to Master. The Output chooser in Timeline and Mix lists Master and every declared bus, a track may only name a bus the song declares, and creating a bus and assigning the track writes a single project edit. Empty names, Master and case-insensitive duplicates are refused.

**Every path ends in Master ([DAW-MIX-MASTER]).** A track reaches Master by a cable straight to it or through any chain of buses ([DAW-MIX-BUS-OUTPUT]). Master sums them all. No route ends anywhere else.

- **Mute ([DAW-MIX-MUTE]).** Every track and every bus has an **M**: on its Timeline row (tracks), on its Routing card and in the inspector. Pressed, it lights and the channel is unheard through every cable and send; the rest of the mix does not change. Pressed again, the channel comes back in place, because a muted channel keeps playing unheard. A muted track still keys a sidechain. It works while the song plays, undoes like any edit and is saved in the project as `muted`; one click changes it once, however the mouse trembles while the button is held; a project without it opens with every channel heard. A bus too crowded for an M on its card is muted from the inspector.
- **Solo ([DAW-MIX-SOLO]).** An **S** beside every M: on Timeline rows, Routing cards and buses, and the inspector. Pressed, only that channel is heard, through its own buses, sends and Master; what feeds a soloed bus is heard too. A second S adds its channel. Shift+S solos the selected track alone, S adds or removes it, and Cmd+Alt+S or the Clear button ends every solo. Solo works on the copy of the song the player is given: it never changes a mute, is not saved and is no step of undo. A silenced track still keys a sidechain, and its name is dimmed. Render Song renders every track, and says so when anything is soloed.
- **EQ ([DAW-MIX-BUS-EQ]).** Three bands from two one-pole splits at 250 Hz and 4 kHz, each with a gain from −24 to 24 dB. At 0 dB the bands add back up to the input. Before them, a bus may list up to eight parametric `bands`: bell, low or high shelf, notch, band-pass, tilt, or high- or low-pass at 6 to 48 dB an octave, each with a frequency from 10 Hz, a gain from −24 to 24 dB and a Q from 0.1 to 40. The compressor hears the sound after them. A project without `bands` sounds as before, and a band out of range is refused by name.
- **Compressor ([DAW-MIX-BUS-COMPRESSOR]).** Threshold, ratio 1–20, knee 0–24 dB, attack and release 0–2 s, using the [dynamics_math.ospml](../../../src/synth/src/dynamics_math.ospml) curve and detector. Both sides take one gain.
- **Sidechain ([DAW-MIX-BUS-SIDECHAIN]).** `sidechain` names a track. Its signal, at its gain, drives the detector, so a kick ducks a pad bus. Empty means the bus keys itself from its louder side. A sidechain that is not a track in the song is refused.
- **Bus output ([DAW-MIX-BUS-OUTPUT]).** After its effects and gain, a bus feeds other buses or Master by cable. Everything cabled into a bus is mixed before the bus's own processing runs. The order buses are declared in does not change the sound. A path may pass through any number of buses. The editor refuses missing destinations and loops, including through silent buses, and keeps the previous cables. Today a bus stores one `output`, and an empty one feeds Master ([DAW-TERMS-GAPS]).
- The codex project routes `glow` and `tablepad` to a `pads` bus keyed by `kick`.

### Routing between channels is cables [DAW-MIX-CABLES]

Routing follows the analogy of cables. Delivery: [plan](../../plans/studio/studio.md#agreed-designs-design-critique-decisions). The app works this way for audio, on the [Routing page](../../../src/studio/goldens/ferroui/mix-cable-selected.png). MIDI jacks are not built yet, and neither is plugging a cable into a compressor's key.

- **One jack each way.** A track has one audio output jack, and a separate MIDI output jack if its patch has a MIDI output. MIDI cables only join MIDI jacks. A bus has one input and one output. Master has one input.
- **Plug and unplug.** Drag from an output to an input to connect two channels. Pull the plug out to disconnect them.
- **Split.** One output can feed any number of inputs, each through its own cable with its own level. A send is nothing more than this second cable: it has no form, list or dialog of its own.
- **Join.** Cables into one input add together. The user never picks a slot.
- **Nothing hidden.** Every connection between channels is a cable the user can see. One that would make a loop is refused, and the existing cables stay.
- **A compressor's key** has its own labelled input on the bus ([DAW-MIX-BUS-SIDECHAIN]).

### Internal outlet sends [DAW-MIX-BUS-TAP]

**To be replaced** by [cables between channels](#routing-between-channels-is-cables-daw-mix-cables), because a patch has one output ([DAW-TERMS-PATCH]). This section describes what the app does until then.

A track’s `sends` list connects its patch outlets to named buses. Each send has a track-local `sendId`, a source node identity, a zero-based outlet, a bus name, an independent linear level from 0 to 1 and an enabled flag. Projects without this list open with an empty list.

The engine takes all enabled taps from the same note evaluation as the main output, before the track gain and pan. Stereo outlets keep their left and right. Mono outlets feed the center of the stereo bus at equal power. Split exposes each individual signal of a wider outlet. The note’s attack and release apply to the tapped audio. Multiple sends may share an outlet or feed the same bus. Invalid endpoints, non-audio ports, absent buses, duplicate send identities and levels outside the range fail validation.

Sends saved in a project keep sounding, and edits to the song keep them, but Studio has no page that shows or edits them. Use a second cable for a new send.

## Spectral analysis and mix advice [DAW-ANALYSIS]

For comparisons with saved channel levels over time, see [Spectral Goldens](spectral-goldens.md) [DAW-GOLDENS].

The daw analyses each track, bus and Master and says whether the sound sits where its instrument should.

- **Spectrum ([DAW-ANALYSIS-SPECTRUM]).** An STFT ([SYNTH-ADVANCED-SPECTRAL]) averaged into bands, shown on the Mix page per track, bus and Master, with peak and RMS levels.
- **Track scope ([DAW-ANALYSIS-TRACK]).** Selecting a track on the Timeline shows its waveform and band spectrum in the track panel; no module in the patch is needed to see a track. The panel says in words whether the energy lies where the track's notes and instrument put it.
- **Unexpected silence ([DAW-ANALYSIS-TRACK-SILENCE]).** During playback, show a warning icon and **No output** on the Timeline row of any track expected to sound, even when another track is selected. Give it an accessible label such as “Robot · Jaw, bar 93, notes playing but no output”. Selecting the warning opens that track’s waveform and spectrum [DAW-ANALYSIS-TRACK] at the current playback position. Show the affected bar, measured level and the first known cause, with a link to the relevant patch or routing control. Never change the mix automatically.
  - Check the audio frames being heard. A triggered note, a held note after a seek or a non-silent audio region counts. An empty stretch of a long clip, a MIDI-only track, a rest, a mute or exclusion by Solo does not [DAW-MIX-MUTE] [DAW-MIX-SOLO]. Allow for the attack and processing delay. Count activity across short notes so a run of failed triggers is visible. A single quiet analyser window must not flash a warning.
  - Measure the track’s own contribution after gain and output cables, before it joins other signals [DAW-MIX-CABLES]. Check both sides independently. An active Master or a moving meter before a zero-level cable cannot prove the track is heard. Distinguish **Patch silent**, **Track gain is zero**, **No output cable** and **All output cables are at zero** when the evidence allows. One working route is enough. Show **Waiting for meter data** for missing or stale measurements.
  - Clear the warning when sound returns or playback no longer expects sound. Discard old measurements on stop, seek and loop restart. Use the live channel meters for all rows and the focused analyser for detail. Keep the warning visible on the row when the inspector is too small to show the scope.
- **Pitch fit ([DAW-ANALYSIS-PITCH]).** For pitched tracks, the measured fundamental and partials against the notes the timeline plays: reports detuning in cents and partials missing or out of place.
- **Instrument ranges ([DAW-ANALYSIS-RANGE]).** Each instrument kind declares where its fundamental and body energy should lie. The analysis reports energy outside those ranges, such as sub-bass rumble on a hat, or a bass with no fundamental.
- **Advice ([DAW-ANALYSIS-ADVICE]).** It suggests concrete EQ moves: the band, a gain in dB and the reason (masking between two tracks in the same band, a resonance, mud at 200–500 Hz, harshness at 2–5 kHz, a low end that needs a cut). An accepted suggestion becomes a checked edit to the bus or track EQ in the project.
- **Masking ([DAW-ANALYSIS-MASKING]).** Two tracks that crowd one band are named together, with which to cut and which to keep.
- Analysis formulas in native Osprey; the analysis is deterministic and tested against synthetic signals with known spectra.
- **Mix checks fail the build ([DAW-ANALYSIS-GATE]).** Every example project has mix checks, the daw's unit tests. They render the project's Master and fail when a check on it is broken: tonal balance per band against the project's genre target, true peak and integrated loudness (LUFS) in range, no clipping and low end mono-compatible. Score checks read the project file, never audio: each pitched track's notes lie within its range. `make` runs them for every project in `tracks/`, and a bad mix is red like a failing test.
- **Where it slipped ([DAW-ANALYSIS-TIMELINE]).** Checks run per window along the song, not only on the whole mix. A failed check is shown at once as a loud alert and a red marker on the Timeline at the bars where it fails, naming the track or bus, the check, the measured value and the limit (for example "bars 17–18: kick and bass mask each other at 60–90 Hz, 9 dB over"). Tapping it moves the playhead there and opens the track. The same failures, with bar numbers, are what `make` reports.
- **Genre targets ([DAW-ANALYSIS-GENRE]).** A project names its genre in daw.td. Each genre has a target tonal-balance curve with tolerance, a loudness range and a dynamic-range range, stored as data and versioned.
- **AI review ([DAW-ANALYSIS-AI]).** A model is given the measured spectrum, loudness and masking report, plus the genre, and returns findings in a typed schema (band, problem, suggested move, confidence). Its findings are advisory and shown with the deterministic checks; they never replace or override them. It runs behind an effect, with a timeout and no network in CI. The model and prompt are pinned, so the same project gets the same review.

## MIDI keyboard [DAW-MIDI]

A connected MIDI keyboard is a live MIDI input to the selected track. Its notes play through that track's patch inside the running project graph and are heard from Master, never from the patch alone ([DAW-GRAPH-OUTPUT]). It also records into the track's timeline.

- **Input ([DAW-MIDI-INPUT]).** The host lists MIDI sources (CoreMIDI on the Mac, WinRT MIDI on Windows) and delivers note on, note off, velocity, pitch bend, sustain and controllers to the app as events through the native boundary, each with its time.
- **Play ([DAW-MIDI-PLAY]).** Notes enter the selected track at their velocity, run through the whole graph and are heard from Master. This needs the realtime audio path ([DAW-PERF]).
- **Record ([DAW-MIDI-RECORD]).** With record armed, played notes are written into the track at the playhead, with their length and velocity, quantised only if asked.
- **Learn ([DAW-MIDI-LEARN]).** A controller is bound to a patch setting by moving it; the binding is stored in the project.

## OSC [DAW-OSC]

The daw answers Open Sound Control over UDP, so a control surface, a lighting desk or a script can drive it.

- **Addresses ([DAW-OSC-ADDRESS]).** `/transport/start`, `/transport/stop`, `/transport/position <beats>`, `/track/<n>/gain`, `/track/<n>/pan`, `/track/<n>/send/<id>` (the level of that cable, 0 to 1), `/bus/<name>/gain`, `/track/<n>/patch/<node>/<setting>` and `/track/<n>/note <pitch> <velocity>`. They are generated from the project model, so every stored value has an address.
- **Checked ([DAW-OSC-CHECK]).** A message is an edit like any other: the same ranges apply ([DAW-PROJECT-EDIT]), and a refused one is answered with its reason.
- **Feedback ([DAW-OSC-FEEDBACK]).** The daw sends the playhead, meters and changed values to subscribed peers.
- **Bound to the machine ([DAW-OSC-SAFETY]).** The port (UDP 9000 unless the user changes it) listens on localhost unless the user opens it to the network; a packet is parsed with bounds checks and can never run code or name a file.
- **Packets ([DAW-OSC-PACKET]).** The package `@osprey/osc` (`src/osc`, model in `osc.td`) reads and writes OSC 1.0 messages and bundles as typed values. A packet is one datagram of 4 to 65,507 bytes in whole four-byte words; text is printable ASCII of at most 1,024 bytes; a message carries at most 1,024 arguments of type `i`, `f`, `s` or `b`; a float is finite; bundles hold at most 1,024 elements and nest at most eight deep. An address names one method: OSC's pattern characters are refused, never matched. Every other packet is refused with its reason. A packet the reader accepts has one spelling, so writing it again gives the same bytes. `osprey hunt` runs on the reader ([CI-HUNT](../ci/ci.md#hunt-ci-hunt)).

### The OSC module [DAW-OSC-MODULE]

**OSC in** is a patch module: OSC played into it drives the synths patched after it, the way a MIDI note module does. It is how [Pocket Orchestra](../orchestra/pocket-orchestra.md#osc-controller-for-perception-orchestra-osc), a phone surface such as TouchOSC or a script plays a Perception patch.

```mermaid
flowchart LR
    Sender[Pocket Orchestra, TouchOSC or a script] -->|OSC 1.0 over UDP| Port[Studio's OSC port]
    Port -->|"@osprey/osc: checked packets"| Router[Address router]
    Router -->|project addresses| Edits[Checked project edits]
    Router -->|"module prefix: sample-positioned events"| Module[OSC in module]
    Module -->|Events/Notes| Synth[Oscillators and instruments]
    Module -->|eight control outlets| Targets[Any control inlet]
```

- **Ports.** No inlets. One `Events/Notes` outlet and eight control outlets, each 0 to 1 and smoothed over 20 ms ([STUDIO-INSTRUMENT-SMOOTH]); a control outlet holds its last value and starts at 0.
- **Prefix.** One text setting, the address prefix, `/osc` by default and saved with the patch: an OSC address of 2 to 255 bytes that does not end in `/`. A message goes to the modules with the longest prefix it is under, so `/orchestra/1/drums/note` reaches a module at `/orchestra/1/drums` and not one at `/orchestra/1`. Two modules may share a prefix, and each receives the message. The order modules were added never changes who hears it.
- **Messages.** `<prefix>/note <pitch: i> <velocity: f>` starts the note at a velocity above 0 and ends it at 0; `<prefix>/control/<1 to 8> <value: f>` sets that outlet; `<prefix>/silence` ends every note the module holds. A message in a bundle is handled as it arrives: time tags are not scheduled yet.
- **Checked.** A pitch outside 0 to 127, a velocity or value outside 0 to 1, a control number outside 1 to 8, a missing or extra argument and an argument of the wrong type are refused with the reason ([DAW-OSC-CHECK]); nothing is clamped. An address under no module's prefix and no project address is refused as unknown.
- **Timing.** A message enters the block being made at its arrival frame, like a MIDI event ([STUDIO-ROUTING-MIDI]); two messages in one frame keep their arrival order.
- **Ownership.** The module holds the notes it started: `silence`, removing the module, stopping the transport or closing the port ends them, so a lost sender never leaves a note sounding.
- **No network in the library.** `@osprey/synth` declares the module and takes typed events with frame offsets; the socket, the packet reader and the router live in Studio behind an effect, so the journeys play OSC into a patch with no network.

## Performance [DAW-PERF]

**A render takes at most a fifth of the song's length ([DAW-PERF-RENDER]).** A render that runs at real time, or slower, has failed. A 5 minute song with basic tracks and routing renders, through the whole graph into Master and onto disk, in about one minute or less. No project in `tracks/`, however dense its patches, takes more than half its length. Anything slower is a defect. Every pointer event must answer within one display frame. The [plan](../../plans/studio/studio.md) holds the profile, the owners and the targets: two bars of the codex project in under 14 s, and a Perception drag move under 5 ms mean.

**Track patch windows [DAW-PAGES-PATCH-WINDOW].** Opening a track patch keeps its arrangement window open. Patch controls edit the same song. Closing the patch window leaves the arrangement available, and reopening the track restores its saved nodes, cables and control values. Choosing a module on the patch window's canvas shows its properties in the patch panel docked in that window, never on the arrangement window. The patch window is all canvas: no header, tabs, Add module, Undo or Redo; those live in the menu bar ([DAW-MENU]). Each window keeps its own size: the patch window's panel sits inside the patch window however the arrangement window is sized, and the song page stays centred in its own window.

**VST3 editor windows [STUDIO-ROUTING-VST-WINDOW].** On macOS, select a hosted node in Patch Controls and choose Open plug-in window. Perception opens the vendor’s native editor for that node, exchanges normalized parameter changes with the patch, and lets the user focus or close the editor. An unresponsive editor times out independently and the patch controls remain available.

**Song header and timing ([DAW-HEADER], [DAW-HEADER-TIMING]).** One shared header spans every song page with the page tabs, song overview strip (clickable and draggable to scrub the play marker, while the song plays too: [DAW-TRANSPORT-RANGE]), icon transport, BPM, Meter, and Position readouts. Click BPM or Meter in the header to edit the tempo and time signature. Apply saves both to the song and updates the bar grid. Undo restores the previous timing.

**Tempo changes ([DAW-TEMPO-CHANGES]).** A song starts at its `tempo`, and `tempos` lists each change after it as a `beat` and a `tempo`, in beat order. A song file without the list has no changes.

- A change is a step on its beat, from 20 to 400 BPM. The meter stands throughout.
- Every beat reaches its frame through one map (`daw::TempoMap`): note starts and ends, the song's length, Play from any bar, the playhead, a note module's bars and an AI instrument's control moves. The frames are those the AI instrument's own clock gives (`events.frame` in `src/toolchain/models/events.py`).
- A note held across a change keeps sounding and ends on its written beat.
- A synced LFO keeps the tempo its note started at; an LFO that runs through the song starts each note at the song's place.
- A sung line lands on the beat it starts at and lasts its own seconds, whatever the tempo around it. AI notes kept with **Record** are written on the beats they sounded on.
- A recorded take is audio, so it does not follow a change made after it was recorded.
- **BPM** in the header shows the tempo at the start marker, or the one sounding. Its dialog says which bar the tempo stands from: bar 1 sets the song's own tempo, `11` or `11.3` a change on that bar or beat, and **Remove tempo change** takes one away. Each change flies a flag over the ruler; pressing it opens the change.
- A prompt uses `set_tempo_at` and `clear_tempo_at`.

## The inspector [DAW-INSPECTOR]

Selecting a module shows it in the patch panel docked beside the canvas, never on the canvas itself: its name and a dial for each parameter with its value and unit. The panel's Close puts it away and lets go of the module. Connect and disconnect cables on the canvas. Right-click a node and choose **Delete node** to remove it. File → Settings stores the VST3 folder and the adjustable synthesis lookahead ([DAW-TRANSPORT-LOOKAHEAD]). Perception discovers its plug-ins in the background on launch and when the folder changes. A press or a drag on a slider sets the parameter, as one undoable edit. This is the same for a module the skin draws and for one it does not.

## Zoom and pan controls [DAW-ZOOM-PAN-CONTROLS]

Every zoomable surface has zoom and pan controls you can see. The patch canvas, the Timeline lanes and the piano roll all have them, and none depend on a gesture alone.

- **On-canvas zoom bar.** A corner of the surface holds Zoom Out (−), the zoom percentage (press it to return to 100%), Zoom In (+) and Zoom to Fit. On the patch canvas, Fit shows every module and cable; on the Timeline it shows the whole song.
- **Pan.** Scrollbars on both axes show where the view sits in the whole patch or song, and dragging them pans. Dragging empty canvas pans, and so do Space-drag and arrow-key nudges.
- **Gestures add to the controls; they never replace them.** Pinch, Cmd-wheel and two-finger scroll do the same as the bar ([DAW-TIMELINE-ZOOM], [DAW-LAYOUT-FILL]).
- **Nothing is out of reach.** A module or note past the edge of the view is always reachable by a control. A patch window that cuts modules off at its right edge with no way to scroll to them is a defect: the Airlock hatch patch window of 2026-12-08 is one.
- **Zoom is a view, not an edit.** It stays out of the undo history, it is kept per project and per patch, and resizing the window never changes it ([DAW-LAYOUT-FIXED-SCALE]).

## Pages [DAW-PAGES]

**Resizing the window never resizes a control ([DAW-LAYOUT-FIXED-SCALE]).** This is a hard rule. Every control, label, card, cable and key keeps its size at every window size. Resizing only frees up canvas space or reduces it: a larger window shows more canvas, more lanes and more rows, and a smaller one shows fewer and scrolls. The patch canvas has its own zoom and pan ([DAW-LAYOUT-FILL]), set by the user; the window's size never changes them. A list that holds more rows than fit scrolls row by row, by its scrollbar and by the wheel.

One window shows three views of one session, and a track's patch opens in a window of its own. **Timeline** and **Bus routing** are the two sides of one switch in the header, with **History** beside it; the header has no patch button, because a press on a track's name opens its patch ([DAW-PAGES-STRIP]: each tab names its page once, cards carry their own title inside with no duplicate header above them, and outputs carry no parameter section). **Timeline** shows the tracks, the song overview and a two-bar piano roll for the selected track. **Routing** (labelled **Mix** until the cable canvas lands, [DAW-TERMS-GAPS]) shows each channel's gain, pan and cables; dragging a track or bus fader updates the mix continuously in memory under one history snapshot and writes the project once on release ([DAW-MIX-DRAG]). **History** shows how the song changed over time ([DAW-STORE-GIT-BROWSE]). **Patch** is Perception showing the selected track's patch ([DAW-TRACK-PATCH]: tapping a track opens its patch graph, and edits round-trip back into the project). Tapping a track selects it. **Open patch** shows that track's patch. Leaving the patch page first saves the patch into the project; if the save fails, the patch stays open with the reason. Selecting a note in the piano roll and changing its velocity changes only that note, and the project is saved.

**Dragging notes and velocity ([DAW-PIANO-DRAG]).** Press a note and drag horizontally to move its start in sixteenth-note steps relative to its original timing, or vertically to change pitch by semitones. Drag its velocity stem vertically to set the level from 0 to 1. The roll and inspector preview the edit while the pointer is held. Release saves that one note to the project. Escape discards the preview.

| [Timeline](../../../src/studio/goldens/ferroui/timeline-codex.png) | [Track patch](../../../src/studio/goldens/ferroui/patch-codex.png) | [Mix](../../../src/studio/goldens/ferroui/mix-codex.png) |
| --- | --- | --- |
| Tracks, song overview, piano roll and track inspector | The selected track's patch in Perception | Today's Mix page ([DAW-TERMS-GAPS]): gain, pan and Space send per track, saved on release |

**Save project** writes the current track patch and its layout alongside the timeline and mix without changing the view. Render a full song with `make _daw-render`.

### Video journey [DAW-VIDEO]

Not runnable yet: the journey drove FerroUI's Cargo source, which hosts from brew and scoop replace [REPO-SPLIT-DISTRIBUTION]. It returns when osprey-native ships a windowed journey driver ([plan](../../plans/repo-split/released-osprey.md)). The journey: open the codex project in a real window; on the Timeline select glass at bar 19 and drag a note's velocity; on the Patch page drag in a Delay, wire it between the smoother and the Audio Output; on Routing drag a second cable to the reverb bus, set its level and open the reverb; then press **Play**. Every step must change the window and Play must reach the audio device; the take is recorded with the Master blocks as its soundtrack.

## Math [DAW-MATH]

[arrange_math.ospml](../../../src/studio/src/arrange_math.ospml) holds timing, envelopes, pan, mix ranges and the excerpt window. [timeline_geometry.ospml](../../../src/studio/src/timeline_geometry.ospml) holds bars and page geometry. The engine calls the native arrangement functions. The synthesis proof suite checks sustain and release against `ArrangeMath.enveloped`, the device-clock bounds against `TimelineGeometry.heardSeconds`, the drag threshold against `DialMath.moved`, and the pointer offset against the canvas geometry.

## Scope [DAW-SCOPE]

The [Timeline designs](../../designs/studio-timeline/README.md) propose more than this application ships. Only the parts with a clear use are in scope:

- The current app includes the timeline and piano roll, one instrument per track, buses and bus sidechains, with the differences listed in [DAW-TERMS-GAPS]. Transport and project commands are available from the menu bar.
- Nested racks still require engine and editor support. A detached Timeline requires a second FerroUI window sharing the project session.
- **Channels ([SYNTH-GRAPH-CHANNELS], [DAW-MODULAR-LAYOUT]):** every channel (a track's audio output, a bus or Master) holds as many signals as the project's layout sets, stereo by default. Playing and rendering carry all of them from source to Master. Nothing folds a track to mono.
- **Engine limits:** at most 64 tracks. Its limits are documented in the [daw README](https://perceptionsynth.studio/).
