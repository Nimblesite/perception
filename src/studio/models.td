typeDiagram
# osprey namespace daw
# [SYNTH-ADVANCED-NEURAL] What a prompt-driven model is told about the track it plays in, and what it says about itself.
# Beats are quarter notes from the song's start, as in daw.td.
type TrackKey { tonic: Int mode: String confidence: Float }
type ChordSpan { bar: Int root: Int quality: String }
type ContextNote { pitch: Int velocity: Float start: Float length: Float }
type TrackContext { title: String tempo: Float meterTop: Int meterBottom: Int sampleRate: Int key: TrackKey chords: List<ChordSpan> notes: List<ContextNote> }
# How a model takes one part of the context: "input" is a real model input, "words" is text added to the prompt,
# "applied" is done to the audio afterwards, "ignored" never reaches it.
type ContextUse { part: String how: String }
# A singing model's voice; its licence can differ from the model's. Other models list none.
type ModelVoice { id: String name: String licence: String }
type ModelManifest { id: String name: String licence: String delivery: String place: String needs: String uses: List<ContextUse> voices: List<ModelVoice> }
