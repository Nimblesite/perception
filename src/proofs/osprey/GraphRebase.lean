import Graphs
/- Theorems about src/synth/src/graph_rebase.ospml: editing a playing patch leaves the modules it keeps playing on. -/
open Osprey
namespace synth
variable {K : Type}

--! type GraphState
--? GraphClips::stateful : Node → Bool
--? GraphRebase::fresh (K) : Graph → Node → Result (NodeKernels K) Fault
--! GraphRebase::added (graph : Graph) (kept : List (NodeKernels K)) (banks : List (NodeKernels K)) (n : Node) : Result (List (NodeKernels K)) Fault

private theorem addedAtTheEnd (graph : Graph) (kept banks out : List (NodeKernels K)) (n : Node)
    (h : GraphRebase.added graph kept banks n = .Success out) : ∃ more, out = banks ++ more := by
  unfold GraphRebase.added at h
  cases wanted : (GraphClips.stateful n && Seek.count kept (fun bank => bank.kernelNode == n.identity) == 0) with
  | false => rw [wanted] at h; cases h; exact ⟨[], (append_nil _).symm⟩
  | true =>
    rw [wanted] at h; dsimp only at h
    cases made : (GraphRebase.fresh graph n : Result (NodeKernels K) Fault) with
    | Error why => rw [made] at h; exact Result.noConfusion h
    | Success bank => rw [made] at h; cases h; exact ⟨[bank], rfl⟩

private theorem onlyAdded (graph : Graph) (kept : List (NodeKernels K)) (nodes : List Node) (banks out : List (NodeKernels K))
    (h : Outcomes.folded nodes banks (fun banks n => GraphRebase.added graph kept banks n) = .Success out) : ∃ more, out = banks ++ more := by
  induction nodes generalizing banks with
  | nil => cases h; exact ⟨[], (append_nil _).symm⟩
  | cons n rest again =>
    rw [(foldingStopsAtTheFirstRefusal n rest banks _).2.1] at h
    cases first : GraphRebase.added graph kept banks n with
    | Error why => rw [first] at h; exact Result.noConfusion h
    | Success next =>
      rw [first] at h
      have ⟨one, a⟩ := addedAtTheEnd graph kept banks next n first
      have ⟨more, b⟩ := again next h
      exact ⟨one ++ more, by rw [b, a, append_assoc]⟩

--? Graphs::prepare : Graph → Checked Prepared
--! Renderer::validated (graph : Graph) (failure : Fault) (continue_ : Prepared → Result (GraphState K) Fault) : Result (GraphState K) Fault
--? GraphRebase::surviving (K) : Graph → GraphState K → NodeKernels K → Bool
--! GraphRebase::rebased (graph : Graph) (held : GraphState K) : Result (GraphState K) Fault

/-- [SYNTH-MODULES-GRAPHREBASE] After an edit to a playing patch, the clock, rate and plug-ins are as they were, every surviving module's
    running state comes first, unchanged and in order, and new modules only add to it. A module whose state was kept is never added again. -/
theorem survivorsPlayOn (graph : Graph) (held after : GraphState K) (kept banks : List (NodeKernels K)) (n : Node) :
    (GraphRebase.rebased graph held = .Success after →
      after.graphPosition = held.graphPosition ∧ after.graphRate = held.graphRate ∧ after.graphHosted = held.graphHosted ∧
      ∃ more, after.graphKernels = held.graphKernels.filter (fun bank => GraphRebase.surviving graph held bank) ++ more) ∧
    (Indexable kept → ∀ more, matching (fun bank => bank.kernelNode == n.identity) kept = more + 1 →
      GraphRebase.added graph kept banks n = .Success banks) := by
  refine ⟨fun h => ?_, fun room more h => ?_⟩
  · unfold GraphRebase.rebased Renderer.validated at h
    cases ready : Graphs.prepare graph with
    | Invalid why => rw [ready] at h; exact Result.noConfusion h
    | Valid plan =>
    rw [ready] at h; dsimp only at h
    cases all : Outcomes.folded graph.nodes (filterList held.graphKernels fun bank => GraphRebase.surviving graph held bank)
        (fun banks n => GraphRebase.added graph (filterList held.graphKernels fun bank => GraphRebase.surviving graph held bank) banks n) with
    | Error why => rw [all] at h; exact Result.noConfusion h
    | Success out => rw [all] at h; cases h; exact ⟨rfl, rfl, rfl, onlyAdded graph _ _ _ _ all⟩
  · unfold GraphRebase.added; rw [countIsEveryMatch _ _ room, h]
    have no : ((((more + 1 : Nat) : Int) == 0) : Bool) = false := rfl
    rw [no]; cases GraphClips.stateful n <;> rfl

end synth
