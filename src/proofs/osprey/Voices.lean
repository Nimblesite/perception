import PhysicalKernels
/- Theorems about src/synth/src/midi_oscillators.ospml and string_voices.ospml: which note a note-off ends, and which string a new note
   takes (MIDI 1.0 Detailed Specification, https://midi.org/midi-1-0-detailed-specification: a note-off ends the note of its own number
   and channel). -/
open Osprey
namespace synth
variable {α : Type}

--! type MidiVoice
--! type HostNote
--! type StringVoice
--! MidiOscillators::event (tail : Int) (voice : MidiVoice α) (note : HostNote) : MidiVoice α
--! StringVoices::rank (voice : StringVoice) : Int

/-- [SYNTH-MODULES-MIDIOSCILLATORS] A note-off ends a sounding note only when its number, channel and identity are all that note's: it goes to
    its release and keeps its pitch and velocity. Any other note-off, and one for a voice that is not sounding, changes nothing. A note-on always
    takes the voice. -/
theorem onlyItsOwnNoteOffEndsANote (tail : Int) (voice : MidiVoice α) (note : HostNote) :
    ((note.kind == 1 && Compared.less (Flt.lit 0 0) note.velocity) = false →
      ((voice.active = false ∨ (note.pitch == voice.pitch) = false ∨ (note.channel == voice.channel) = false ∨ (note.identity == voice.noteIdentity) = false) →
        MidiOscillators.event tail voice note = voice) ∧
      (voice.active = true → (note.pitch == voice.pitch) = true → (note.channel == voice.channel) = true → (note.identity == voice.noteIdentity) = true →
        MidiOscillators.event tail voice note = { voice with active := false, releaseRemaining := tail, releaseLength := tail })) ∧
    ((note.kind == 1 && Compared.less (Flt.lit 0 0) note.velocity) = true → MidiOscillators.event tail voice note =
      ⟨voice.kernel, note.pitch, note.channel, note.identity, note.velocity, true, 0, 0⟩) := by
  unfold MidiOscillators.event
  refine ⟨fun off => ⟨fun other => ?_, fun a b c d => by rw [off, a, b, c, d]; rfl⟩, fun on => by rw [on]⟩
  rw [off]
  cases a : voice.active <;> cases b : note.pitch == voice.pitch <;> cases c : note.channel == voice.channel <;>
    cases d : note.identity == voice.noteIdentity <;> first
    | rfl
    | (rw [a, b, c, d] at other; exact other.elim Bool.noConfusion fun h => h.elim Bool.noConfusion fun h => h.elim Bool.noConfusion Bool.noConfusion)

/-- [SYNTH-MODULES-STRINGVOICES] The string a new note takes, by rank: a silent one before any that sounds, a released one before any still held
    (held for under a billion samples, released for under two billion), the one released longest ago before later ones, and the oldest held one
    before newer ones. So the newest note is the last to go. -/
theorem theNewestStringGoesLast (silent early late old new : StringVoice) (releasedEarly releasedLate ageOld ageNew : Nat)
    (quiet : silent.active = false)
    (letGo : early.active = true ∧ early.releasing = true ∧ late.active = true ∧ late.releasing = true)
    (kept : old.active = true ∧ old.releasing = false ∧ new.active = true ∧ new.releasing = false)
    (since : early.released = releasedEarly ∧ late.released = releasedLate ∧ old.age = ageOld ∧ new.age = ageNew)
    (order : releasedLate < releasedEarly ∧ releasedEarly < 2000000000 ∧ ageNew < ageOld ∧ ageOld < 1000000000) :
    Compared.less (StringVoices.rank new) (StringVoices.rank old) = true ∧
    Compared.less (StringVoices.rank old) (StringVoices.rank late) = true ∧
    Compared.less (StringVoices.rank late) (StringVoices.rank early) = true ∧
    Compared.less (StringVoices.rank early) (StringVoices.rank silent) = true := by
  have ⟨e1, e2, l1, l2⟩ := letGo
  have ⟨o1, o2, n1, n2⟩ := kept
  have ⟨since1, since2, since3, since4⟩ := since
  have ⟨one, two, three, four⟩ := order
  have rankOf : ∀ (voice : StringVoice) (released : Nat), voice.active = true → voice.releasing = true → voice.released = released →
      released < 2000000000 → StringVoices.rank voice = ((1000000000 + released : Nat) : Int) := by
    intro voice released active releasing is under
    unfold StringVoices.rank; rw [active, releasing, is]
    exact satAdd_nat (Nat.le_trans (Nat.add_le_add_left (Nat.le_of_lt under) 1000000000) (Nat.le_of_ble_eq_true rfl))
  rw [rankOf early _ e1 e2 since1 two, rankOf late _ l1 l2 since2 (Nat.lt_trans one two),
    show StringVoices.rank old = (ageOld : Int) by unfold StringVoices.rank; rw [o1, o2]; exact since3,
    show StringVoices.rank new = (ageNew : Int) by unfold StringVoices.rank; rw [n1, n2]; exact since4,
    show StringVoices.rank silent = ((3000000000 : Nat) : Int) by unfold StringVoices.rank; rw [quiet]; rfl]
  exact ⟨less_true three, less_true (Nat.lt_of_lt_of_le four (Nat.le_add_right _ _)), less_true (Nat.add_lt_add_left one _),
    less_true (Nat.add_lt_add_left two 1000000000)⟩

end synth
