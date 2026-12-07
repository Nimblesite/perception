typeDiagram
union ChordQuality { MajorTriad {} MinorTriad {} DiminishedTriad {} AugmentedTriad {} Sus2 {} Sus4 {} Major7 {} Minor7 {} Dominant7 {} HalfDim7 {} Dim7 {} Major9 {} Minor9 {} Dominant9 {} }
union VoicingStyle { CloseVoicing {} Drop2Voicing {} Drop3Voicing {} OpenSpreadVoicing {} }
type ChordSpec { rootMidi: Int quality: ChordQuality inversion: Int voicing: VoicingStyle }
