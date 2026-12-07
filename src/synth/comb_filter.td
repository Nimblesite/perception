typeDiagram
type CombConfig { sampleRate: Float frequency: Float feedback: Float damping: Float mix: Float }
type CombState { line: DelayLine damp: Float }
type ResonatorBankConfig { sampleRate: Float frequencies: List<Float> feedback: Float damping: Float stereoSpread: Float mix: Float }
type ResonatorBankState { combs: List<CombState> }
