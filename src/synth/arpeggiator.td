typeDiagram
union ArpPattern { ArpUp {} ArpDown {} ArpUpDown {} ArpDownUp {} ArpConverge {} ArpDiverge {} ArpAsPlayed {} ArpRandom {} }
type ArpConfig { sampleRate: Float bpm: Float division: Int pattern: ArpPattern octaves: Int gate: Float swing: Float velocity: Float seed: Int }
type ArpState { totalFrames: Int emittedSteps: Int activePitch: Int gateOffFrame: Int }
