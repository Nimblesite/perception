import Parameters
/- Theorems about src/synth/src/render_inputs.ospml: no broken sample leaves the renderer. -/
open Osprey
namespace synth

--! RenderInputs::component (plan : Prepared) (identity : Int) : Result Node Fault

/-- [SYNTH-MODULES-RENDERINPUTS] The renderer asks for a module by its identity and gets the patch's first module of that identity, or a refusal. -/
theorem aScheduledModuleIsThere (plan : Prepared) (identity : Int) :
    RenderInputs.component plan identity = match firstMatch (fun each => each.identity == identity) plan.graph.nodes with
      | some n => .Success n | none => Outcomes.missing "Render schedule names an absent component." := by
  unfold RenderInputs.component
  rw [(lookupsAnswerWhatWasAsked plan.graph identity ⟨0, .Oscillator, [], [], []⟩ "").1]
  cases firstMatch (fun each : Node => each.identity == identity) plan.graph.nodes <;> rfl

--! RenderInputs::parameter (snapshot : Observation) (identity : Int) (key : String) : Result Flt Fault
--! RenderInputs::settings (snapshot : Observation) (identity : Int) (keys : List String) : Result (List Flt) Fault
--? Ranges::finite : Flt → Bool
--! RenderInputs::checkedSample (value : Flt) : Result Flt Fault
--! RenderInputs::inRange (xs : List Flt) (i : Int) (n : Int) : Bool within xs.length + 1
--! RenderInputs::checkedSamples (xs : List Flt) (count : Int) : Result (List Flt) Fault

/-- Every one of them is a finite number within the renderer's bound, by its definition. -/
def allFinite : List Flt → Bool
  | [] => true
  | x :: rest => Ranges.finite x && allFinite rest

private theorem scanned (before rest : List Flt) (steps : Nat) (enough : rest.length < steps) (room : Indexable (before ++ rest)) :
    RenderInputs.inRangeLoop steps (before ++ rest) before.length ((before ++ rest).length : Nat) = allFinite rest := by
  induction rest generalizing before steps with
  | nil => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      unfold RenderInputs.inRangeLoop; rw [append_nil]
      show (!(Compared.less (before.length : Int) before.length) || _) = true
      rw [less_same]; rfl
  | cons x rest same => cases steps with
    | zero => exact absurd enough (Nat.not_lt_zero _)
    | succ steps =>
      have size : (before ++ x :: rest).length = before.length + (rest.length + 1) := length_append _ _
      have more : before.length < (before ++ x :: rest).length := by rw [size]; exact Nat.lt_add_of_pos_right (Nat.succ_pos _)
      have moved : before ++ x :: rest = (before ++ [x]) ++ rest := by rw [append_assoc]; rfl
      unfold RenderInputs.inRangeLoop
      show (!(Compared.less (before.length : Int) ((before ++ x :: rest).length : Nat)) || _) = _
      rw [less_true more, listGet_past, satAdd_one (Nat.le_trans more room)]
      show (Ranges.finite x && _) = (Ranges.finite x && _)
      rw [show before.length + 1 = (before ++ [x]).length from (length_append before [x]).symm, moved,
        same (before ++ [x]) steps (Nat.lt_of_succ_lt_succ enough) (moved ▸ room)]

/-- [SYNTH-MODULES-RENDERINPUTS] A block of samples is passed on, unchanged, exactly when every sample in it is finite and within bounds;
    one bad sample anywhere refuses the whole block. The same holds for a single sample. -/
theorem noBadSampleLeaves (xs out : List Flt) (x y : Flt) (room : Indexable xs) :
    (RenderInputs.checkedSamples xs xs.length = .Success out ↔ allFinite xs = true ∧ xs = out) ∧
    (RenderInputs.checkedSample x = .Success y ↔ Ranges.finite x = true ∧ x = y) := by
  have all : RenderInputs.inRange xs 0 xs.length = allFinite xs := scanned [] xs _ (Nat.lt_succ_self _) room
  unfold RenderInputs.checkedSamples RenderInputs.checkedSample; rw [all]
  exact ⟨(nothingPassesUnchecked (β := Nothing) _ _ _ (.Error ()) _).1, (nothingPassesUnchecked (β := Nothing) _ _ _ (.Error ()) _).1⟩

/-- [SYNTH-MODULES-RENDERINPUTS] A setting the snapshot does not have is refused as missing, never made up; a sample past the end of a block is
    judged as silence. -/
theorem whatIsMissingIsSaidToBe (snapshot : Observation) (identity : Int) (key : String) (why : Fault) (x : Flt) :
    (RenderInputs.parameter snapshot identity key = .Error why → why = .MissingResource "Required render parameter is missing.") ∧
    RenderInputs.inRange [x] 1 2 = Ranges.finite (Flt.lit 0 0) := by
  refine ⟨fun h => ?_, ?_⟩
  · unfold RenderInputs.parameter Parameters.valueIn at h
    cases found : Seek.first snapshot.parameters (fun p => Parameters.names p identity key) with
    | Error _ => rw [found] at h; exact (Result.Error.inj h).symm
    | Success _ => rw [found] at h; exact Result.noConfusion h
  · show (Ranges.finite (Flt.lit 0 0) && true) = _
    cases Ranges.finite (Flt.lit 0 0) <;> rfl

end synth
