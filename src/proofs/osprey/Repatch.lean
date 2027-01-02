import Parameters
/- Theorems about src/synth/src/repatch.ospml: what a module keeps when the patch around it changes. -/
open Osprey
namespace synth

--! type KernelState
--! Repatch::compatible (before : Node) (after : Node) : Bool
--! Repatch::retained (previous : Graph) (next : Graph) (identity : Int) : Bool
--! Repatch::migrated (previous : Graph) (next : Graph) (states : List KernelState) (initial : KernelState) : Result KernelState Fault
--! Repatch::parameter (previous : Graph) (next : Graph) (snapshot : Observation) (initial : ParameterValue) : ParameterValue
--! Repatch::values (previous : Graph) (next : Graph) (snapshot : Observation) : Observation

/-- [SYNTH-MODULES-REPATCH] A module survives only when both patches have it with the same processor, inputs and outputs. One that does
    not survive starts from its own fresh state, and one that does gets the state saved under its own identity, or a refusal. -/
theorem onlyASurvivorKeepsItsState (previous next : Graph) (states : List KernelState) (initial held : KernelState) :
    (Repatch.retained previous next initial.identity = true → ∃ before after, Graphs.node previous initial.identity = .Valid before ∧
      Graphs.node next initial.identity = .Valid after ∧ (before.processor == after.processor) = true ∧
      (before.inputs == after.inputs) = true ∧ (before.outputs == after.outputs) = true) ∧
    (Repatch.retained previous next initial.identity = false → Repatch.migrated previous next states initial = .Success initial) ∧
    (Repatch.retained previous next initial.identity = true → Repatch.migrated previous next states initial = .Success held →
      firstMatch (fun s => s.identity == initial.identity) states = some held ∧ (held.identity == initial.identity) = true) := by
  refine ⟨fun h => ?_, fun h => ?_, fun h got => ?_⟩
  · unfold Repatch.retained at h
    cases a : Graphs.node previous initial.identity with
    | Invalid _ => rw [a] at h; exact Bool.noConfusion h
    | Valid before =>
      rw [a] at h; dsimp only at h
      cases b : Graphs.node next initial.identity with
      | Invalid _ => rw [b] at h; exact Bool.noConfusion h
      | Valid after =>
        rw [b] at h
        have ⟨two, outputs⟩ := both (a := _ && _) h
        have ⟨processor, inputs⟩ := both two
        exact ⟨before, after, rfl, rfl, processor, inputs, outputs⟩
  · unfold Repatch.migrated; rw [h]
  · unfold Repatch.migrated at got; rw [h] at got
    unfold Outcomes.itemOr at got; dsimp only at got
    rw [firstKept] at got
    cases found : firstMatch (fun s : KernelState => s.identity == initial.identity) states with
    | none => rw [found] at got; exact Result.noConfusion got
    | some one => rw [found] at got; cases got; exact ⟨rfl, firstFits (fun s : KernelState => s.identity == initial.identity) _ _ found⟩

/-- [SYNTH-MODULES-REPATCH] The new patch's snapshot has exactly the new patch's parameters, in its order, at the old frame and the next
    revision. A value carries over only on a module that survives; every other one is the new patch's own setting. -/
theorem onlySurvivorsKeepTheirValues (previous next : Graph) (now : Observation) (revision index : Nat) (fresh : ParameterValue)
    (is : now.revision = revision) (room : revision + 1 ≤ 9223372036854775807)
    (held : (Parameters.initial next).parameters[index]? = some fresh) :
    (Repatch.values previous next now).revision = ((revision + 1 : Nat) : Int) ∧
    (Repatch.values previous next now).samplePosition = now.samplePosition ∧
    (Repatch.values previous next now).parameters.length = (Parameters.initial next).parameters.length ∧
    (Repatch.retained previous next fresh.node = false → (Repatch.values previous next now).parameters[index]? = some fresh) ∧
    (Repatch.retained previous next fresh.node = true → ∀ old, Seek.first now.parameters (fun p => Parameters.names p fresh.node fresh.key) = .Success old →
      (Repatch.values previous next now).parameters[index]? = some old) ∧
    (∀ why, Seek.first now.parameters (fun p => Parameters.names p fresh.node fresh.key) = .Error why →
      (Repatch.values previous next now).parameters[index]? = some fresh) := by
  have there : (Repatch.values previous next now).parameters[index]? = some (Repatch.parameter previous next now fresh) := by
    show ((Parameters.initial next).parameters.map _)[index]? = _; rw [map_at, held]; rfl
  refine ⟨?_, rfl, map_length _ _, fun h => ?_, fun h old found => ?_, fun why found => ?_⟩
  · show satAdd now.revision 1 = _; rw [is]; exact satAdd_one room
  · rw [there]; unfold Repatch.parameter; rw [h]
  · rw [there]; unfold Repatch.parameter; rw [h, found]
  · rw [there]; unfold Repatch.parameter; rw [found]; cases Repatch.retained previous next fresh.node <;> rfl

end synth
