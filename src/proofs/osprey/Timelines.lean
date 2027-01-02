import Repatch
/- A theorem about Timelines in src/synth/src/renderer.ospml: what a listener has after many blocks. -/
open Osprey
namespace synth
variable {α : Type}

--! type Timeline
--! Outcomes::indexOutOfBounds : Fault
--! Timelines::extended (held : Timeline (List α)) (next : Timeline (List (List α))) : Result (Timeline (List α)) Fault

/-- The audio state after the last block, and every block's first lane. -/
def heard (audio : Rendered) (before : List α) : List (Rendered × List α × List (List α)) → Timeline (List α)
  | [] => ⟨audio, before⟩
  | (next, lane, _) :: rest => heard next (before ++ lane) rest
def asBlock (block : Rendered × List α × List (List α)) : Timeline (List (List α)) := ⟨block.1, block.2.1 :: block.2.2⟩

private theorem refusedStays (blocks : List (Timeline (List (List α)))) (why : Fault) :
    foldList blocks (.Error why : Result (Timeline (List α)) Fault) (fun sofar block => Outcomes.carried sofar fun held => Timelines.extended held block) = .Error why := by
  induction blocks with
  | nil => rfl
  | cons _ _ same => exact same

/-- [SYNTH-MODULES-TIMELINES] Block after block, a timeline holds the first lane of each, in order and with nothing lost between them, and
    the last block's audio state. One block without a lane refuses them all instead of passing as silence, wherever it comes. -/
theorem blocksFollowOneAnother (held : Timeline (List α)) (blocks : List (Rendered × List α × List (List α))) (audio : Rendered)
    (after : List (Timeline (List (List α)))) :
    Outcomes.folded (blocks.map asBlock) held Timelines.extended = .Success (heard held.audio held.observation blocks) ∧
    (heard held.audio held.observation blocks).observation = held.observation ++ (blocks.map fun block => block.2.1).flatten ∧
    Outcomes.folded (blocks.map asBlock ++ ⟨audio, []⟩ :: after) held Timelines.extended = .Error Outcomes.indexOutOfBounds := by
  induction blocks generalizing held with
  | nil => exact ⟨rfl, (append_nil _).symm, refusedStays after _⟩
  | cons block rest same =>
    have ⟨all, lanes, refused⟩ := same ⟨block.1, held.observation ++ block.2.1⟩
    exact ⟨all, lanes.trans (append_assoc _ _ _), refused⟩

end synth
