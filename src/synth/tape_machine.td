typeDiagram
type TapeConfig { sampleRate: Float drive: Float bias: Float headBumpDb: Float headBumpHz: Float hfRolloffHz: Float wowDepthMs: Float flutterDepthMs: Float hissLevel: Float mix: Float seed: Int }
type TapeChannelState { delay: DelayLine hfState: Float dcIn: Float dcOut: Float bump1: Float bump2: Float }
type TapeState { channels: List<TapeChannelState> wowPhase: Float flutterPhase: Float frame: Int }
