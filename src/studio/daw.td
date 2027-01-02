typeDiagram
# osprey namespace daw
# osprey import synth::Graph synth::Prepared synth::Rendered synth::OperatorState synth::GraphState synth::ProcessorMemory synth::KernelState synth::WaveguideState synth::ExciterState synth::BowState synth::ModalBank synth::ModalState synth::ExciterConfig
type Request { project: String folder: String from: Float beats: Float }
type Written { parts: List<String> fault: String }
type Tone { breakpoint: Float feedback: Float attack: Float release: Float bloom: Float detune: Float }
type Hit { sweep: Float noise: Float colour: Float decay: Float }
union Follow { Constant {} Pitched {} Struck {} }
type Setting { key: String value: Float follow: Follow }
type PatchNode { identity: Int component: String size: Int seed: Int asset: String settings: List<Setting> }
type PatchCable { source: Int outlet: Int destination: Int inlet: Int }
type PatchModulation { source: Int outlet: Int destination: Int key: String depth: Float }
type ControlTarget { identity: Int key: String low: Float high: Float curve: Float }
type PatchControl { slot: Int label: String steps: Int targets: List<ControlTarget> }
type Routing { nodes: List<PatchNode> cables: List<PatchCable> modulations: List<PatchModulation> controls: List<PatchControl> attack: Float release: Float }
# [SYNTH-ADVANCED-NEURAL-SETTINGS] One setting its model declares (`src/toolchain/models/<maker>.json`), and a change to one at a beat.
type ModelValue { key: String value: Float }
type ModelMove { beat: Float key: String value: Float }
union Instrument { PatchInstrument { routing: Routing } PluckInstrument { brightness: Float decay: Float } BowInstrument { pressure: Float brightness: Float vibrato: Float } BellInstrument { decay: Float brightness: Float } MalletInstrument { decay: Float brightness: Float } OperatorInstrument { tone: Tone } DrumInstrument { hit: Hit } PromptInstrument { maker: String prompt: String seed: Int drums: Bool settings: List<ModelValue> moves: List<ModelMove> } }
type Note { pitch: Int start: Float length: Float velocity: Float }
type NodePosition { layoutNode: Int layoutX: Float layoutY: Float }
type AudioSend { sendId: Int source: Int outlet: Int bus: String level: Float enabled: Bool }
type TapLane { tapNode: Int tapOutlet: Int tapChannel: Int tapGain: Float }
type Capture<K> { captureState: K captureLanes: List<List<Float>> }
# [LIVE-NOTES-CARD] A module that writes this track's notes while the song plays: which model, its prompt and seed, and the player's limits. `steps` is places a beat, `target` the patch module it is snapped to, `controls` the instrument controls it may turn.
type NotePlayer { model: String prompt: String seed: Int steps: Int low: Int high: Int voices: Int controls: List<String> enabled: Bool target: Int }
# [DAW-MIDI-ENVELOPES] Beats are absolute within the song. Slot -1 is level, otherwise the instrument control slot.
# [DAW-MIDI-ENVELOPES-CURVES] [DAW-MIDI-ENVELOPES-WOBBLE] How a point's segment runs to the next point. `bend` is -0.98 to 0.98, and an S keeps which part of it this segment is. A wobble hangs from the line by `depth`, at cycles a beat that glide from one rate to the other; it `carries` on from the wobble before it, or starts at `phase`.
union WobbleWave { WobbleSine {} WobbleTriangle {} WobbleFall {} WobbleRise {} }
union SectionShape { ShapeLine {} ShapeBend { bend: Float } ShapeEase { easeFrom: Float easeUntil: Float } ShapeHold {} ShapeWobble { wave: WobbleWave depth: Float fromRate: Float toRate: Float phase: Float carries: Bool } }
type SectionPoint { beat: Float amount: Float shape: SectionShape }
type SectionEnvelope { slot: Int control: String off: Bool points: List<SectionPoint> }
type SectionClock { tempo: Float tempos: List<TempoChange> onset: Float curves: List<SectionEnvelope> controls: List<PatchControl> }
# [DAW-CLIPS-STORE] A clip owns its notes and envelopes, timed from its own start. A placement is a clip on a track, at a beat of the song. A track's own notes and envelopes are its clips laid out, never saved.
type MidiClip { clipId: Int clipName: String clipBeats: Float clipNotes: List<Note> clipEnvelopes: List<SectionEnvelope> }
type Placement { placedClip: Int placedAt: Float }
type Track { name: String instrument: Instrument muted: Bool gain: Float pan: Float bus: String sends: List<AudioSend> positions: List<NodePosition> notes: List<Note> players: List<NotePlayer> envelopes: List<SectionEnvelope> placements: List<Placement> audioFile: String audioOffset: Int }
type Equaliser { low: Float mid: Float high: Float }
# [DAW-MIX-BUS-EQ] One band of a bus's parametric EQ: `frequency` in Hz, `gain` in dB, `q` its sharpness, `slope` a high- or low-pass's dB an octave.
union BandShape { BellBand {} LowShelfBand {} HighShelfBand {} NotchBand {} PassBand {} TiltBand {} HighPassBand {} LowPassBand {} }
type BusBand { shape: BandShape frequency: Float gain: Float q: Float slope: Int }
type Compressor { threshold: Float ratio: Float knee: Float attack: Float release: Float sidechain: String }
# [DAW-MASTER-LIMITER] A positive ceiling inserts a stereo-linked peak limiter after the bus fader.
type Bus { name: String limiterCeiling: Float output: String muted: Bool gain: Float equaliser: Equaliser bands: List<BusBand> compressor: Compressor }
# [DAW-MIX-CABLES] [DESIGN-CRITIQUE-CABLES] One cable carrying a channel's single audio output into a bus or Master input at its own linear level (0 to 4; 1 = unity).
type ChannelCable { fromBus: Bool source: String destination: String level: Float }
type Soloed { soloedBus: Bool soloedName: String }
# [DAW-TEMPO-CHANGES] From `beat` on the song runs at `tempo`, until the next change.
type TempoChange { beat: Float tempo: Float }
# [DAW-TRANSPORT-PLAYHEAD] The markers are saved with the project in beats: the playhead (the start marker), the end marker (0 is the song's end) and whether Play loops.
type Arrangement { title: String tempo: Float tempos: List<TempoChange> meterTop: Int meterBottom: Int sampleRate: Int playhead: Float endBeat: Float loops: Bool buses: List<Bus> clips: List<MidiClip> tracks: List<Track> cables: List<ChannelCable> }
# [DAW-STORE-GIT] An edit waiting for git, its working folder's result, and the newest commit it goes on top of.
type Logged { number: Int how: String prompt: String text: String }
type Headed { commit: String logged: Int held: String }
type NoteRun<S> { held: S samples: List<Float> fault: String }
type NoteSpan { gate: Float total: Int }
type VoicePair<A, B> { one: A other: B }
# [DAW-RENDER-PLAY] Playback state: cued notes, sounding notes and per-bus processor state.
type Cue { due: Int note: Note }
union NoteMemory { ScalarNote { audio: Rendered } MultichannelNote { clock: GraphState<ProcessorMemory<KernelState>> } }
# [DAW-REFERENCE] A recording that feeds node `tapeNode` of its track's patch from frame `tapeStart` of its file: side 0 left, 1 right, 2 both as one stereo sound, 3 their average.
type Tape { tapeFile: String tapeStart: Int tapeSide: Int tapeNode: Int }
# [SYNTH-RENDER-BLOCK] What a note made past the last block's end, and its memory where that tick began.
type Ahead { aheadFrom: NoteMemory aheadBefore: Int aheadLanes: List<List<Float>> }
type ActivePatch { plan: Prepared ports: List<TapLane> span: NoteSpan attack: Float release: Float memory: NoteMemory ahead: Ahead clock: SectionClock tapes: List<Tape> }
type ActiveOperator { span: NoteSpan tone: Tone firstHz: Float secondHz: Float phases: VoicePair<OperatorState, OperatorState> sends: List<AudioSend> }
union BuiltInState { Plucked { guide: WaveguideState burst: ExciterState capacity: Int brightness: Float decay: Float } Bowed { strand: BowState capacity: Int pressure: Float brightness: Float depth: Float } Rung { bank: ModalBank modes: ModalState } Drummed { tone: OperatorState burst: ExciterState noise: ExciterConfig hit: Hit } }
type ActiveVoice { span: NoteSpan current: BuiltInState sends: List<AudioSend> }
union NoteDriver { RecordedNote {} PerformingNote { patch: ActivePatch } PerformingOperator { pair: ActiveOperator } PerformingVoice { voice: ActiveVoice } }
type Sounding { cue: Cue at: Int lanes: List<List<Float>> driver: NoteDriver }
# [DAW-TRANSPORT-LIVE-SPEED] A prepared note: one distinct note's dry and send lanes, made ahead of the play head.
type Made { struck: Note chord: List<List<Float>> }
type NoteJob { track: Int due: Int note: Note }
# [DAW-TRANSPORT-LIVE-SPEED] shapes: the track's patch once, so a note starting alone keeps its loaded samples.
type TrackPlay { pending: List<Cue> sounding: List<Sounding> sends: List<AudioSend> made: List<Made> shapes: List<Graph> }
type Advanced { play: TrackPlay buses: Buses peak: Float }
type Heard { plays: List<TrackPlay> buses: Buses peaks: List<Float> }
type BandMemory { first: Float second: Float }
type BusState { name: String limiterGain: Float bandRuns: List<List<BandMemory>> leftBand: BandState rightBand: BandState level: Float }
type Mastering { buses: Buses states: List<BusState> levels: List<Level> }
type Playing { score: Arrangement cursor: Int tracks: List<TrackPlay> states: List<BusState> }
# [LIVE-NOTES-CONDUCTOR] What a note module has written ahead of the playhead. Frames count from Play across every pass of a loop. A held note repeats the last phrase because the model is late.
type PlannedNote { due: Int frames: Int pitch: Int velocity: Float held: Bool }
type PlannedMove { due: Int address: String value: Float }
type OscArrived { arrivedSong: Arrangement arrivedSerial: Int arrivedWords: String }
type NotePlan { version: Int notes: List<PlannedNote> moves: List<PlannedMove> }
type PlanReader { track: Int plan: NotePlan heard: List<PlannedNote> }
# [LIVE-NOTES-CONDUCTOR] The bars Play sounds, counted across every pass. A phrase's frames count from its own bar line.
type NoteClock { from: Float beats: Float bar: Float tempo: Float tempos: List<TempoChange> }
type NoteSlot { line: Int opens: Int closes: Int songBar: Int }
type Phrase { slot: Int notes: List<PlannedNote> moves: List<PlannedMove> }
# [LIVE-NOTES-CONDUCTOR] What a conductor has placed so far: the next open slot, bars made and late, and how long the last one took in frames.
type Conducted { phrases: List<Phrase> next: Int made: Int late: Int took: Int last: Int }
# [PROMPT-VOICE-DIP] dip is the gain the last block ended at: 1 at full level, less while the microphone is open.
# startBeat is where in the song Play began: what the editor sends counts beats from the song's start, the playing excerpt from its own.
type LiveStream { playing: Playing startBeat: Float controlVersion: Int controlScore: Arrangement noteFolders: List<String> meters: List<Meter> metered: Int looping: Bool pass: Int dip: Float readers: List<PlanReader> models: List<ModelTake> }
# [STUDIO-VST-PORTS] A key pressed `keyAt` frames into a block, or let go: velocity 0, as MIDI has it.
type PlayedKey { keyAt: Int keyPitch: Int keyVelocity: Float }
# [STUDIO-VST-AUTOMATION] [STUDIO-VST-STATE] One self-contained plug-in patch, its fixed-slot parameters and host edit gestures.
type ModularParam { paramSlot: Int paramName: String paramValue: Float paramSteps: Int paramSlug: String }
type ModularEvent { editKind: String editSlot: Int editValue: Float }
type ModularPatch { pluginRouting: Routing pluginGraph: Graph pluginEditing: Int }
type ModularStep { stepPlugin: ModularPatch stepEvent: ModularEvent }
type ModularTurn { turnPlugin: ModularPatch turnEvents: List<ModularEvent> }
type ModularRestored { restoredPlugin: ModularPatch restoredError: String }
type Played { playing: Playing left: List<Float> right: List<Float> levels: List<Level> }
# [DAW-TRANSPORT-OVERLOAD] A block's peak on one track, bus or Master, and the meter that shows it: its loudest block since it was last written, the blocks past full scale so far, and whether it is held red.
type Level { name: String peak: Float }
type Meter { name: String level: Float over: Int red: Bool }
# [DAW-RENDER-CLOCK] A prompt-driven track and the folder its model's sound is kept in.
type ModelTake { track: Int take: String live: Bool }
type Take { playing: Playing lefts: List<List<Float>> rights: List<List<Float>> }
type Stereo { name: String left: List<Float> right: List<Float> }
type Keyed { name: String samples: List<Float> }
type Buses { left: List<Float> right: List<Float> groups: List<Stereo> keys: List<Keyed> }
type BandState { low: Float band: Float level: Float }
type Mixdown { left: List<Float> right: List<Float> peak: Float }
# [DAW-OSC-MODULE] What one OSC message plays into an OSC in module, the modules listening and where the router sends it.
union OscPlayed { OscPlayedNote { pitch: Int velocity: Float } OscPlayedControl { outlet: Int value: Float } OscPlayedSilence {} }
type OscReceiver { receiver: Int prefix: String }
type OscDelivery { receiver: Int played: OscPlayed }
union OscOutcome { OscRouted { deliveries: List<OscDelivery> } OscRefused { reason: String } }
# [PROMPT-EDITS] One musical change to a song, by the names a person sees: what a prompt may do to a project, and the only thing it may do.
union Edit { SetTempo { editTempo: Float } SetTempoAt { editBeat: Float editTempo: Float } ClearTempoAt { editBeat: Float } SetMeter { editTop: Int editBottom: Int } MixTrack { editTrack: String editGain: Float editPan: Float } RouteTrack { editTrack: String editBus: String } MixBus { editBus: String editGain: Float } SetParameter { editTrack: String editModule: Int editKey: String editValue: Float } AddModule { editTrack: String editComponent: String editAfter: Int } RemoveModule { editTrack: String editModule: Int } AttachNotes { editTrack: String editNoteModel: String editPrompt: String editTarget: Int } DetachNotes { editTrack: String } SteerNotes { editTrack: String editPrompt: String } PickNoteModel { editTrack: String editNoteModel: String } ShapeNotes { editTrack: String editSteps: Int editLow: Int editHigh: Int editVoices: Int } ControlNotes { editTrack: String editControls: List<String> } SwitchNotes { editTrack: String editOn: Bool } RecordNotes { editTrack: String editTake: List<Note> } PlaceVocal { editAsset: String editBeat: Float editBeats: Float } }
type EditTurn { turnPrompt: String turnAgent: String turnEdits: List<Edit> }

# osprey namespace synth
# osprey import ui::Stamp ui::Primitive ui::Accessible ui::PathStep
type PluginClass { classId: String className: String bundle: String }
type PluginWindow { windowNode: Int windowClass: String windowTrack: Int windowProject: String windowSerial: Int windowCycle: Int windowFocus: Bool windowClosing: Bool windowHandle: String windowSent: List<Float> }
type PluginBinding { pluginNode: Int pluginModule: String pluginClass: String pluginName: String }
type DeviceReceipt { acceptedFrames: Int returnedFrames: Int queuedFrames: Int deviceChannels: Int emptyCallbacks: Int deviceRunning: Bool }
type CablePoint { x: Float y: Float }
type CableCurve { sx: Float sy: Float dx: Float dy: Float }
type GraphSnapshot<G> { savedGraph: G savedSong: Arrangement savedTrack: Int savedPatchTrack: Int savedTimelineNote: Int savedNextIdentity: Int savedPositions: List<NodePosition> savedFlow: List<NodePosition> savedBindings: List<PluginBinding> savedSelected: Int savedNote: Int }
# [DAW-PAGES] The daw's three views of one session: a track's patch, the timeline and the mix.
# Skin marks classified once per role.
type CardMarks { cardRole: String cardMarks: List<Stamp> }
# Drawn module artwork and controls, reusable while its appearance key matches.
type CardArt { artNode: Int artKey: String artShapes: List<Primitive> artControls: List<Accessible> }
union Page { PatchPage {} TimelinePage {} MixPage {} HistoryPage {} }
union OutputEdit { SongTiming { bpm: String since: String meter: String } OpenFailed { path: String why: String } PluginSettings { folder: String } NodeMenu { nodeId: Int left: Float top: Float } OutputClosed {} ChoosingOutput { focus: Int } NamingGroup { proposed: String } CommandPalette { query: String } ErrorList { openError: Int } }
type RollMotion { anchorX: Float anchorY: Float rowSize: Float stem: Bool original: Note preview: Note }
# [DAW-MIDI-ENVELOPES-POINTS] What the pointer holds in the envelope lane. `curve` is the envelope's place in the track, `points` its points as they would be saved, and `at` the held one.
type SectionGrip { curve: Int at: Int origin: SectionPoint points: List<SectionPoint> pressX: Float pressY: Float }
# [DAW-MIDI-ENVELOPES-CURVES] A segment's handle in hand.
type ShapeGrip { curve: Int at: Int pressY: Float shape: SectionShape }
union SectionHold { SectionFree {} SectionChoosing {} SectionDrawing { anchor: SectionPoint finish: SectionPoint } SectionMoving { grip: SectionGrip } SectionShaping { shaping: ShapeGrip } }
# [DAW-CLIPS-PLACE] A clip in hand on the Timeline: its track, its place there, the beat it was taken by and where it would start.
union ClipDrag { ClipIdle {} ClipHeld { clipTrack: Int clipAt: Int grabbed: Float landing: Float } }
union ClipEdit { SplitClip {} DuplicateClip {} ShareClip {} UniqueClip {} CopyClip {} CutClip {} PasteClip {} PasteShared {} DeleteClip {} }
# [DAW-CLIPS-SHOWN] The part of a clip in view on its lane: its words, how many places play it, the beat it is stored at and the one it is drawn at, where its first beat stands and how wide one beat is.
type ClipBox { boxWords: String boxClip: MidiClip boxUses: Int boxChosen: Bool boxAt: Float boxStart: Float boxOrigin: Float boxBeat: Float boxLeft: Float boxWidth: Float }
# The envelopes of one colour over one lane, ready to draw.
type ClipReach { reachLow: Float reachHigh: Float }
type LaneView { firstBeat: Float beatsShown: Float laneWide: Float laneTall: Float }
type LaneCurve { curveTint: Int curveSteps: List<PathStep> }
# [DAW-CLIPS-COPY] A whole clip taken by Copy or Cut and the project it came from. `copiedGone` once the project no longer stores it, so its identity may have gone to another clip.
union ClipBoard { NoClipCopied {} ClipCopied { copiedClip: MidiClip copiedFrom: String copiedGone: Bool } }
# [DAW-MIDI-ENVELOPES-MATCH] The one match of an envelope: the track and control it shapes, the track it follows and which value of it. An offer has no curve when that can't be measured, and says why.
type MatchChoice { matchTrack: Int matchSlot: Int matchSource: Int matchValue: String }
type MatchOffer { offerCurves: List<SectionEnvelope> offerFrom: Float offerUntil: Float offerWords: String }
type MatchSpot { spotLeft: Float spotTop: Float spotWidth: Float }
union Proposal { NoProposal {} Matching { matchChoice: MatchChoice matchListed: Bool matchOffer: MatchOffer } }
union RollDrag { RollIdle {} RollHeld { motion: RollMotion } }
type Shortcut { command: String keys: String }
# [DAW-COMMANDS] A command: its stable name, its title, the menu it sits in and its Perception Studio keys.
type Command { commandName: String commandTitle: String commandMenu: String commandKeys: String }
type Keymap { name: String shortcuts: List<Shortcut> }
# [DAW-CONTROLS-DIAL] [DESIGN-CRITIQUE-CABLES] Captured mixer and Routing cable drags: faders, cable level badges, and in-hand cable plugs.
union MixFader { FaderIdle {} TrackFader { index: Int } GroupFader { name: String } CableSlider { fromBus: Bool source: String destination: String } CableBadgeDrag { fromBus: Bool source: String destination: String startY: Float startLevel: Float moved: Bool } RouteCableDrag { fromBus: Bool source: String movingDest: String movingLevel: Float wireX: Float wireY: Float } }
union DialTurn { DialIdle {} DialButtonDown {} DialHeld { identity: Int key: String startY: Float startValue: Float moved: Bool } }
union PatchPan { PanIdle {} PanHeld { lastX: Float lastY: Float } ScrollHeld { vertical: Bool fromPan: Float fromAt: Float } }
# [DAW-STORE-GIT-HAND-OVER] A project state on its way to the background saver: how it came about (an edit, Undo, Redo, opening) and the prompt that asked for it.
type Kept { keptPath: String keptHow: String keptPrompt: String keptSong: Arrangement }
type Keeping { queued: List<Kept> sent: List<Kept> latest: List<Kept> prompt: String trouble: String ticket: String serial: Int watch: String }
# [DAW-STORE-GIT-BROWSE] One version in the song's git history: how it came about, what it says changed, and how often it touched each track. The past holds them oldest first.
union VersionKind { HandVersion {} PromptVersion {} OutsideVersion {} StepVersion {} }
type VersionTouch { touchedPart: String touchedTimes: Int }
type SongVersion { versionId: String versionDay: String versionTime: String versionKind: VersionKind versionLines: List<String> versionPrompt: String versionTouches: List<VersionTouch> }
type SongPast { pastVersions: List<SongVersion> pastParts: List<String> pastChosen: String pastFrom: Int pastPath: String pastStale: Bool pastTicket: String pastSerial: Int pastNote: String }
# [PROMPT-TARGET] What a prompt acts on: the project, or one track's patch, AI instrument, AI notes or singing. The one prompt box serves them all.
union PromptKind { ProjectPrompt {} PatchPrompt {} InstrumentPrompt {} NotesPrompt {} SingingPrompt {} }
type PromptAim { aimKind: PromptKind aimTrack: String }
# [PROMPT-TURN] What the box shows of a turn: the words sent, what the agent said, planned and called, and each edit made, keyed so an update replaces its line.
union PromptLineKind { YouSaid {} AgentSaid {} AgentPlanned {} AgentCalled {} EditMade {} }
type PromptLine { lineKind: PromptLineKind lineKey: String lineText: String lineState: String }
type PromptOption { optionId: String optionName: String optionKind: String }
type PromptAsk { askRpc: String askTitle: String askOptions: List<PromptOption> }
# promptSent is the words of the turn under way or just finished, and promptSong the file of the song they were about; promptMark is the revision its last edit left, so a turn's edits share one undo. promptSpoken says the turn's words were spoken (promptHeard holds spoken words until they are sent), and promptEdits what the turn changed so far.
# [PROMPT-MODE] OnePrompt: each prompt stands alone and acts. Conversation: the agent remembers, and the box keeps the whole exchange.
union PromptMode { OnePrompt {} Conversation {} }
type PromptBox { promptShown: Bool promptMode: PromptMode promptEarlier: Bool promptSetup: Bool promptAim: PromptAim promptWords: String promptSent: String promptSong: String promptSpoken: Bool promptHeard: String promptEdits: List<String> promptLines: List<PromptLine> promptAsks: List<PromptAsk> promptMark: Int }
# [PROMPT-AGENT-LINK] The ACP connection to whichever agent the user points at. linkCarries: it takes MCP over ACP; linkEmbeds: it takes the song as a resource; linkTools: the stdio door to Studio's tools for an agent that does not carry them; linkToolLanes: what each server started there has been told.
union AgentPhase { AgentOff {} AgentGreeting {} AgentOpening {} AgentReady {} AgentWorking {} AgentStopping {} AgentFailed { agentFault: String } }
# [PROMPT-CHILD] A long-lived child process Studio talks to through files in one folder: writes said so far, characters read and the file's size at that look.
type ChildTalk { talkFolder: String talkSerial: Int talkSaid: Int talkRead: Int talkSize: Int }
# [PROMPT-VOICE] The microphone behind the prompt box, held by a listener program: earBefore is what the box held when listening began.
union VoicePhase { EarOff {} EarStarting {} EarIdle {} EarHearing {} EarFinishing {} EarFailed { voiceFault: String } }
type VoiceEar { earPhase: VoicePhase earHandsFree: Bool earDips: Bool earProgram: String earTalk: ChildTalk earBuffer: String earBefore: String }
type AgentAnswer { answerKey: String answerBody: String }
type AgentLink { linkPhase: AgentPhase linkAddress: String linkProgram: String linkTokenFile: String linkHeader: String linkTalk: ChildTalk linkCarries: Bool linkEmbeds: Bool linkTools: ChildTalk linkToolBuffer: String linkToolLanes: List<ChildTalk> linkBuffer: String linkRpc: Int linkSession: String linkAnswers: List<AgentAnswer> linkOutbox: List<String> }
# [SINGING-DESK] The prompt box's singing target. singMelody is a track's name, or "" for a line made up over the song's chords.
type SungTake { takeFile: String takeWords: String takeFrom: Float takeUntil: Float }
union SingingPhase { SingingIdle {} SingingAsked { askedScript: String } SingingNow {} }
type SingingState { singModel: String singVoice: String singMelody: String singProgram: String singTakes: List<SungTake> singSerial: Int singFile: String singWords: String singSong: String singTempo: Float singTempos: List<TempoChange> singPhase: SingingPhase }
type HeldKeys { fineHeld: Bool commandHeld: Bool }
# [DAW-ERRORS] One thing that went wrong: which part of Studio said so, its own words, when it last happened (Unix seconds) and how often.
type Trouble { troubleFrom: String troubleText: String troubleAt: Int troubleCount: Int }
type Editor<G,M> { skin: M graph: G past: List<GraphSnapshot<G>> future: List<GraphSnapshot<G>> gesture: List<GraphSnapshot<G>> paletteShown: Bool instrumentShown: Bool panelTop: Int detailsShown: Bool paletteDrag: String paletteTop: Int note: Int armedNote: Int positions: List<NodePosition> flowPositions: List<NodePosition> panX: Float panY: Float canvasZoom: Float panning: PatchPan dragging: Int grabX: Float grabY: Float layoutRevision: Int selected: Int nextIdentity: Int source: Int outlet: Int wireDragging: Bool wireMonitor: Bool wireX: Float wireY: Float selectedCable: Int revision: Int message: String workerPath: String audioPath: String pluginPath: String scanQueue: List<String> scanWarning: String catalog: List<PluginClass> pluginBindings: List<PluginBinding> sampleSerial: Int sampleTicket: String pluginSerial: Int patchWindowSerial: Int editorWindows: List<PluginWindow> pluginTicket: String pluginClassId: String cards: List<CardMarks> art: List<CardArt> page: Page outputEdit: OutputEdit laneTop: Int laneZoom: Float laneStart: Float laneTraces: List<List<PathStep>> laneCurves: List<List<LaneCurve>> overview: List<PathStep> song: Arrangement songPath: String renderer: String track: Int patchTrack: Int selectedNote: Int rollDrag: RollDrag rollBar: Int sectionSlot: Int clipDrag: ClipDrag clipFrom: Float clipBoard: ClipBoard sectionHold: SectionHold sectionCurve: Int sectionAt: Int proposal: Proposal matches: List<MatchChoice> playStart: Int playEnd: Int playBeat: Float playClock: Float looping: Bool songTicket: String meters: List<Meter> keymap: Keymap keysPath: String mixFader: MixFader dial: DialTurn dialOffset: Int dialEntry: String keysHeld: HeldKeys songWidth: Float songHeight: Float promptBox: PromptBox agentLink: AgentLink voiceEar: VoiceEar singing: SingingState noteRunner: String noteLive: NoteLive keeping: Keeping songPast: SongPast soloed: List<Soloed> troubles: List<Trouble> }
# [LIVE-NOTES-CARD] What the open patch's note module is doing in a playing song, as its conductor last said, with its plan and the frame the play has reached.
type NoteLive { livePhase: String liveFault: String liveAhead: Int liveMade: Int liveLate: Int liveSpeed: Float liveAt: Int liveSerial: Int livePlan: NotePlan }
union EditorAction { EditClip { clipEdit: ClipEdit } NoteTap { noteTap: String } NoteField { noteField: String } ShowPalette {} PaletteText {} RunCommand { commandName: String } ShowErrors {} OpenError { errorIndex: Int } CopyError { errorIndex: Int } ClearErrors {} PatchSurface {} ClosePluginWindow { identity: Int } OpenPluginWindow { identity: Int } Undo {} Redo {} Add { kind: String } Select { identity: Int } Source { identity: Int outlet: Int } Connect { identity: Int inlet: Int } Disconnect { identity: Int inlet: Int } RemoveCable {} Remove {} EditParameter { identity: Int key: String } EditFormula { identity: Int } Modulate { identity: Int key: String } Surface {} ShowModules {} ShowDetails {} ShowInstrument { shown: Bool } PluginPath {} LoadSample {} BuiltinSample {} EditTiming {} EditTempoAt { beat: Float } ClearTiming {} TempoText {} SinceText {} PickMeter {} ApplyTiming {} ShowSettings {} SaveSettings {} ShowPage { page: Page } PickTrack { index: Int bar: Int } SelectNote { index: Int } SetVelocity { value: Float } AdjustMix { index: Int gain: Float pan: Float } AdjustBusGain { name: String gain: Float } MuteTrack { index: Int } MuteBus { name: String } SoloChannel { soloChannel: Soloed } SoloAlone { soloChannel: Soloed } ClearSolos {} PickRouteCable { index: Int } AdjustCableLevel { fromBus: Bool source: String destination: String level: Float } UnplugCable { fromBus: Bool source: String destination: String } ScrollLanes { top: Int } ZoomLanes { factor: Float } PanLanes { beat: Float } ZoomCanvas { factor: Float } ChooseOutput { index: Int offset: Int } NewGroup {} GroupName {} CommitGroup {} CloseOutput {} AssignBus { index: Int bus: String } OpenTrack { index: Int } PlaySong {} RenderSong {} StopSong {} ToggleLoop {} MoveEnd { bar: Int } MoveStart { bar: Int } ScrubSong { bar: Int } ClearMeter { name: String } SaveProject {} ShowPrompt { aim: PromptAim } PromptText {} SendPrompt {} StopPrompt {} ClosePrompt {} ChooseMode { mode: PromptMode } ShowEarlier {} ShowAgent {} AgentAddress {} AgentKeyFile {} AgentKeyHeader {} SaveAgent {} Talk {} HandsFree {} DipSong {} HushVoice {} SingWith {} SingAs {} SingTo {} AnswerPrompt { answeredRpc: String chosenOption: String } UseKeymap { name: String } LoadKeymap {} Controls {} PickVersion { versionId: String } StepVersions { steps: Int } RestoreVersion {} }
