typeDiagram
union LadderMode { LadderLp24 {} LadderLp12 {} LadderBp24 {} LadderHp24 {} }
type LadderConfig { sampleRate: Float cutoff: Float resonance: Float drive: Float bassComp: Float mode: LadderMode }
type LadderState { s1: Float s2: Float s3: Float s4: Float }
type LadderSample { sample: Float next: LadderState }
type SuperOscConfig { sampleRate: Float frequency: Float waveform: Waveform pulseWidth: Float voices: Int detuneCents: Float stereoWidth: Float subLevel: Float seed: Int }
type SuperOscState { phases: List<Float> subPhase: Float }
type KickConfig { sampleRate: Float baseHz: Float pitchStartHz: Float pitchDecayMs: Float ampDecayMs: Float click: Float drive: Float }
type SnareConfig { sampleRate: Float toneHz: Float toneDecayMs: Float snapLevel: Float snapDecayMs: Float snapHz: Float seed: Int }
type HatConfig { sampleRate: Float baseHz: Float decayMs: Float toneHz: Float metallic: Float seed: Int }
union FmAlgorithm { FmStack {} FmTree {} FmBranch {} FmParallelPairs {} FmFan {} FmTripleStack {} FmSingleMod {} FmAdditive {} }
type FmOperator { ratio: Float detuneCents: Float level: Float index: Float feedback: Float }
type FmConfig { sampleRate: Float frequency: Float algorithm: FmAlgorithm op1: FmOperator op2: FmOperator op3: FmOperator op4: FmOperator }
type FmState { p1: Float p2: Float p3: Float p4: Float fbPrev: Float fbPrev2: Float }
union StealMode { StealOldest {} StealQuietest {} StealLowest {} StealHighest {} MonoLegato {} }
union VoiceStage { VoiceIdle {} VoiceHeld {} VoiceSustained {} VoiceReleasing {} }
type PolyVoiceSlot { id: Int stage: VoiceStage note: Int velocity: Float currentNote: Float age: Float gateCount: Int }
type PolyConfig { maxVoices: Int stealMode: StealMode bendRange: Float glideSeconds: Float }
type PolyPool { config: PolyConfig voices: List<PolyVoiceSlot> heldStack: List<Int> sustainPedal: Bool pitchBend: Float stolenCount: Int }
union MidiClockMessage { MidiTimingClock {} MidiStart {} MidiContinue {} MidiStop {} MidiSongPosition { sixteenths: Int } }
type MidiClockEvent { frame: Int message: MidiClockMessage }
type MidiClockGen { running: Bool totalFrames: Int emittedClocks: Int }
type MidiClockFollower { running: Bool lastClockFrame: Int clockCount: Int bpm: Float positionSixteenths: Int }
union ArpPattern { ArpUp {} ArpDown {} ArpUpDown {} ArpDownUp {} ArpConverge {} ArpDiverge {} ArpAsPlayed {} ArpRandom {} }
type ArpConfig { sampleRate: Float bpm: Float division: Int pattern: ArpPattern octaves: Int gate: Float swing: Float velocity: Float seed: Int }
type ArpState { totalFrames: Int emittedSteps: Int activePitch: Int gateOffFrame: Int }
type SliceConfig { sampleRate: Float sensitivity: Float minGapMs: Float snapZeroCrossing: Bool }
type SliceMarker { frame: Int strength: Float }
union ChordQuality { MajorTriad {} MinorTriad {} DiminishedTriad {} AugmentedTriad {} Sus2 {} Sus4 {} Major7 {} Minor7 {} Dominant7 {} HalfDim7 {} Dim7 {} Major9 {} Minor9 {} Dominant9 {} }
union VoicingStyle { CloseVoicing {} Drop2Voicing {} Drop3Voicing {} OpenSpreadVoicing {} }
type ChordSpec { rootMidi: Int quality: ChordQuality inversion: Int voicing: VoicingStyle }
type TuningScale { label: String degreesCents: List<Float> periodCents: Float }
type GrooveConfig { sampleRate: Float bpm: Float stepsPerBeat: Float midiNote: Int accentVelocity: Float normalVelocity: Float swing: Float humanizeMs: Float probability: Float seed: Int }
type AutoTuneConfig { sampleRate: Float minHz: Float maxHz: Float threshold: Float strength: Float deadzoneCents: Float keepFormants: Bool fftSize: Int mix: Float }
type AutoTuneResult { samples: List<Float> detectedHz: Float detectedMidi: Float targetMidi: Int appliedSemitones: Float latency: Int voiced: Bool }
union KeyMode { MajorMode {} MinorMode {} }
type TempoEstimate { bpm: Float confidence: Float }
type KeyEstimate { tonic: Int mode: KeyMode name: String confidence: Float chroma: List<Float> }
type TempoKeyReport { tempo: TempoEstimate key: KeyEstimate }
union OscInputEvent { OscNoteIn { frame: Int pitch: Int velocity: Float } OscControlIn { frame: Int outlet: Int value: Float } OscSilenceIn { frame: Int } }
union OscNoteKind { OscNoteOn {} OscNoteOff {} }
type OscNoteOut { frame: Int kind: OscNoteKind pitch: Int velocity: Float }
type OscInputState { smoother: SmootherConfig heldNotes: List<Int> controls: List<SmootherState> targets: List<Float> }
union AcidWave { AcidSaw {} AcidSquare {} }
type AcidStep { midi: Int gate: Bool accent: Bool slide: Bool }
type AcidConfig { sampleRate: Float bpm: Float wave: AcidWave cutoffHz: Float resonance: Float envMod: Float decaySec: Float accentAmt: Float drive: Float }
