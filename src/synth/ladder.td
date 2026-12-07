typeDiagram
union LadderMode { LadderLp24 {} LadderLp12 {} LadderBp24 {} LadderHp24 {} }
type LadderConfig { sampleRate: Float cutoff: Float resonance: Float drive: Float bassComp: Float mode: LadderMode }
type LadderState { s1: Float s2: Float s3: Float s4: Float }
type LadderSample { sample: Float next: LadderState }
