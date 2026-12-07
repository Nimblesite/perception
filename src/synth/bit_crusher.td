typeDiagram
type CrushConfig { bits: Float downsample: Float dither: Bool mix: Float seed: Int }
type CrushState { held: List<Float> accum: Float frameCount: Int }
type TubeConfig { sampleRate: Float drive: Float bias: Float mix: Float }
type TubeState { prevIn: List<Float> prevOut: List<Float> }
