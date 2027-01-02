import RenderInputs
import Repatch
/- Theorems about src/synth/src/physical_kernels.ospml: every control of a string, a struck body and an exciter lands where its name says. -/
open Osprey
namespace synth
variable {α : Type}

--! type WaveguideConfig
--! type ModalConfig
--! type ExciterConfig
--! PhysicalKernels::settings (snapshot : Observation) (identity : Int) (keys : List String) (next : List Flt → Result α Fault) : Result α Fault
--! PhysicalKernels::missingParam : Result α Fault
--! PhysicalKernels::body (selector : Flt) : Result ModeSet Fault
--! PhysicalKernels::bodied (selector : Flt) (count : Flt) (shape : ModeSet → Int → α) : Result α Fault
--! PhysicalKernels::configureModal (rate : Flt) (snapshot : Observation) (identity : Int) : Result ModalConfig Fault

private theorem kept {snapshot : Observation} {identity : Int} {keys : List String} {next : List Flt → Result α Fault} {out : α}
    (h : PhysicalKernels.settings snapshot identity keys next = .Success out) :
    ∃ values, keys.map (RenderInputs.parameter snapshot identity) = values.map .Success ∧ next values = .Success out := by
  unfold PhysicalKernels.settings at h
  cases all : Outcomes.every keys (fun key => RenderInputs.parameter snapshot identity key) with
  | Error _ => rw [all] at h; exact Result.noConfusion h
  | Success values => rw [all] at h; exact ⟨values, everyKeepsEachAnswer _ _ _ all, h⟩

/-- [SYNTH-MODULES-PHYSICALKERNELS] A struck body is prepared only from its six settings, each used for what its name says. The body control is
    0 for a string, 1 for a bar, 2 for a membrane and 3 for a bell, and it and the number of modes are taken only when they are whole. -/
theorem aBodyIsReadByName (rate : Flt) (snapshot : Observation) (identity : Int) (c : ModalConfig)
    (h : PhysicalKernels.configureModal rate snapshot identity = .Success c) :
    let read := RenderInputs.parameter snapshot identity
    c.sampleRate = rate ∧ read "frequency" = .Success c.frequency ∧ read "decay" = .Success c.decay ∧ read "brightness" = .Success c.brightness ∧
    read "strike" = .Success c.strike ∧
    (∃ count, read "modes" = .Success count ∧ floatToInt count = .Success c.count ∧ (toFloat c.count == count) = true) ∧
    (∃ selector, ∃ number : Nat, read "body" = .Success selector ∧ floatToInt selector = .Success (number : Int) ∧ (toFloat number == selector) = true ∧
      (number = 0 ∧ c.modes = .HarmonicModes ∨ number = 1 ∧ c.modes = .BarModes ∨ number = 2 ∧ c.modes = .MembraneModes ∨ number = 3 ∧ c.modes = .BellModes)) := by
  have ⟨_, keyed, h⟩ := kept h
  have ⟨selector, _, is, ha, later⟩ := firstAnswer keyed; clear keyed; subst is
  have ⟨count, _, is, hb, keyed⟩ := firstAnswer later; clear later; subst is
  have ⟨_, _, is, hd, later⟩ := firstAnswer keyed; clear keyed; subst is
  have ⟨_, _, is, he, keyed⟩ := firstAnswer later; clear later; subst is
  have ⟨_, _, is, hf, later⟩ := firstAnswer keyed; clear keyed; subst is
  have ⟨_, _, is, hg, keyed⟩ := firstAnswer later; clear later; subst is
  have none_ := noMoreAnswers keyed; subst none_
  dsimp only at h; unfold PhysicalKernels.bodied at h
  cases picked : PhysicalKernels.body selector with
  | Error _ => rw [picked] at h; exact Result.noConfusion h
  | Success modes =>
    rw [picked] at h; unfold Outcomes.carried Outcomes.mapped at h; dsimp only at h
    cases counted : Outcomes.integer count "Mode count must be a whole number." with
    | Error _ => rw [counted] at h; exact Result.noConfusion h
    | Success whole =>
      rw [counted] at h; cases h
      have ⟨number, isWhole, same, there⟩ := (aSelectorPicksItsOption _ _ _ modes (.MissingResource "") 0).1.1 picked
      refine ⟨rfl, hd, he, hf, hg, ⟨count, hb, (aSelectorPicksItsOption count ([] : List Nothing) _ () (.MissingResource "") whole).2.1.1 counted⟩,
        ⟨selector, number, ha, isWhole, same, ?_⟩⟩
      match number, there with
      | 0, there => cases there; exact .inl ⟨rfl, rfl⟩
      | 1, there => cases there; exact .inr (.inl ⟨rfl, rfl⟩)
      | 2, there => cases there; exact .inr (.inr (.inl ⟨rfl, rfl⟩))
      | 3, there => cases there; exact .inr (.inr (.inr ⟨rfl, rfl⟩))
      | _ + 4, there => exact Option.noConfusion there

/-- [SYNTH-MODULES-PHYSICALKERNELS] Any other body number is refused with the sentence that lists the four. -/
theorem anotherBodyIsRefused (selector : Flt) (why : Fault) (h : PhysicalKernels.body selector = .Error why) :
    why = .InvalidConfiguration "Body must be 0 string, 1 bar, 2 membrane or 3 bell." :=
  (aSelectorPicksItsOption _ _ _ .HarmonicModes why 0).2.2 h

--? Waveguides::configure : WaveguideConfig → Result WaveguideConfig Fault
--! PhysicalKernels::configureGuide (rate : Flt) (snapshot : Observation) (identity : Int) (capacity : Int) : Result WaveguideConfig Fault

/-- [SYNTH-MODULES-PHYSICALKERNELS] A string is prepared only from its five settings, each used for what its name says. -/
theorem aStringIsReadByName (rate : Flt) (snapshot : Observation) (identity capacity : Int) (c : WaveguideConfig)
    (h : PhysicalKernels.configureGuide rate snapshot identity capacity = .Success c) :
    let read := RenderInputs.parameter snapshot identity
    ∃ frequency decay brightness dispersion pickup, read "frequency" = .Success frequency ∧ read "decay" = .Success decay ∧
      read "brightness" = .Success brightness ∧ read "dispersion" = .Success dispersion ∧ read "pickup" = .Success pickup ∧
      Waveguides.configure ⟨rate, frequency, decay, brightness, dispersion, pickup, capacity⟩ = .Success c := by
  have ⟨_, keyed, h⟩ := kept h
  have ⟨a, _, is, ha, later⟩ := firstAnswer keyed; clear keyed; subst is
  have ⟨b, _, is, hb, keyed⟩ := firstAnswer later; clear later; subst is
  have ⟨d, _, is, hd, later⟩ := firstAnswer keyed; clear keyed; subst is
  have ⟨e, _, is, he, keyed⟩ := firstAnswer later; clear later; subst is
  have ⟨f, _, is, hf, later⟩ := firstAnswer keyed; clear keyed; subst is
  have none_ := noMoreAnswers later; subst none_
  exact ⟨a, b, d, e, f, ha, hb, hd, he, hf, h⟩

end synth
