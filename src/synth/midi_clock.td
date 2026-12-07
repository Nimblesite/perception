typeDiagram
union MidiClockMessage { MidiTimingClock {} MidiStart {} MidiContinue {} MidiStop {} MidiSongPosition { sixteenths: Int } }
type MidiClockEvent { frame: Int message: MidiClockMessage }
type MidiClockGen { running: Bool totalFrames: Int emittedClocks: Int }
type MidiClockFollower { running: Bool lastClockFrame: Int clockCount: Int bpm: Float positionSixteenths: Int }
