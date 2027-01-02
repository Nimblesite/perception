import Graphs
/- Theorems about src/synth/src/descriptors.ospml: which control input moves a setting, and on which scale a control reads it. -/
open Osprey
namespace synth

--! type ParameterScale
--! type ModulationRule
section Scales
--? FitMath::logarithmic : Flt → Flt → Flt → Flt
--? FitMath::logarithmicControl : Flt → Flt → Flt → Flt
--! Descriptors::scale (p : Parameter) : ParameterScale
--? FitMath::macroValue : Flt → Flt → Flt → Flt → Flt
--? FitMath::normalised : Flt → Flt → Flt → Flt
--! Descriptors::fromControl (p : Parameter) (control : Flt) : Flt
--! Descriptors::toControl (p : Parameter) (value : Flt) : Flt

/-- [SYNTH-MODULES-DESCRIPTORS] A setting in hertz or seconds that starts above 0 is read on a logarithmic scale, and every other one on
    a linear scale. A control is read with the same scale it is shown with, over the setting's own range. -/
theorem bothWaysUseOneScale (p : Parameter) (x : Flt) :
    (((p.unit == .Hertz) = true ∨ (p.unit == .Seconds) = true) ∧ Compared.less (Flt.lit 0 0) p.minimum = true →
      Descriptors.fromControl p x = FitMath.logarithmic x p.minimum p.maximum ∧ Descriptors.toControl p x = FitMath.logarithmicControl x p.minimum p.maximum) ∧
    ((p.unit == .Hertz) = false ∧ (p.unit == .Seconds) = false ∨ Compared.less (Flt.lit 0 0) p.minimum = false →
      Descriptors.fromControl p x = FitMath.macroValue x p.minimum p.maximum (Flt.lit 1 0) ∧ Descriptors.toControl p x = FitMath.normalised x p.minimum p.maximum) := by
  unfold Descriptors.fromControl Descriptors.toControl Descriptors.scale
  refine ⟨fun ⟨unit, above⟩ => ?_, fun h => ?_⟩
  · rw [above]
    cases unit with
    | inl h => rw [h]; exact ⟨rfl, rfl⟩
    | inr h => rw [h]; cases (p.unit == .Hertz) <;> exact ⟨rfl, rfl⟩
  · cases h with
    | inl h => rw [h.1, h.2]; exact ⟨rfl, rfl⟩
    | inr h => rw [h]; cases (p.unit == .Hertz) <;> cases (p.unit == .Seconds) <;> exact ⟨rfl, rfl⟩

end Scales

--! Descriptors::inletIndex (ports : List Port) (name : String) (index : Int) : Result Int Fault within ports.length + 1
--! Descriptors::ruled (n : Node) (name : String) (rule : Int → ModulationRule) : ModulationRule
--! Descriptors::multiplying (n : Node) (key : String) (want : String) (name : String) : ModulationRule
--! Descriptors::modulation (n : Node) (key : String) : ModulationRule

/-- The port at this index is there, and is a control input of this name. -/
def ControlInlet (ports : List Port) (name : String) (index : Int) : Prop :=
  ∃ at_ port, index = ((at_ : Nat) : Int) ∧ ports[at_]? = some port ∧ (port.rate == .Control) = true ∧ (port.name == name) = true

private theorem found (ports : List Port) (name : String) (start : Nat) (index : Int) (steps : Nat) (enough : ports.length < steps)
    (room : start + ports.length ≤ 9223372036854775807) (h : Descriptors.inletIndexLoop steps ports name start = .Success index) :
    ∃ at_ port, index = ((start + at_ : Nat) : Int) ∧ ports[at_]? = some port ∧ (port.rate == .Control) = true ∧ (port.name == name) = true := by
  induction ports generalizing start steps with
  | nil => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ _ => exact Result.noConfusion h
  | cons port rest same => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      unfold Descriptors.inletIndexLoop at h; dsimp only at h
      cases fits : (port.rate == .Control && port.name == name) with
      | true => rw [fits] at h; cases h; exact ⟨0, port, rfl, rfl, both fits⟩
      | false =>
        have next : start + 1 + rest.length ≤ 9223372036854775807 := by rw [Nat.add_assoc, Nat.add_comm 1]; exact room
        rw [fits, satAdd_one (Nat.le_trans (Nat.le_add_right _ _) next)] at h
        have ⟨at_, held, is, there, good⟩ := same (start + 1) steps (Nat.lt_of_succ_lt_succ enough) next h
        exact ⟨at_ + 1, held, by rw [is, Nat.add_assoc, Nat.add_comm 1], there, good⟩

/-- [SYNTH-MODULES-DESCRIPTORS] A cable can only move a setting through a control input the module really has: whichever rule a setting
    gets, its input is there and carries control, and a rule asked for by name gets the input of that name. -/
theorem everyRuleHasAControlInput (n : Node) (key name : String) (index : Int) (octaves : Flt) (room : Indexable n.inputs) :
    (Descriptors.ruled n name .Replacing = .Replacing index → ControlInlet n.inputs name index) ∧
    (Descriptors.modulation n key = .Replacing index ∨ Descriptors.modulation n key = .Multiplying index ∨
      Descriptors.modulation n key = .Exponential index octaves → ∃ name, ControlInlet n.inputs name index) := by
  let Sound (rule : ModulationRule) : Prop := ∀ i, rule = .Replacing i ∨ rule = .Multiplying i ∨ rule = .Exponential i octaves → ∃ name, ControlInlet n.inputs name i
  have none_ : Sound .Unmodulated := fun _ h => by cases h with | inl h => exact ModulationRule.noConfusion h | inr h => cases h with | inl h => exact ModulationRule.noConfusion h | inr h => exact ModulationRule.noConfusion h
  have inlet : ∀ name i, Descriptors.inletIndex n.inputs name 0 = .Success i → ControlInlet n.inputs name i := by
    intro name i h
    have ⟨at_, port, is, rest⟩ := found n.inputs name 0 i _ (Nat.lt_succ_self _) (by rw [Nat.zero_add]; exact room) h
    exact ⟨at_, port, by rw [is, Nat.zero_add], rest⟩
  have ruled : ∀ name rule, (∀ i, Descriptors.inletIndex n.inputs name 0 = .Success i → Sound (rule i)) → Sound (Descriptors.ruled n name rule) := by
    intro name rule each
    unfold Descriptors.ruled
    cases said : Descriptors.inletIndex n.inputs name 0 with
    | Error _ => exact none_
    | Success i => exact each i said
  have replacing : ∀ name, Sound (Descriptors.ruled n name fun i => .Replacing i) := fun name => ruled name _ fun i h j same => by
    cases same with
    | inl same => cases same; exact ⟨name, inlet name i h⟩
    | inr same => cases same with | inl same => exact ModulationRule.noConfusion same | inr same => exact ModulationRule.noConfusion same
  have multiplied : ∀ name, Sound (Descriptors.ruled n name fun i => .Multiplying i) := fun name => ruled name _ fun i h j same => by
    cases same with
    | inl same => exact ModulationRule.noConfusion same
    | inr same => cases same with | inl same => cases same; exact ⟨name, inlet name i h⟩ | inr same => exact ModulationRule.noConfusion same
  have exponential : ∀ name by_, Sound (Descriptors.ruled n name fun i => .Exponential i by_) := fun name by_ => ruled name _ fun i h j same => by
    cases same with
    | inl same => exact ModulationRule.noConfusion same
    | inr same => cases same with | inl same => exact ModulationRule.noConfusion same | inr same => cases same; exact ⟨name, inlet name i h⟩
  have multiplying : ∀ want name, Sound (Descriptors.multiplying n key want name) := by
    intro want name; unfold Descriptors.multiplying
    cases key == want with | true => exact multiplied name | false => exact none_
  refine ⟨fun h => ?_, fun h => ?_⟩
  · unfold Descriptors.ruled at h
    cases said : Descriptors.inletIndex n.inputs name 0 with
    | Error _ => rw [said] at h; exact ModulationRule.noConfusion h
    | Success i => rw [said] at h; cases h; exact inlet name _ said
  · refine (show Sound (Descriptors.modulation n key) from ?_) index h
    unfold Descriptors.modulation
    split
    · cases key == "position" with
      | true => exact replacing _
      | false => cases key == "amplitude" with
        | true => exact multiplied _
        | false => cases key == "frequency" with | true => exact exponential _ _ | false => exact none_
    · exact multiplying _ _
    · exact multiplying _ _
    · exact multiplying _ _
    · exact replacing _
    · exact none_

/-- [SYNTH-MODULES-DESCRIPTORS] How each setting is moved. A wavetable's position is replaced, its loudness multiplied, and its pitch moved by
    two octaves each way; both filters' cutoff and a gain's level are multiplied; a hosted plugin's setting is replaced through the input of its own name. -/
theorem everySettingMovesInItsOwnWay (n : Node) (key : String) :
    (∀ table, n.processor = .TableOscillator table →
      ((key == "position") = true → Descriptors.modulation n key = Descriptors.ruled n "position" .Replacing) ∧
      ((key == "position") = false → (key == "amplitude") = true → Descriptors.modulation n key = Descriptors.ruled n "amplitude" .Multiplying) ∧
      ((key == "position") = false → (key == "amplitude") = false → (key == "frequency") = true →
        Descriptors.modulation n key = Descriptors.ruled n "pitch" (.Exponential · (Flt.lit 2 0)))) ∧
    (n.processor = .Filter ∨ n.processor = .HighPassFilter → (key == "cutoff") = true →
      Descriptors.modulation n key = Descriptors.ruled n "cutoff" .Multiplying) ∧
    (n.processor = .ModulatedGain → (key == "gain") = true → Descriptors.modulation n key = Descriptors.ruled n "control" .Multiplying) ∧
    (∀ path state, n.processor = .External path state → Descriptors.modulation n key = Descriptors.ruled n key .Replacing) := by
  unfold Descriptors.modulation Descriptors.multiplying
  refine ⟨fun _ is => ⟨fun a => ?_, fun a b => ?_, fun a b c => ?_⟩, fun is a => ?_, fun is a => ?_, fun _ _ is => ?_⟩
  · rw [is, a]
  · rw [is, a, b]
  · rw [is, a, b, c]
  · cases is with | inl is => rw [is, a] | inr is => rw [is, a]
  · rw [is, a]
  · rw [is]

end synth
