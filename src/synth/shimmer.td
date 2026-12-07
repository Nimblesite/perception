typeDiagram
type ShimmerConfig { sampleRate: Float size: Float decay: Float damping: Float shimmer: Float shiftSemitones: Float width: Float mix: Float }
type ShimmerState { lines: List<DelayLine> damped: List<Float> shifterLine: DelayLine shifterPhase: Float }
