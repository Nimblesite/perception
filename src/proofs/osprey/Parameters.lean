import Graphs
/- Theorems about src/synth/src/parameters.ospml: an edit is refused, or changes the one value it names. -/
open Osprey
namespace synth

--! type Observation
--! type ParameterChange
--! Parameters::values (n : Node) : List ParameterValue
--! Parameters::initial (graph : Graph) : Observation
--! Parameters::descriptor (graph : Graph) (edit : ParameterChange) : Checked Parameter
--! Parameters::validValue (p : Parameter) (value : Flt) : Bool
--! Parameters::names (p : ParameterValue) (node : Int) (key : String) : Bool
--! Parameters::valueIn (snapshot : Observation) (identity : Int) (key : String) (detail : String) : Result Flt Fault
--! Parameters::replaced (edit : ParameterChange) (p : ParameterValue) : ParameterValue
--! Parameters::applied (snapshot : Observation) (edit : ParameterChange) : Observation
--! Parameters::change (graph : Graph) (snapshot : Observation) (edit : ParameterChange) : Checked Observation
--! Parameters::apply (graph : Graph) (snapshot : Observation) (edit : ParameterChange) : Checked Observation

/-- [SYNTH-MODULES-PARAMETERS] An edit goes through only when it was made for this very revision and frame, the patch has that
    parameter once, and the value is within its range, both ends included. Then the answer is the edited snapshot. -/
theorem onlyACurrentEditInRangePasses (graph : Graph) (now after : Observation) (edit : ParameterChange)
    (h : Parameters.apply graph now edit = .Valid after) :
    (now.revision != edit.revision) = false ∧ (now.revision == 9223372036854775807) = false ∧
    (edit.samplePosition != now.samplePosition) = false ∧ Compared.less edit.samplePosition 0 = false ∧
    (Seek.count now.parameters (fun p => p.node == edit.node && p.key == edit.key) == 1) = true ∧
    (∃ p, Parameters.descriptor graph edit = .Valid p ∧ Compared.atMost p.minimum edit.value = true ∧ Compared.atMost edit.value p.maximum = true) ∧
    after = Parameters.applied now edit := by
  unfold Parameters.apply at h
  cases a : (now.revision != edit.revision || now.revision == 9223372036854775807) with
  | true => rw [a] at h; exact Checked.noConfusion h
  | false =>
    rw [a] at h; dsimp only at h
    cases b : (edit.samplePosition != now.samplePosition || Compared.less edit.samplePosition 0) with
    | true => rw [b] at h; exact Checked.noConfusion h
    | false =>
      rw [b] at h; dsimp only at h
      unfold Parameters.change at h
      cases c : Parameters.descriptor graph edit with
      | Invalid why => rw [c] at h; exact Checked.noConfusion h
      | Valid p =>
        rw [c] at h; dsimp only at h
        cases d : Parameters.validValue p edit.value with
        | false => rw [d] at h; exact Checked.noConfusion h
        | true =>
          rw [d] at h; dsimp only at h
          cases e : (Seek.count now.parameters (fun v => Parameters.names v edit.node edit.key) == 1) with
          | false => rw [e] at h; exact Checked.noConfusion h
          | true =>
            rw [e] at h
            exact ⟨(neither a).1, (neither a).2, (neither b).1, (neither b).2, e, ⟨p, rfl, (both d).1, (both d).2⟩, (Checked.Valid.inj h).symm⟩

/-- [SYNTH-MODULES-PARAMETERS] An applied edit moves the revision on by one, gives the value to the parameter it names, and leaves every
    other value, the order, the keys, the frame and the components as they were. -/
theorem anEditChangesOneValue (now : Observation) (edit : ParameterChange) (index revision : Nat) (p : ParameterValue)
    (is : now.revision = revision) (room : revision + 1 ≤ 9223372036854775807) (held : now.parameters[index]? = some p) :
    (Parameters.applied now edit).revision = ((revision + 1 : Nat) : Int) ∧
    (Parameters.applied now edit).samplePosition = now.samplePosition ∧
    (Parameters.applied now edit).components = now.components ∧
    (Parameters.applied now edit).parameters.map (fun v => (v.node, v.key)) = now.parameters.map (fun v => (v.node, v.key)) ∧
    ((p.node == edit.node && p.key == edit.key) = true → (Parameters.applied now edit).parameters[index]? = some { p with value := edit.value }) ∧
    ((p.node == edit.node && p.key == edit.key) = false → (Parameters.applied now edit).parameters[index]? = some p) := by
  have there : (Parameters.applied now edit).parameters[index]? = some (Parameters.replaced edit p) := by
    show (now.parameters.map _)[index]? = _; rw [map_at, held]; rfl
  refine ⟨?_, rfl, rfl, ?_, fun yes => ?_, fun no => ?_⟩
  · show satAdd now.revision 1 = _; rw [is]; exact satAdd_one room
  · show (now.parameters.map _).map _ = _
    rw [map_map]; refine map_same _ fun v => ?_
    unfold Parameters.replaced; cases Parameters.names v edit.node edit.key <;> rfl
  · rw [there]; unfold Parameters.replaced Parameters.names; rw [yes]
  · rw [there]; unfold Parameters.replaced Parameters.names; rw [no]

private theorem gathered (nodes : List Node) (before : List ParameterValue) :
    nodes.foldl (fun all n => listConcat all (Parameters.values n)) before = before ++ (nodes.map Parameters.values).flatten := by
  induction nodes generalizing before with
  | nil => exact (append_nil _).symm
  | cons n rest same => show rest.foldl _ (before ++ Parameters.values n) = _; rw [same, append_assoc]; rfl

/-- [SYNTH-MODULES-PARAMETERS] A new patch's snapshot is at revision 0 and frame 0, with the value of every module's every parameter at
    its initial setting, in the patch's order. -/
theorem aNewPatchStartsAtItsSettings (graph : Graph) :
    Parameters.initial graph = ⟨0, 0, (graph.nodes.map fun n => n.parameters.map fun p => ⟨n.identity, p.key, p.initial⟩).flatten, []⟩ := by
  show Observation.mk 0 0 (graph.nodes.foldl _ []) [] = _
  rw [gathered]; rfl

end synth
