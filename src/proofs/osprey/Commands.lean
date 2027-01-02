import Parameters
/- A theorem about src/synth/src/commands.ospml: a command settles once. -/
open Osprey
namespace synth

--! type CommandReceipt
--! Commands::pending (snapshot : Observation) (edit : ParameterChange) : CommandReceipt
--! Commands::resolve (graph : Graph) (receipt : CommandReceipt) : CommandReceipt

/-- [SYNTH-MODULES-COMMANDS] A pending command settles as applied, with the edited snapshot and its revision, or as rejected, with
    the snapshot it had. Either way it is settled: resolving it again changes nothing. -/
theorem aCommandSettlesOnce (graph : Graph) (now : Observation) (edit : ParameterChange) :
    (∀ after, Parameters.apply graph now edit = .Valid after →
      Commands.resolve graph (Commands.pending now edit) = ⟨.Applied after.revision, after⟩) ∧
    (∀ why, Parameters.apply graph now edit = .Invalid why →
      Commands.resolve graph (Commands.pending now edit) = ⟨.Rejected why, now⟩) ∧
    Commands.resolve graph (Commands.resolve graph (Commands.pending now edit)) = Commands.resolve graph (Commands.pending now edit) := by
  have done : ∀ answer, Parameters.apply graph now edit = answer → Commands.resolve graph (Commands.pending now edit) =
      match answer with | .Valid after => ⟨.Applied after.revision, after⟩ | .Invalid why => ⟨.Rejected why, now⟩ := by
    intro answer said; unfold Commands.pending Commands.resolve; dsimp only; rw [said]
  refine ⟨fun after h => done _ h, fun why h => done _ h, ?_⟩
  rw [done _ rfl]; cases Parameters.apply graph now edit <;> rfl

end synth
