typeDiagram
type PhaserConfig { sampleRate: Float stages: Int rateHz: Float minHz: Float maxHz: Float feedback: Float stereoPhase: Float mix: Float }
type PhaserState { leftIn: List<Float> leftOut: List<Float> rightIn: List<Float> rightOut: List<Float> fbLeft: Float fbRight: Float phase: Float }
