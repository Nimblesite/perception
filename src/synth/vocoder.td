typeDiagram
type VocoderConfig { sampleRate: Float bands: Int lowHz: Float highHz: Float q: Float attack: Float release: Float formantShift: Float sibilanceMix: Float mix: Float }
type VocoderBandState { m1: Float m2: Float c1: Float c2: Float env: Float }
type VocoderState { bandStates: List<VocoderBandState> sib1: Float sib2: Float }
