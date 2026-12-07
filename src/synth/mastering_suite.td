typeDiagram
type AnalogConfig { sampleRate: Float channelDrive: Float busDrive: Float lowCutHz: Float highCutHz: Float noiseFloor: Float gainTolerance: Float crosstalk: Float railLimit: Float slewRate: Float seed: Int }
type GateConfig { sampleRate: Float threshold: Float hysteresis: Float ratio: Float floorDb: Float attack: Float hold: Float release: Float highPass: Float }
type GateState { open: Bool holdRemaining: Int gainDb: Float sideIn: List<Float> sideOut: List<Float> }
type TransientConfig { sampleRate: Float attackDb: Float sustainDb: Float fastMs: Float slowMs: Float releaseMs: Float }
type TransientState { fastEnv: Float slowEnv: Float sustainEnv: Float }
type ImagerConfig { sampleRate: Float width: Float monoBelowHz: Float balance: Float }
type ConvolverConfig { sampleRate: Float blockSize: Int preDelayMs: Float normalize: Bool mix: Float }
type ConvolverIr { blockSize: Int irFrames: Int partitions: List<List<List<Complex>>> }
type ConvolverResult { channels: List<List<Float>> tail: List<List<Float>> }
type TapeConfig { sampleRate: Float drive: Float bias: Float headBumpDb: Float headBumpHz: Float hfRolloffHz: Float wowDepthMs: Float flutterDepthMs: Float hissLevel: Float mix: Float seed: Int }
type TapeChannelState { delay: DelayLine hfState: Float dcIn: Float dcOut: Float bump1: Float bump2: Float }
type TapeState { channels: List<TapeChannelState> wowPhase: Float flutterPhase: Float frame: Int }
union DeEsserMode { SplitBandDeEss {} WidebandDeEss {} }
type DeEsserConfig { sampleRate: Float frequency: Float threshold: Float ratio: Float rangeDb: Float attack: Float release: Float mode: DeEsserMode listen: Bool }
type MasteringConfig { sampleRate: Float genre: String monoMakerHz: Float width: Float subCutHz: Float airDb: Float tapeDrive: Float targetLufs: Float ceilingDb: Float }
