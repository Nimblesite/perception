import RenderInputs
/- Theorems about src/synth/src/operator_kernels.ospml: every control of a phase operator lands where its name says. -/
open Osprey
namespace synth

--! type OperatorControls
--! type OperatorConfig
--! OperatorKernels::pulse (index : Flt) (ratio : Flt) (offset : Flt) : PulseControls
--! OperatorKernels::shape (selector : Flt) (breakpoint : Flt) (first : PulseControls) (second : PulseControls) : Result PhaseShape Fault
--! OperatorKernels::settings (snapshot : Observation) (identity : Int) : Result OperatorControls Fault

/-- [SYNTH-MODULES-OPERATORKERNELS] An operator is prepared only when the snapshot has all fourteen settings, and each one is used for what its
    name says: none is swapped, left out or made up. -/
theorem everyControlIsReadByName (snapshot : Observation) (identity : Int) (c : OperatorControls)
    (h : OperatorKernels.settings snapshot identity = .Success c) :
    let read := RenderInputs.parameter snapshot identity
    read "frequency" = .Success c.frequency ∧ read "shape" = .Success c.selector ∧ read "breakpoint" = .Success c.breakpoint ∧
    read "index" = .Success c.first.index ∧ read "ratio" = .Success c.first.ratio ∧ read "offset" = .Success c.first.offset ∧
    read "index2" = .Success c.second.index ∧ read "ratio2" = .Success c.second.ratio ∧ read "offset2" = .Success c.second.offset ∧
    read "depth" = .Success c.depth ∧ read "spread" = .Success c.spread ∧ read "feedback" = .Success c.feedback ∧
    read "amplitude" = .Success c.amplitude ∧ read "oversample" = .Success c.oversample := by
  unfold OperatorKernels.settings at h
  cases all : RenderInputs.settings snapshot identity ["frequency", "shape", "breakpoint", "index", "ratio", "offset", "index2", "ratio2", "offset2", "depth", "spread", "feedback", "amplitude", "oversample"] with
  | Error _ => rw [all] at h; exact Result.noConfusion h
  | Success values =>
    rw [all] at h
    have keyed := everyKeepsEachAnswer _ _ _ all
    have ⟨a, _, is, ha, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨b, _, is, hb, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨d, _, is, hd, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨e, _, is, he, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨f, _, is, hf, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨g, _, is, hg, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨i, _, is, hi, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨j, _, is, hj, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨k, _, is, hk, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨l, _, is, hl, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨m, _, is, hm, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨n, _, is, hn, keyed⟩ := firstAnswer later; clear later; subst is
    have ⟨o, _, is, ho, later⟩ := firstAnswer keyed; clear keyed; subst is
    have ⟨p, _, is, hp, keyed⟩ := firstAnswer later; clear later; subst is
    have none_ := noMoreAnswers keyed; subst none_
    cases h
    exact ⟨ha, hb, hd, he, hf, hg, hi, hj, hk, hl, hm, hn, ho, hp⟩

/-- [SYNTH-MODULES-OPERATORKERNELS] Any other shape number is refused with the sentence that lists the four. -/
theorem anotherShapeIsRefused (selector breakpoint : Flt) (first second : PulseControls) (why : Fault)
    (h : OperatorKernels.shape selector breakpoint first second = .Error why) :
    why = .InvalidConfiguration "Shape must be 0 plain, 1 PD, 2 windowed PM or 3 WPPM." :=
  (aSelectorPicksItsOption _ _ _ .PlainPhase why 0).2.2 h

--? PhaseOperators::configure : OperatorConfig → Result OperatorConfig Fault
--! OperatorKernels::configured (rate : Flt) (c : OperatorControls) : Result OperatorConfig Fault

/-- [SYNTH-MODULES-OPERATORKERNELS] The shape control is 0 for a plain operator, 1 for phase distortion, 2 for a window and 3 for two pulses, and nothing else
    is taken. The operator is set up with that shape and every other control as it was read. -/
theorem theShapeControlPicksTheShape (rate : Flt) (c : OperatorControls) (config : OperatorConfig)
    (h : OperatorKernels.configured rate c = .Success config) :
    ∃ (number : Nat) (shape : PhaseShape), floatToInt c.selector = .Success (number : Int) ∧ (toFloat number == c.selector) = true ∧
      (number = 0 ∧ shape = .PlainPhase ∨ number = 1 ∧ shape = .DistortedPhase c.breakpoint ∨
        number = 2 ∧ shape = .WindowedPhase c.first.index c.first.ratio ∨ number = 3 ∧ shape = .WavePulsePhase c.breakpoint c.first c.second) ∧
      PhaseOperators.configure ⟨rate, c.frequency, shape, c.depth, c.spread, c.feedback, c.amplitude⟩ = .Success config := by
  unfold OperatorKernels.configured at h
  cases picked : OperatorKernels.shape c.selector c.breakpoint c.first c.second with
  | Error _ => rw [picked] at h; exact Result.noConfusion h
  | Success shape =>
    rw [picked] at h
    have ⟨number, whole, same, there⟩ := (aSelectorPicksItsOption _ _ _ shape (.MissingResource "") 0).1.1 picked
    refine ⟨number, shape, whole, same, ?_, h⟩
    match number, there with
    | 0, there => cases there; exact .inl ⟨rfl, rfl⟩
    | 1, there => cases there; exact .inr (.inl ⟨rfl, rfl⟩)
    | 2, there => cases there; exact .inr (.inr (.inl ⟨rfl, rfl⟩))
    | 3, there => cases there; exact .inr (.inr (.inr ⟨rfl, rfl⟩))
    | _ + 4, there => exact Option.noConfusion there

end synth
