typeDiagram
union Waveform { Sine {} Saw {} Pulse {} Triangle {} }
type OscillatorConfig { sampleRate: Float frequency: Float pulseWidth: Float waveform: Waveform }
type OscillatorState { phase: Float }
type OscillatorSample { sample: Float next: OscillatorState }
type EnvelopeConfig { sampleRate: Float attack: Float decay: Float sustain: Float release: Float }
union EnvelopeStage { Idle {} Attack {} Decay {} Sustain {} Release {} }
type EnvelopeState { stage: EnvelopeStage level: Float releaseStep: Float }
union LfoShape { LfoSine {} LfoTriangle {} LfoRampUp {} LfoRampDown {} LfoSquare {} LfoHold {} LfoDrift {} }
type EnvelopeVoice { envelope: EnvelopeState pitch: Int channel: Int noteIdentity: Int velocity: Float }
type CompressorConfig { sampleRate: Float threshold: Float ratio: Float knee: Float attack: Float release: Float window: Float detector: Float makeup: Float }
union EqShape { Bell {} LowShelf {} HighShelf {} Notch {} BandPass {} Tilt {} HighPass {} LowPass {} }
type EqBand { shape: EqShape frequency: Float gain: Float q: Float slope: Int }
union EqPlacement { BothSides {} LeftSide {} RightSide {} MidSide {} SideOnly {} }
type PlacedBand { band: EqBand placement: EqPlacement }
type Biquad { b0: Float b1: Float b2: Float a1: Float a2: Float }
type FilterConfig { sampleRate: Float cutoff: Float resonance: Float }
type FilterCoefficients { a1: Float a2: Float a3: Float k: Float }
union FilterSchedule { LiveFilter {} FixedFilter { coefficients: FilterCoefficients } }
type FilterState { integratorOne: Float integratorTwo: Float }
type FilterSample { low: Float band: Float high: Float next: FilterState }
union Fault { InvalidConfiguration { detail: String } ExhaustedCapacity { detail: String } MissingResource { detail: String } IncompatibleLayout { detail: String } NumericalFailure { detail: String } }
