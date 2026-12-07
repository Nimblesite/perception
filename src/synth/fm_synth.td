typeDiagram
union FmAlgorithm { FmStack {} FmTree {} FmBranch {} FmParallelPairs {} FmFan {} FmTripleStack {} FmSingleMod {} FmAdditive {} }
type FmOperator { ratio: Float detuneCents: Float level: Float index: Float feedback: Float }
type FmConfig { sampleRate: Float frequency: Float algorithm: FmAlgorithm op1: FmOperator op2: FmOperator op3: FmOperator op4: FmOperator }
type FmState { p1: Float p2: Float p3: Float p4: Float fbPrev: Float fbPrev2: Float }
