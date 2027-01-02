import Faults
/- Theorems about src/synth/src/grains.ospml, grain_scheduler.ospml and grain_clouds.ospml: which grains start, when, and what a capture
   keeps (the stream of grains of Roads, CMJ 2(2), 1978, https://doi.org/10.2307/3680222; a pitch mark per cycle as in Moulines and
   Charpentier, Speech Communication 9(5-6), 1990, https://doi.org/10.1016/0167-6393(90)90021-Z). -/
open Osprey
namespace synth

--! type GrainAdmission
--! type GrainOnsets
--! type GrainCloudBlock
--! type GrainBlock
--! type GrainEvent
--! type GrainCaptureState
--! type PitchMarkBlock

--! PitchMarks::collect (held : PitchMarkBlock) (sample : Flt) : PitchMarkBlock

/-- Whether the sample before the one at a place was below zero; before the first one, what the clock remembers. -/
def wasBelow (first : Bool) (samples : List Flt) : Nat → Bool
  | 0 => first
  | index + 1 => match samples[index]? with
    | some sample => Compared.less sample (Flt.lit 0 0)
    | none => false

/-- [SYNTH-MODULES-PITCHMARKS] Over a whole block the clock moves one sample per sample, and the marks are exactly the rising zero
    crossings: the samples at or above zero whose neighbour before, in this block or the one before it, was below zero. -/
theorem marksAreTheRisingCrossings (samples : List Flt) (held : PitchMarkBlock) (start : Nat) (here : held.next.position = start)
    (room : start + samples.length ≤ 9223372036854775807) :
    (foldList samples held PitchMarks.collect).next.position = ((start + samples.length : Nat) : Int) ∧
    ∀ place, place ∈ (foldList samples held PitchMarks.collect).positions ↔ place ∈ held.positions ∨
      ∃ index sample, place = ((start + index : Nat) : Int) ∧ samples[index]? = some sample ∧
        Compared.atMost (Flt.lit 0 0) sample = true ∧ wasBelow held.next.belowZero samples index = true := by
  induction samples generalizing held start with
  | nil => exact ⟨here, fun place => ⟨.inl, fun h => h.elim id fun ⟨_, _, _, there, _⟩ => nomatch there⟩⟩
  | cons sample rest same =>
    have short : start + 1 + rest.length ≤ 9223372036854775807 := by rw [Nat.add_assoc, Nat.add_comm 1]; exact room
    have moved : (PitchMarks.collect held sample).next.position = ((start + 1 : Nat) : Int) := by
      show satAdd held.next.position 1 = _
      rw [here]; exact satAdd_one (Nat.le_trans (Nat.le_add_right _ _) short)
    have ⟨ends, marks⟩ := same (PitchMarks.collect held sample) (start + 1) moved short
    refine ⟨?_, fun place => (marks place).trans ?_⟩
    · show (foldList rest (PitchMarks.collect held sample) PitchMarks.collect).next.position = _
      rw [ends, Nat.add_assoc, Nat.add_comm 1]; rfl
    have shifted : ∀ index, wasBelow (PitchMarks.collect held sample).next.belowZero rest index = wasBelow held.next.belowZero (sample :: rest) (index + 1) := by
      intro index; cases index <;> rfl
    have added : place ∈ (PitchMarks.collect held sample).positions ↔ place ∈ held.positions ∨
        (place = (start : Int) ∧ Compared.atMost (Flt.lit 0 0) sample = true ∧ held.next.belowZero = true) := by
      unfold PitchMarks.collect; dsimp only
      cases below : held.next.belowZero with
      | false => exact ⟨.inl, fun h => h.elim id fun h => Bool.noConfusion h.2.2⟩
      | true => cases above : Compared.atMost (Flt.lit 0 0) sample with
        | false => exact ⟨.inl, fun h => h.elim id fun h => Bool.noConfusion h.2.1⟩
        | true =>
          show place ∈ held.next.position :: held.positions ↔ _
          rw [here]
          exact ⟨fun h => by cases h with
            | head => exact .inr ⟨rfl, rfl, rfl⟩
            | tail _ there => exact .inl there, fun h => h.elim (.tail _) fun h => h.1 ▸ .head _⟩
    constructor
    · intro h
      cases h with
      | inl h => exact (added.1 h).elim .inl fun ⟨at_, above, below⟩ => .inr ⟨0, sample, at_, rfl, above, below⟩
      | inr h =>
        have ⟨index, one, at_, there, above, below⟩ := h
        exact .inr ⟨index + 1, one, by rw [at_, Nat.add_assoc, Nat.add_comm 1], there, above, shifted index ▸ below⟩
    · intro h
      cases h with
      | inl h => exact .inl (added.2 (.inl h))
      | inr h =>
        have ⟨index, one, at_, there, above, below⟩ := h
        cases index with
        | zero => cases there; exact .inl (added.2 (.inr ⟨at_, above, below⟩))
        | succ index => exact .inr ⟨index, one, by rw [at_, Nat.add_assoc, Nat.add_comm 1], there, above, (shifted index).symm ▸ below⟩

--! Sequences::drop (items : List α) (count : Int) : List α
--! GrainCapture::retained (held : GrainCaptureState) (block : List Flt) : List Flt

private theorem dropped_past (one two : List α) (count : Nat) : (one ++ two).drop (one.length + count) = two.drop count := by
  induction one with
  | nil => rw [show ([] : List α).length = 0 from rfl, Nat.zero_add]; rfl
  | cons item rest same => rw [show (item :: rest).length + count = (rest.length + count) + 1 from Nat.succ_add _ _]; exact same
private theorem dropped_within (one two : List α) (count : Nat) (h : count ≤ one.length) : (one ++ two).drop count = one.drop count ++ two := by
  induction one generalizing count with
  | nil => cases count with
    | zero => rfl
    | succ count => exact absurd h (Nat.not_succ_le_zero _)
  | cons item rest same => cases count with
    | zero => rfl
    | succ count => exact same count (Nat.le_of_succ_le_succ h)
private theorem dropped_length (items : List α) (count : Nat) : (items.drop count).length = items.length - count := by
  induction items generalizing count with
  | nil => cases count with
    | zero => rfl
    | succ count => exact (Nat.zero_sub _).symm
  | cons item rest same => cases count with
    | zero => rfl
    | succ count => exact (same count).trans (Nat.succ_sub_succ _ _).symm

/-- [SYNTH-MODULES-GRAINCAPTURE] A capture keeps exactly the newest samples: everything it held and then the block, less the oldest ones
    past its capacity, in order and with none missing. -/
theorem aCaptureKeepsTheNewest (held : GrainCaptureState) (block : List Flt) (capacity : Nat) (size : held.capacity = capacity)
    (room : held.samples.length + block.length ≤ 9223372036854775807) :
    GrainCapture.retained held block = (held.samples ++ block).drop (held.samples.length + block.length - capacity) ∧
    (GrainCapture.retained held block).length = min (held.samples.length + block.length) capacity := by
  have kept : GrainCapture.retained held block = (held.samples ++ block).drop (held.samples.length + block.length - capacity) := by
    unfold GrainCapture.retained Sequences.drop listDrop
    rw [size]
    cases Nat.lt_or_ge block.length capacity with
    | inr long =>
      rw [show Compared.atMost (capacity : Int) (length block) = true from atMost_true long]
      show block.drop (satSub (block.length : Nat) (capacity : Nat)).toNat = _
      rw [satSub_toNat _ _ (Nat.le_trans (Nat.le_add_left _ _) room), carry _ long, dropped_past]
    | inl short =>
      rw [show Compared.atMost (capacity : Int) (length block) = false from atMost_false short]
      show held.samples.drop (satSub (satAdd (held.samples.length : Nat) (block.length : Nat)) (capacity : Nat)).toNat ++ block = _
      rw [satAdd_nat room, satSub_toNat _ _ room, dropped_within]
      exact sub_under (Nat.add_le_add_left (Nat.le_of_lt short) _)
  refine ⟨kept, ?_⟩
  rw [kept, dropped_length, length_append]
  generalize held.samples.length + block.length = all
  cases Nat.lt_or_ge all capacity with
  | inl less => rw [gone (Nat.le_of_lt less)]; exact (if_pos (Nat.le_of_lt less)).symm
  | inr most =>
    rw [sub_back most]
    cases Nat.lt_or_ge capacity all with
    | inl over => exact (if_neg (Nat.not_le_of_gt over)).symm
    | inr same => rw [Nat.le_antisymm same most]; exact (if_pos (Nat.le_refl _)).symm

section
--? Grains::layout : GrainPool → Bool
--? Grains::inside : GrainRegion → Flt → Bool
--? Grains::controls : Int → GrainControls → Bool
--! Grains::admitted (pool : GrainPool) (settings : GrainControls) : GrainPool
--! Grains::canAdmit (pool : GrainPool) : Bool
--! Grains::trigger (pool : GrainPool) (settings : GrainControls) : Result GrainAdmission Fault

/-- [SYNTH-MODULES-GRAINS] A grain is asked for only from a sound pool, at a start inside its region, with sound controls and while both counters
    can still move. A full pool refuses it and keeps every grain it has; only its revision moves. A pool with room adds the new grain after
    the others, at its first sample and under the next identity, and moves both counters by one. So a pool never holds more than its capacity. -/
theorem aFullPoolKeepsItsGrains (pool : GrainPool) (settings : GrainControls) (capacity : Nat) (answer : GrainAdmission)
    (size : pool.capacity = capacity) (fits : pool.voices.length ≤ capacity)
    (given : Grains.trigger pool settings = .Success answer) :
    (Grains.layout pool = true ∧ Grains.inside pool.region settings.start = true ∧ Grains.controls pool.source.length settings = true ∧
      Compared.less pool.revision 9223372036854775807 = true ∧ Compared.less pool.nextIdentity 9223372036854775807 = true) ∧
    answer.pool.voices.length ≤ capacity ∧
    (answer.accepted = true → answer.pool = { pool with
      voices := pool.voices ++ [⟨pool.region, pool.nextIdentity, settings, settings.start, 0⟩]
      revision := satAdd pool.revision 1, nextIdentity := satAdd pool.nextIdentity 1 }) ∧
    (answer.accepted = false → answer.pool = { pool with revision := satAdd pool.revision 1 } ∧ pool.voices.length = capacity) := by
  unfold Grains.trigger at given
  split at given
  · exact Result.noConfusion given
  next sound =>
    have ⟨rest, identities⟩ := both sound
    have ⟨rest, revisions⟩ := both rest
    have ⟨rest, controlled⟩ := both rest
    have ⟨laid, within_⟩ := both rest
    refine ⟨⟨laid, within_, controlled, revisions, identities⟩, ?_⟩
    cases room : Grains.canAdmit pool with
    | false =>
      rw [room] at given; cases given
      refine ⟨fits, fun no => Bool.noConfusion no, fun _ => ⟨rfl, Nat.le_antisymm fits ?_⟩⟩
      cases Nat.lt_or_ge pool.voices.length capacity with
      | inr full => exact full
      | inl less =>
        unfold Grains.canAdmit at room; rw [size] at room
        exact Bool.noConfusion (room.symm.trans (less_true less))
    | true =>
      rw [room] at given; cases given
      refine ⟨?_, fun _ => rfl, fun no => Bool.noConfusion no⟩
      unfold Grains.canAdmit at room; rw [size] at room
      show (pool.voices ++ [_]).length ≤ capacity
      rw [length_append]; exact Nat.le_of_ble_eq_true room
end

section
--? GrainScheduler::continued : GrainOnsets → Int → Result GrainOnsets Fault
--! GrainScheduler::onset (held : GrainOnsets) (end_ : Int) (seed : Int) (interval : Int) : Result GrainOnsets Fault

/-- [SYNTH-MODULES-GRAINSCHEDULER] Every onset the scheduler takes is written down where it falls, and the next one comes exactly `interval`
    samples later, at least one: no onset repeats, goes back or is skipped. An interval below 1, or one past the end of the clock, is an error. -/
theorem onsetsMoveForward (held : GrainOnsets) (end_ seed : Int) (at_ interval : Nat) (here : held.next.nextOnset = at_) :
    (at_ + (interval + 1) ≤ 9223372036854775807 → GrainScheduler.onset held end_ seed (interval + 1 : Nat) =
      GrainScheduler.continued { positions := (at_ : Int) :: held.positions, next := { held.next with nextOnset := ((at_ + (interval + 1) : Nat) : Int), seed } } end_) ∧
    (interval + 1 ≤ 9223372036854775807 → 9223372036854775807 < at_ + (interval + 1) →
      ∃ why, GrainScheduler.onset held end_ seed (interval + 1 : Nat) = .Error why) ∧
    (∃ why, GrainScheduler.onset held end_ seed 0 = .Error why) ∧
    ∃ why, GrainScheduler.onset held end_ seed (.negSucc interval) = .Error why := by
  have one : Compared.atMost (1 : Int) ((interval + 1 : Nat) : Int) = true := rfl
  have zero : Compared.atMost (1 : Int) 0 = false := rfl
  have under : Compared.atMost (1 : Int) (.negSucc interval) = false := rfl
  have refused : ∀ gap, (Compared.atMost (1 : Int) gap && Compared.atMost held.next.nextOnset (satSub 9223372036854775807 gap)) = false →
      GrainScheduler.onset held end_ seed gap = .Error (.ExhaustedCapacity "The grain scheduler exhausted its onset clock.") := by
    intro gap no; unfold GrainScheduler.onset; rw [no]
  have taken : ∀ gap, (Compared.atMost (1 : Int) gap && Compared.atMost held.next.nextOnset (satSub 9223372036854775807 gap)) = true →
      GrainScheduler.onset held end_ seed gap = GrainScheduler.continued
        { positions := held.next.nextOnset :: held.positions, next := { held.next with nextOnset := satAdd held.next.nextOnset gap, seed } } end_ := by
    intro gap yes; unfold GrainScheduler.onset; rw [yes]; rfl
  refine ⟨fun room => (taken _ (both_hold one (by rw [here]; exact fits_under room))).trans (by rw [here, satAdd_nat room]), fun most past => ⟨_, refused _ ?_⟩,
    ⟨_, refused _ (by rw [zero]; exact no_and _)⟩, ⟨_, refused _ (by rw [under]; exact no_and _)⟩⟩
  rw [one, here, passes_over most past]; exact yes_and _
end

section
--? GrainScheduler::block : GrainClock → Int → Result GrainOnsets Fault
--? Grains::scheduled : GrainPool → Int → List GrainEvent → Result GrainBlock Fault
--! GrainClouds::schedule (held : GrainCloudState) (frames : Int) : Result GrainOnsets Fault
--! GrainClouds::rendered (held : GrainCloudState) (clock : GrainClock) (events : List GrainEvent) (frames : Int) : Result GrainCloudBlock Fault

/-- [SYNTH-MODULES-GRAINCLOUDS] A cloud schedules onsets only while its player and its scheduler stand at the same sample. A rendered block
    hands on both clocks or neither: an error publishes no state, and a success keeps the source and the variation seeds. -/
theorem aCloudHasOneClock (held : GrainCloudState) (clock : GrainClock) (events : List GrainEvent) (frames : Int) (onsets : GrainOnsets) (block : GrainCloudBlock) :
    (GrainClouds.schedule held frames = .Success onsets →
      (held.pool.position == held.clock.position) = true ∧ GrainScheduler.block held.clock frames = .Success onsets) ∧
    (GrainClouds.rendered held clock events frames = .Success block →
      ∃ audio, Grains.scheduled held.pool frames events = .Success audio ∧ block.left = audio.left ∧ block.right = audio.right ∧
        block.next = { held with pool := audio.next, clock }) := by
  constructor
  · intro h
    unfold GrainClouds.schedule at h
    cases same : held.pool.position == held.clock.position with
    | false => rw [same] at h; exact Result.noConfusion h
    | true => rw [same] at h; exact ⟨rfl, h⟩
  · intro h
    unfold GrainClouds.rendered at h
    cases done : Grains.scheduled held.pool frames events with
    | Error why => rw [done] at h; exact Result.noConfusion h
    | Success audio => rw [done] at h; cases h; exact ⟨audio, rfl, rfl, rfl, rfl⟩
end

end synth
