typeDiagram
# osprey namespace daw
# [SYNTH-ADVANCED-NEURAL] What a prompt-driven model is told about the track it plays in, and what it says about itself.
# Beats are quarter notes from the song's start, as in daw.td.
type TrackKey { tonic: Int mode: String confidence: Float }
type ChordSpan { bar: Int root: Int quality: String }
type ContextNote { pitch: Int velocity: Float start: Float length: Float }
# The tempo and meter from a beat on. The first span starts at beat 0; a project has one until it can change tempo.
type TimingSpan { beat: Float tempo: Float meterTop: Int meterBottom: Int }
type TrackContext { title: String tempo: Float meterTop: Int meterBottom: Int timing: List<TimingSpan> sampleRate: Int key: TrackKey chords: List<ChordSpan> notes: List<ContextNote> }
# How a model takes one part of the context: "input" is a real model input, "words" is text added to the prompt,
# "applied" is done to the audio afterwards, "ignored" never reaches it.
type ContextUse { part: String how: String }
# A singing model's voice; its licence can differ from the model's. Other models list none.
type ModelVoice { id: String name: String licence: String }
# A number the model really takes. One that changes while "playing" is heard from the frame it changes on; any other,
# from the next "start".
type ModelSetting { key: String label: String minimum: Float maximum: Float initial: Float change: String }
type ModelManifest { id: String provider: String name: String licence: String delivery: String place: String needs: String uses: List<ContextUse> voices: List<ModelVoice> settings: List<ModelSetting> }
