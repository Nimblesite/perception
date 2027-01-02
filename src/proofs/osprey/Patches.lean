import Parameters
/- A theorem about src/synth/src/patches.ospml: presets move only the settings they name. -/
open Osprey
namespace synth

--! Patches::valued (p : Parameter) (pair : ParameterValue) : Parameter
--! Patches::set (n : Node) (values : List ParameterValue) : Node
--! Patches::adjusted (n : Node) (values : List ParameterValue) : Node

private theorem onlyTheSetting (values : List ParameterValue) (p : Parameter) :
    ∃ initial, values.foldl (fun current pair => Patches.valued current pair) p = { p with initial } ∧
      ((∀ pair ∈ values, (p.key == pair.key) = false) → initial = p.initial) := by
  induction values generalizing p with
  | nil => exact ⟨p.initial, rfl, fun _ => rfl⟩
  | cons pair rest same =>
    show ∃ initial, rest.foldl _ (Patches.valued p pair) = _ ∧ _
    unfold Patches.valued
    cases named : p.key == pair.key with
    | true =>
      have ⟨initial, is, _⟩ := same { p with initial := pair.value }
      exact ⟨initial, is, fun other => Bool.noConfusion (named.symm.trans (other pair (.head _)))⟩
    | false =>
      have ⟨initial, is, kept⟩ := same p
      exact ⟨initial, is, fun other => kept fun each there => other each (.tail _ there)⟩

/-- [SYNTH-MODULES-PATCHES] A preset leaves the module, its sound processor and its ports alone. Each setting keeps its name, unit and range; one the
    preset does not name keeps its value, and one it names takes the last value given for it. -/
theorem presetsMoveOnlyWhatTheyName (n : Node) (values : List ParameterValue) (last : ParameterValue) (index : Nat) (p : Parameter)
    (held : n.parameters[index]? = some p) :
    { Patches.adjusted n values with parameters := n.parameters } = n ∧
    (∃ initial, (Patches.adjusted n values).parameters[index]? = some { p with initial }) ∧
    ((∀ pair ∈ values, (p.key == pair.key) = false) → (Patches.adjusted n values).parameters[index]? = some p) ∧
    ((p.key == last.key) = true → (Patches.adjusted n (values ++ [last])).parameters[index]? = some { p with initial := last.value }) := by
  have there : ∀ values, (Patches.adjusted n values).parameters[index]? = some (values.foldl (fun current pair => Patches.valued current pair) p) := by
    intro values; show (n.parameters.map _)[index]? = _; rw [map_at, held]; rfl
  have ⟨initial, is, kept⟩ := onlyTheSetting values p
  refine ⟨rfl, ⟨initial, by rw [there, is]⟩, fun other => by rw [there, is, kept other], fun named => ?_⟩
  have split : ∀ (values : List ParameterValue) p, (values ++ [last]).foldl (fun current pair => Patches.valued current pair) p =
      Patches.valued (values.foldl (fun current pair => Patches.valued current pair) p) last := by
    intro values; induction values with
    | nil => intro _; rfl
    | cons _ _ same => intro p; exact same _
  rw [there, split, is]; unfold Patches.valued; dsimp only; rw [named]

end synth
