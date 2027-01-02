import Graphs
/- A theorem about src/synth/src/components.ospml: a module never ends up with one setting twice. -/
open Osprey
namespace synth

--! Components::parameter (key : String) (label : String) (unit : Unit) (low : Flt) (high : Flt) (value : Flt) : Parameter
--! Components::withOption (n : Node) (key : String) (label : String) (maximum : Flt) (value : Flt) : Node

private theorem onlyTheNewOne (key : String) (added : Parameter) (items : List Parameter) (is : added.key = key) :
    matching (fun p => p.key == key) (items.filter (fun p => p.key != key) ++ [added]) = 1 := by
  induction items with
  | nil =>
    show (if (added.key == key) = true then 1 else 0) = 1
    rw [is]; exact if_pos (decide_eq_true rfl)
  | cons p rest same =>
    unfold List.filter
    cases named : p.key == key with
    | true => rw [show (p.key != key) = false from congrArg not named]; exact same
    | false =>
      rw [show (p.key != key) = true from congrArg not named]
      show (if (p.key == key) = true then _ else _) = _
      rw [named]; exact same

/-- [SYNTH-MODULES-COMPONENTS] Giving a module an option leaves the module, its processor and its ports alone, keeps every other setting as it
    was and in order, and puts the option last, from 0 to its maximum. A module has the option exactly once, however often it is given. -/
theorem anOptionIsThereOnce (n : Node) (key label : String) (maximum value : Flt) :
    { Components.withOption n key label maximum value with parameters := n.parameters } = n ∧
    (Components.withOption n key label maximum value).parameters =
      n.parameters.filter (fun p => p.key != key) ++ [⟨key, label, .Ratio, Flt.lit 0 0, maximum, value, true⟩] ∧
    matching (fun p => p.key == key) (Components.withOption n key label maximum value).parameters = 1 :=
  ⟨rfl, rfl, onlyTheNewOne key _ n.parameters rfl⟩

end synth
