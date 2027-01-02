import Parameters
/- A theorem about src/synth/src/observations.ospml: a subscriber gets what it asked for and no more. -/
open Osprey
namespace synth

--! Observations::selected (observation : Observation) (nodes : List Int) (keys : List String) : Observation

/-- [SYNTH-MODULES-OBSERVATIONS] A selection keeps the revision and frame. Every value and component in it was in the snapshot and was
    asked for, and every one that was asked for is in it. -/
theorem aSelectionIsExactlyWhatWasAsked (now : Observation) (nodes : List Int) (keys : List String) (p : ParameterValue) (c : ComponentState) :
    (Observations.selected now nodes keys).revision = now.revision ∧
    (Observations.selected now nodes keys).samplePosition = now.samplePosition ∧
    (p ∈ (Observations.selected now nodes keys).parameters ↔
      p ∈ now.parameters ∧ (nodes.any fun each => each == p.node) = true ∧ (keys.any fun each => each == p.key) = true) ∧
    (c ∈ (Observations.selected now nodes keys).components ↔ c ∈ now.components ∧ (nodes.any fun each => each == c.node) = true) := by
  refine ⟨rfl, rfl, ?_, kept_iff _ _ _⟩
  exact ⟨fun h => have ⟨there, asked⟩ := (kept_iff _ _ _).1 h; ⟨there, both asked⟩,
    fun ⟨there, node, key⟩ => (kept_iff _ _ _).2 ⟨there, by unfold listContains; rw [node, key]; rfl⟩⟩

end synth
