typeDiagram
type GranDelayConfig { sampleRate: Float grainMs: Float pitchSemitones: Float reverse: Bool sprayMs: Float feedback: Float stereoSpread: Float freeze: Bool mix: Float seed: Int }
type CloudGrain { age: Int dur: Int readPos: Float panL: Float panR: Float }
type GranDelayState { lineL: DelayLine lineR: DelayLine grains: List<CloudGrain> spawnCount: Int }
