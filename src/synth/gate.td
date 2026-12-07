typeDiagram
type GateConfig { sampleRate: Float threshold: Float hysteresis: Float ratio: Float floorDb: Float attack: Float hold: Float release: Float highPass: Float }
type GateState { open: Bool holdRemaining: Int gainDb: Float sideIn: List<Float> sideOut: List<Float> }
