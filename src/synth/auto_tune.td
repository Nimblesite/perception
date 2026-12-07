typeDiagram
type AutoTuneConfig { sampleRate: Float minHz: Float maxHz: Float threshold: Float strength: Float deadzoneCents: Float keepFormants: Bool fftSize: Int mix: Float }
type AutoTuneResult { samples: List<Float> detectedHz: Float detectedMidi: Float targetMidi: Int appliedSemitones: Float latency: Int voiced: Bool }
