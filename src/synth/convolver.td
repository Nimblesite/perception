typeDiagram
type ConvolverConfig { sampleRate: Float blockSize: Int preDelayMs: Float normalize: Bool mix: Float }
type ConvolverIr { blockSize: Int irFrames: Int partitions: List<List<List<Complex>>> }
type ConvolverResult { channels: List<List<Float>> tail: List<List<Float>> }
