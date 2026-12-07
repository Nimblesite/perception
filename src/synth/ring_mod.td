typeDiagram
type RingModConfig { sampleRate: Float carrierHz: Float mix: Float }
type RingModState { phase: Float }
type FreqShiftConfig { sampleRate: Float shiftHz: Float mix: Float }
type HilbertStage { x1: Float x2: Float y1: Float y2: Float }
type FreqShiftState { iStages: List<HilbertStage> qStages: List<HilbertStage> iPrev: Float phase: Float }
type AutoPanConfig { sampleRate: Float rateHz: Float depth: Float stereoPhase: Float }
type AutoPanState { phase: Float }
