typeDiagram
type ChorusConfig { sampleRate: Float rateHz: Float depthMs: Float delayMs: Float feedback: Float mix: Float }
type ChorusState { leftLine: DelayLine rightLine: DelayLine phase: Float }
type PingPongConfig { sampleRate: Float leftMs: Float rightMs: Float feedback: Float crossFeed: Float dampHz: Float mix: Float }
type PingPongState { leftLine: DelayLine rightLine: DelayLine dampLeft: Float dampRight: Float }
type PhaserConfig { sampleRate: Float stages: Int rateHz: Float minHz: Float maxHz: Float feedback: Float stereoPhase: Float mix: Float }
type PhaserState { leftIn: List<Float> leftOut: List<Float> rightIn: List<Float> rightOut: List<Float> fbLeft: Float fbRight: Float phase: Float }
union Vowel { VowelA {} VowelE {} VowelI {} VowelO {} VowelU {} }
type FormantConfig { sampleRate: Float vowelPos: Float shiftOctaves: Float resonance: Float mix: Float }
type CrushConfig { bits: Float downsample: Float dither: Bool mix: Float seed: Int }
type CrushState { held: List<Float> accum: Float frameCount: Int }
type TubeConfig { sampleRate: Float drive: Float bias: Float mix: Float }
type TubeState { prevIn: List<Float> prevOut: List<Float> }
type CombConfig { sampleRate: Float frequency: Float feedback: Float damping: Float mix: Float }
type CombState { line: DelayLine damp: Float }
type ResonatorBankConfig { sampleRate: Float frequencies: List<Float> feedback: Float damping: Float stereoSpread: Float mix: Float }
type ResonatorBankState { combs: List<CombState> }
type RingModConfig { sampleRate: Float carrierHz: Float mix: Float }
type RingModState { phase: Float }
type FreqShiftConfig { sampleRate: Float shiftHz: Float mix: Float }
type HilbertStage { x1: Float x2: Float y1: Float y2: Float }
type FreqShiftState { iStages: List<HilbertStage> qStages: List<HilbertStage> iPrev: Float phase: Float }
type AutoPanConfig { sampleRate: Float rateHz: Float depth: Float stereoPhase: Float }
type AutoPanState { phase: Float }
type ShimmerConfig { sampleRate: Float size: Float decay: Float damping: Float shimmer: Float shiftSemitones: Float width: Float mix: Float }
type ShimmerState { lines: List<DelayLine> damped: List<Float> shifterLine: DelayLine shifterPhase: Float }
type VocoderConfig { sampleRate: Float bands: Int lowHz: Float highHz: Float q: Float attack: Float release: Float formantShift: Float sibilanceMix: Float mix: Float }
type VocoderBandState { m1: Float m2: Float c1: Float c2: Float env: Float }
type VocoderState { bandStates: List<VocoderBandState> sib1: Float sib2: Float }
type GranDelayConfig { sampleRate: Float grainMs: Float pitchSemitones: Float reverse: Bool sprayMs: Float feedback: Float stereoSpread: Float freeze: Bool mix: Float seed: Int }
type CloudGrain { age: Int dur: Int readPos: Float panL: Float panR: Float }
type GranDelayState { lineL: DelayLine lineR: DelayLine grains: List<CloudGrain> spawnCount: Int }
union LpgMode { LpgBoth {} LpgVca {} LpgFilter {} }
type WavefolderConfig { sampleRate: Float drive: Float symmetry: Float stages: Int mix: Float }
type WavefolderState { dcIn: Float dcOut: Float }
type LpgConfig { sampleRate: Float decaySec: Float offset: Float resonance: Float mode: LpgMode }
type LpgState { vactrol: Float s1: Float s2: Float }
union RotarySpeed { RotaryBrake {} RotarySlow {} RotaryFast {} }
type RotaryConfig { sampleRate: Float speed: RotarySpeed drive: Float hornDepth: Float drumDepth: Float stereoWidth: Float mix: Float }
type RotaryState { hornPhase: Float drumPhase: Float hornHz: Float drumHz: Float lp1: Float lp2: Float hp1: Float hp2: Float hornLine: DelayLine drumLine: DelayLine }
type SpringConfig { sampleRate: Float decay: Float dispersion: Float tone: Float drip: Float width: Float mix: Float }
type SpringState { lineA: DelayLine lineB: DelayLine chirpA: List<Float> chirpB: List<Float> lpA: Float lpB: Float }
