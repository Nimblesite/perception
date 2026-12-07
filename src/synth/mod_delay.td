typeDiagram
type ChorusConfig { sampleRate: Float rateHz: Float depthMs: Float delayMs: Float feedback: Float mix: Float }
type ChorusState { leftLine: DelayLine rightLine: DelayLine phase: Float }
type PingPongConfig { sampleRate: Float leftMs: Float rightMs: Float feedback: Float crossFeed: Float dampHz: Float mix: Float }
type PingPongState { leftLine: DelayLine rightLine: DelayLine dampLeft: Float dampRight: Float }
