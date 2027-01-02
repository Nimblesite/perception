import Seek
/- Theorems about Graphs in src/synth/src/graph.ospml: how a patch finds a module and a parameter. -/
open Osprey
namespace synth
variable {α : Type}

--! type Prepared
--! type Checked
--! Graphs::node (graph : Graph) (identity : Int) : Checked Node
--! Graphs::parameterNamed (n : Node) (key : String) : Result Parameter Nothing

theorem firstKept (wanted : α → Bool) (items : List α) :
    listGet (filterList items wanted) 0 = match firstMatch wanted items with | some item => .Success item | none => .Error () := by
  induction items with
  | nil => rfl
  | cons item rest same =>
    unfold filterList List.filter firstMatch
    cases wanted item with
    | true => rfl
    | false => exact same

theorem firstFits (wanted : α → Bool) (items : List α) (item : α) (h : firstMatch wanted items = some item) : wanted item = true := by
  induction items with
  | nil => exact Option.noConfusion h
  | cons head rest same =>
    unfold firstMatch at h
    cases fits : wanted head with
    | true => rw [fits] at h; cases h; exact fits
    | false => rw [fits] at h; exact same h

/-- [SYNTH-MODULES-GRAPHS] Looking up a module answers the first one with that identity, and a parameter the first with that key; a
    lookup never answers another one, and refuses only when there is none. -/
theorem lookupsAnswerWhatWasAsked (graph : Graph) (identity : Int) (n : Node) (key : String) :
    Graphs.node graph identity = (match firstMatch (fun each => each.identity == identity) graph.nodes with
      | some found => .Valid found | none => .Invalid .MissingNode) ∧
    (Graphs.node graph identity = .Valid n → (n.identity == identity) = true) ∧
    Graphs.parameterNamed n key = (match firstMatch (fun each => each.key == key) n.parameters with
      | some found => .Success found | none => .Error ()) := by
  have found : Graphs.node graph identity = (match firstMatch (fun each => each.identity == identity) graph.nodes with
      | some found => .Valid found | none => .Invalid .MissingNode) := by
    unfold Graphs.node; rw [firstKept]
    cases firstMatch (fun each : Node => each.identity == identity) graph.nodes <;> rfl
  have named : Graphs.parameterNamed n key = (match firstMatch (fun each => each.key == key) n.parameters with
      | some found => .Success found | none => .Error ()) := by
    unfold Graphs.parameterNamed; rw [firstKept]
    cases firstMatch (fun each : Parameter => each.key == key) n.parameters <;> rfl
  refine ⟨found, fun h => ?_, named⟩
  rw [found] at h
  cases first : firstMatch (fun each : Node => each.identity == identity) graph.nodes with
  | none => rw [first] at h; exact Checked.noConfusion h
  | some one => rw [first] at h; cases h; exact firstFits (fun each : Node => each.identity == identity) _ n first

end synth
