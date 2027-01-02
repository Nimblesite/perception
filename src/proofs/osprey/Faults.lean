import Outcomes
/- A theorem about src/synth/src/faults.ospml with src/synth/src/outcomes.ospml, which makes the refusals it reads. -/
open Osprey
namespace synth
variable {α : Type}

--! Faults::detail (fault : Fault) : String
--! Outcomes::invalid (why : String) : Result α Fault
--! Outcomes::misfit (why : String) : Result α Fault
--! Outcomes::unsound (why : String) : Result α Fault

/-- [SYNTH-MODULES-FAULTS] The sentence a module refuses with is the one `detail` gives back, in all five classes of fault. -/
theorem everyRefusalKeepsItsWords (why : String) :
    (Outcomes.invalid why : Result α Fault) = .Error (.InvalidConfiguration why) ∧
    (Outcomes.misfit why : Result α Fault) = .Error (.IncompatibleLayout why) ∧
    (Outcomes.unsound why : Result α Fault) = .Error (.NumericalFailure why) ∧
    Faults.detail (.InvalidConfiguration why) = why ∧ Faults.detail (.IncompatibleLayout why) = why ∧
    Faults.detail (.NumericalFailure why) = why ∧ Faults.detail (.MissingResource why) = why ∧
    Faults.detail (.ExhaustedCapacity why) = why :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

end synth
