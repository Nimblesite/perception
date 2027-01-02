import Osprey
/- Theorems about src/synth/src/outcomes.ospml: a refusal is never lost, hidden or replaced by a value. -/
open Osprey
namespace synth
variable {α β γ ε : Type}

--! type Fault
--! Outcomes::orFault (outcome : Result α β) (fault : ε) : Result α ε
--! Outcomes::carried (outcome : Result α ε) (step : α → Result β ε) : Result β ε
--! Outcomes::mapped (outcome : Result α ε) (build : α → β) : Result β ε
--! Outcomes::provided (ok : Bool) (fault : ε) (build : Nothing → Result α ε) : Result α ε
--! Outcomes::requiring (condition : Bool) (value : Nothing → α) (fault : ε) : Result α ε
--! Outcomes::every (items : List α) (step : α → Result β ε) : Result (List β) ε
--! Outcomes::itemOr (items : List α) (index : Int) (fault : ε) : Result α ε
--! Outcomes::folded (items : List α) (initial : β) (step : β → α → Result β ε) : Result β ε
--! Outcomes::picked (options : List α) (index : Int) (message : String) : Result α Fault
--! Outcomes::integer (selector : Flt) (message : String) : Result Int Fault
--! Outcomes::chosen (selector : Flt) (options : List α) (message : String) : Result α Fault

/-- [SYNTH-MODULES-OUTCOMES] Chained steps obey the three laws of a monad, so how a chain is nested never changes its answer,
    and the first refusal is the answer. -/
theorem chainingIsLawful (value : α) (why : ε) (outcome : Result α ε) (step : α → Result β ε) (next : β → Result γ ε) (build : α → β) :
    Outcomes.carried (.Success value) step = step value ∧
    Outcomes.carried (.Error why) step = .Error why ∧
    Outcomes.carried outcome .Success = outcome ∧
    Outcomes.carried (Outcomes.carried outcome step) next = Outcomes.carried outcome (fun held => Outcomes.carried (step held) next) ∧
    Outcomes.mapped outcome build = Outcomes.carried outcome (fun held => .Success (build held)) := by
  cases outcome <;> exact ⟨rfl, rfl, rfl, rfl, rfl⟩

/-- [SYNTH-MODULES-OUTCOMES] A value comes out only when the condition held, and a refusal is always the one that was asked for. -/
theorem nothingPassesUnchecked (ok : Bool) (value : Nothing → α) (held : α) (outcome : Result α β) (why : ε) :
    (Outcomes.requiring ok value why = .Success held ↔ ok = true ∧ value () = held) ∧
    (ok = false → Outcomes.requiring ok value why = .Error why) ∧
    (Outcomes.orFault outcome why = .Success held ↔ outcome = .Success held) ∧
    (∀ old : β, outcome = .Error old → Outcomes.orFault outcome why = .Error why) := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · cases ok
    · exact ⟨fun h => (Result.noConfusion h), fun h => Bool.noConfusion h.1⟩
    · exact ⟨fun h => ⟨rfl, Result.Success.inj h⟩, fun h => congrArg Result.Success h.2⟩
  · intro h; cases h; rfl
  · cases outcome
    · exact ⟨fun h => congrArg Result.Success (Result.Success.inj h), fun h => congrArg Result.Success (Result.Success.inj h)⟩
    · exact ⟨fun h => Result.noConfusion h, fun h => Result.noConfusion h⟩
  · intro old h; cases h; rfl

private theorem foldedFrom (items : List α) (held : Result β ε) (step : β → α → Result β ε) :
    items.foldl (fun sofar item => Outcomes.carried sofar (fun done => step done item)) held =
      Outcomes.carried held (fun start => Outcomes.folded items start step) := by
  induction items generalizing held with
  | nil => cases held <;> rfl
  | cons item rest more =>
    show rest.foldl _ (Outcomes.carried held fun done => step done item) = _
    rw [more]
    cases held with
    | Error why => rfl
    | Success start => show _ = rest.foldl _ (step start item); rw [more]; rfl

/-- [SYNTH-MODULES-OUTCOMES] A checked fold does one item, then the rest from there, and the first refusal ends it. -/
theorem foldingStopsAtTheFirstRefusal (item : α) (rest : List α) (start : β) (step : β → α → Result β ε) :
    Outcomes.folded [] start step = .Success start ∧
    Outcomes.folded (item :: rest) start step = Outcomes.carried (step start item) (fun next => Outcomes.folded rest next step) ∧
    (∀ why, step start item = .Error why → Outcomes.folded (item :: rest) start step = .Error why) := by
  have one : Outcomes.folded (item :: rest) start step = Outcomes.carried (step start item) (fun next => Outcomes.folded rest next step) :=
    foldedFrom rest (step start item) step
  exact ⟨rfl, one, fun why h => by rw [one, h]; rfl⟩

private theorem everyFrom (items : List α) (held : List β) (step : α → Result β ε) (out : List β)
    (h : items.foldl (fun sofar item => Outcomes.carried sofar fun done => Outcomes.carried (step item) fun value => .Success (listAppend done value)) (.Success held) = .Success out) :
    ∃ more, out = held ++ more ∧ items.map step = more.map .Success := by
  induction items generalizing held with
  | nil => exact ⟨[], by rw [append_nil]; exact (Result.Success.inj h).symm, rfl⟩
  | cons item rest again =>
    have stuck : ∀ why, rest.foldl (fun sofar item => Outcomes.carried sofar fun done => Outcomes.carried (step item) fun value => .Success (listAppend done value)) (.Error why) = (.Error why : Result (List β) ε) := by
      intro why; clear again h; induction rest with
      | nil => rfl
      | cons _ _ same => exact same
    have seen : ∀ answer, step item = answer → ∃ more, out = held ++ more ∧ (item :: rest).map step = more.map .Success := by
      intro answer said
      have h' : rest.foldl _ (Outcomes.carried (step item) fun value => .Success (listAppend held value)) = .Success out := h
      rw [said] at h'
      cases answer with
      | Error why => exact Result.noConfusion ((stuck why).symm.trans h')
      | Success value =>
        have ⟨more, whole, each⟩ := again (held ++ [value]) h'
        exact ⟨value :: more, by rw [whole, append_assoc]; rfl, by show step item :: _ = _; rw [said, each]; rfl⟩
    exact seen _ rfl

/-- [SYNTH-MODULES-OUTCOMES] `every` answers a list only when each item gave a value, and then holds exactly those values, in order. -/
theorem everyKeepsEachAnswer (items : List α) (step : α → Result β ε) (out : List β)
    (h : Outcomes.every items step = .Success out) : items.map step = out.map .Success := by
  have ⟨more, whole, each⟩ := everyFrom items [] step out h
  rw [whole]; exact each

/-- What `everyKeepsEachAnswer` says of the first item and of the rest. -/
theorem firstAnswer {item : α} {rest : List α} {step : α → Result β ε} {out : List β} (h : (item :: rest).map step = out.map .Success) :
    ∃ value more, out = value :: more ∧ step item = .Success value ∧ rest.map step = more.map .Success := by
  cases out with
  | nil => exact List.noConfusion h
  | cons value more => exact ⟨value, more, rfl, (List.cons.inj h).1, (List.cons.inj h).2⟩

theorem noMoreAnswers {step : α → Result β ε} {out : List β} (h : ([] : List α).map step = out.map .Success) : out = [] := by
  cases out with
  | nil => rfl
  | cons _ _ => exact List.noConfusion h

/-- [SYNTH-MODULES-OUTCOMES] A selector is taken only when it is exactly a whole number, and picks the option of that number, counted from 0. Anything
    else is refused with the sentence that was asked for. -/
theorem aSelectorPicksItsOption (selector : Flt) (options : List α) (message : String) (item : α) (why : Fault) (index : Int) :
    (Outcomes.chosen selector options message = .Success item ↔
      ∃ at_ : Nat, floatToInt selector = .Success (at_ : Int) ∧ (toFloat at_ == selector) = true ∧ options[at_]? = some item) ∧
    (Outcomes.integer selector message = .Success index ↔ floatToInt selector = .Success index ∧ (toFloat index == selector) = true) ∧
    (Outcomes.chosen selector options message = .Error why → why = .InvalidConfiguration message) := by
  unfold Outcomes.chosen Outcomes.integer Outcomes.picked
  cases read : floatToInt selector with
  | Error _ => exact ⟨⟨fun h => Result.noConfusion h, fun ⟨_, h, _⟩ => Result.noConfusion h⟩,
      ⟨fun h => Result.noConfusion h, fun h => Result.noConfusion h.1⟩, fun h => (Result.Error.inj h).symm⟩
  | Success whole =>
    unfold Outcomes.orFault Outcomes.carried Outcomes.requiring Outcomes.provided Outcomes.itemOr; dsimp only
    cases exact_ : toFloat whole == selector with
    | false => exact ⟨⟨fun h => Result.noConfusion h, fun ⟨_, h, same, _⟩ => by cases h; exact Bool.noConfusion (exact_.symm.trans same)⟩,
        ⟨fun h => Result.noConfusion h, fun ⟨h, same⟩ => by cases h; exact Bool.noConfusion (exact_.symm.trans same)⟩, fun h => (Result.Error.inj h).symm⟩
    | true =>
      refine ⟨?_, ⟨fun h => by cases h; exact ⟨rfl, exact_⟩, fun ⟨h, _⟩ => by cases h; rfl⟩, ?_⟩
      · dsimp only
        cases whole with
        | negSucc _ => exact ⟨fun h => Result.noConfusion h, fun ⟨_, h, _⟩ => Int.noConfusion (Result.Success.inj h)⟩
        | ofNat at_ =>
          unfold listGet; dsimp only
          cases there : options[at_]? with
          | none => exact ⟨fun h => Result.noConfusion h, fun ⟨_, h, _, held⟩ => by cases h; exact Option.noConfusion (there.symm.trans held)⟩
          | some found => exact ⟨fun h => by cases h; exact ⟨at_, rfl, exact_, there⟩, fun ⟨_, h, _, held⟩ => by cases h; rw [there] at held; cases held; rfl⟩
      · dsimp only
        cases listGet options whole with
        | Error _ => exact fun h => (Result.Error.inj h).symm
        | Success _ => exact fun h => Result.noConfusion h

end synth
