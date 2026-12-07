typeDiagram
union DeEsserMode { SplitBandDeEss {} WidebandDeEss {} }
type DeEsserConfig { sampleRate: Float frequency: Float threshold: Float ratio: Float rangeDb: Float attack: Float release: Float mode: DeEsserMode listen: Bool }
