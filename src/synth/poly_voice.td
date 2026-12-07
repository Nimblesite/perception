typeDiagram
union StealMode { StealOldest {} StealQuietest {} StealLowest {} StealHighest {} MonoLegato {} }
union VoiceStage { VoiceIdle {} VoiceHeld {} VoiceSustained {} VoiceReleasing {} }
type PolyVoiceSlot { id: Int stage: VoiceStage note: Int velocity: Float currentNote: Float age: Float gateCount: Int }
type PolyConfig { maxVoices: Int stealMode: StealMode bendRange: Float glideSeconds: Float }
type PolyPool { config: PolyConfig voices: List<PolyVoiceSlot> heldStack: List<Int> sustainPedal: Bool pitchBend: Float stolenCount: Int }
