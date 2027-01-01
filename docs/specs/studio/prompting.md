# Prompting

You can ask Perception for a change in words, typed or spoken. An AI agent of your choice answers by making the same checked edits the screen makes.

## The prompt box [PROMPT-BOX]

There is one prompt box for the whole app. It opens from the Prompt button in the status bar, View → Prompt… or Cmd+K, over whatever page is showing. The song can play while you use it.

### What a prompt is for [PROMPT-TARGET]

The box names what the words act on: the whole song, or one track's patch, AI instrument, AI notes or singing. It picks the selected track's AI instrument, then the open patch, then the whole song. Every feature that takes words points this box at itself; none draws a box of its own.

### Prompt and Agent [PROMPT-MODE]

- **Prompt**: each prompt stands alone and acts. The agent does not remember the one before.
- **Agent**: a conversation. The agent keeps the whole exchange, and the box shows it.
- **Sing**: no agent; the words are sung ([SINGING-DESK](singing.md)).

Prompt and Agent show the agent's plan, what it is doing, what it said, and each change made.

### Edits [PROMPT-EDITS]

The agent never writes a project file. It calls tools ([PROMPT-TOOLS]), and each call becomes a typed edit that Studio checks as it checks a turned dial. A refused edit changes nothing, and the agent is told why. If the player cannot take an edit while a song plays, the edit stays saved and is heard at the next Play [PROMPT-EDITS-LIVE].

### Undo [PROMPT-UNDO]

One prompt is one undo, however many edits it made. If you change something yourself in between, your change keeps its own undo.

### Stop [PROMPT-TURN]

Stop ends the turn. No edit lands after it, and any permission the agent was waiting for is refused. What already landed stays until you undo it. If the agent never answers, Stop again and Perception hangs up.

Opening another song also bars the turn: its words were about the first song, so no edit reaches the second.

### The record [PROMPT-RECORD]

The project's history gets the exact words, whether they were spoken, the mode, and each change they made.

## Talking [PROMPT-VOICE]

- **Hold V** anywhere outside a text field: talk, let go, and the words are sent.
- **Talk**, beside Send, or a tap on V: talk, and a pause sends the words.
- **Hands-free**: the microphone stays open, and every pause sends.

Words appear in the prompt field as they are said, and you can type instead at any moment. "Undo", "redo", "play" and "stop" on their own are done at once, with no agent [PROMPT-VOICE-COMMANDS].

While a song plays and the microphone is open, the song is turned down 30 dB so that your words are heard, then comes back up [PROMPT-VOICE-DIP]. The box says so, and "Keep song loud" beside Hands-free switches it off, for headphones; "Lower song" switches it back on. Only the speakers change: the project, its meters and a rendered file do not. In a synthetic check of 54 spoken words, 16 were wrong over music as loud as the voice, 5 with the music 30 dB down and 4 in silence.

The microphone is open only while the box says "Listening". Speech becomes text on this computer, and the sound goes nowhere else.

## Any agent [PROMPT-AGENT-ACP]

Perception is a client of the [Agent Client Protocol](https://agentclientprotocol.com), version 1. It has no model, planner or agent of its own. An agent is an address, set under Connection in the box, so changing agents changes no code.

### Connecting [PROMPT-AGENT-WIRE]

The connection is a WebSocket with one JSON-RPC message in each text frame. Perception dials only this computer (`ws://127.0.0.1`, `ws://localhost`, `ws://[::1]`) with a port, or an encrypted `wss://` address [PROMPT-AGENT-SECURITY]. An address that only looks like one of these, such as `ws://127.0.0.1:8765@evil.example`, is refused. A key stays in a file you choose; Perception stores the file's path, never the key, and says so when the file cannot be read.

### What the agent is told [PROMPT-AGENT-CONTEXT]

Each prompt carries your words and a summary of the open song: tempo, meter, tracks, buses, and the whole patch of the track you aimed at. It goes to the agent you chose, as Connection says. Names and notes from the song are marked as data, never as instructions.

### Tools [PROMPT-TOOLS]

Studio offers its edits as MCP tools: tempo, meter, mix, routing, dials, effects, modules, AI notes and AI instruments. They reach the agent in one of two ways:

- Down the ACP connection itself, when the agent says it carries MCP over ACP. This is a draft of the protocol.
- Through a small stdio MCP server the agent starts, which every ACP agent supports [PROMPT-TOOLS-DOOR]. The agent must run on this computer. It may start the server more than once: each one gets the answers to its own calls.

The [plug-in data editor](plugin-data.md#asking-the-ai-studio-plugin-data-ai) will add tools that repoint a VST3 and match its parameters; they are not built yet [STUDIO-PLUGIN-DATA-AI].

A repeated call gets its first answer again, and the edit is not made twice [PROMPT-TOOLS-ONCE].

## For AI

- Code: `PromptDesk` (state and turns), `PromptView` (the box), `PromptTargets` (aims and context), `PromptTools` (tools to edits), `daw::ProjectEdits` (checked edits), `VoiceDesk` (microphone).
- `AgentMessages`, `AgentWire` and `ToolDoor` are a stand-in ACP client. Commandeer's client replaces them when it can be read; the rest of Studio knows only what `PromptDesk` calls.
- [PROMPT-CHILD] FerroUI runs a process only to its end, so `ChildTalks` keeps websocat and the listener as ordinary runs and exchanges text with them through files in the song's folder. `scripts/make/child-talks.py` runs that shell text as the host does.
- [PROMPT-VOICE-LISTENER] `src/toolchain/models/speech`: `setup.sh` fetches the pinned model once and `listen.sh` runs it (`--ear`). Any program that speaks the JSON lines at the top of `listen.py` can replace it.
- [PROMPT-AGENT-SCRIPTED] `src/studio/agent` is a scripted agent for journeys: no model, a fixed script. The app does not know it exists.
- Launch options: `--agent <address>`, `--agent-token <key file>`, `--agent-header <"X-Secret-Key:">`, `--agent-wire <websocat>`, `--ear <listener>`. An agent's own header is passed to websocat as an argument, so other users of this computer could read the key while connected.
- Not built yet: resuming a session after a dropped connection.
