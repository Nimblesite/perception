typeDiagram
type SuperOscConfig { sampleRate: Float frequency: Float waveform: Waveform pulseWidth: Float voices: Int detuneCents: Float stereoWidth: Float subLevel: Float seed: Int }
type SuperOscState { phases: List<Float> subPhase: Float }
