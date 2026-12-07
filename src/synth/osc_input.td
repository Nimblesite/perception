typeDiagram
union OscInputEvent { OscNoteIn { frame: Int pitch: Int velocity: Float } OscControlIn { frame: Int outlet: Int value: Float } OscSilenceIn { frame: Int } }
union OscNoteKind { OscNoteOn {} OscNoteOff {} }
type OscNoteOut { frame: Int kind: OscNoteKind pitch: Int velocity: Float }
type OscInputState { smoother: SmootherConfig heldNotes: List<Int> controls: List<SmootherState> targets: List<Float> }
