typeDiagram
union KeyMode { MajorMode {} MinorMode {} }
type TempoEstimate { bpm: Float confidence: Float }
type KeyEstimate { tonic: Int mode: KeyMode name: String confidence: Float chroma: List<Float> }
type TempoKeyReport { tempo: TempoEstimate key: KeyEstimate }
