/- [IR-LEAN] [SYNTH-GUARANTEES] `every_input` proves what compiled code answers for EVERY input, not chosen ones. It
   runs the emitted function on unknown integers until the run waits for a comparison, splits on that comparison and
   carries on, so each path of the code becomes one case that Lean's kernel closes by computing. It adds no axiom. -/
import Lean
import LlvmSubset
open Lean Elab Tactic Meta

namespace EveryInput

/-- Both answers of a comparison, each kept as a fact about it. -/
theorem split (test : Bool) {goal : Prop} (yes : test = true → goal) (no : test = false → goal) : goal := by
  cases test
  · exact no rfl
  · exact yes rfl

/-- Both answers of a decision, each kept as a fact. -/
theorem either {condition : Prop} (decision : Decidable condition) {goal : Prop} (yes : condition → goal)
    (no : ¬condition → goal) : goal :=
  match decision with
  | isTrue held => yes held
  | isFalse failed => no failed

/-- A comparison may be replaced by its known answer. -/
theorem known {test answer : Bool} (goal : Bool → Prop) (fact : test = answer) (rest : goal answer) : goal test :=
  fact ▸ rest

/-- What holds of a comparison's answer holds of the comparison. -/
theorem carried {test answer : Bool} (claim : Bool → Prop) (fact : test = answer) (held : claim answer) : claim test :=
  fact ▸ held

/-- A branch whose condition holds takes its first arm. -/
theorem taken {condition : Prop} (goal : Decidable condition → Prop) (held : condition) (rest : goal (isTrue held)) :
    ∀ decision, goal decision
  | isTrue _ => rest
  | isFalse refuted => absurd held refuted

/-- A branch whose condition fails takes its second arm. -/
theorem refused {condition : Prop} (goal : Decidable condition → Prop) (failed : ¬condition)
    (rest : goal (isFalse failed)) : ∀ decision, goal decision
  | isTrue held => absurd held failed
  | isFalse _ => rest

/-- Different numbers are different machine integers. -/
theorem apart (one other : Int) (differ : ¬one = other) : ¬LlvmSubset.Val.int one = .int other
  | same => differ (LlvmSubset.Val.int.inj same)

/-- An input itself, or an input read as a signed machine integer. -/
def rawInput (e : Expr) : Bool :=
  e.isFVar || (e.isAppOfArity ``LlvmSubset.asSigned 2 && e.appArg!.isFVar)

/-- A comparison of the IR semantics whose answer depends on an unknown input. An equality counts only on the input
    itself: the compiler also compares flags it has just made, and those follow from the answers already known. -/
def undecided (e : Expr) : Bool :=
  !e.hasLooseBVars && e.hasFVar && (e.isAppOfArity ``LlvmSubset.intLe 2 || e.isAppOfArity ``LlvmSubset.intLt 2 ||
    (e.isAppOfArity ``LlvmSubset.intEq 2 && (rawInput e.appArg! || rawInput e.appFn!.appArg!)))

/-- `e` reduced to its head, stopping at an undecided comparison instead of running into it. -/
partial def advanced (e : Expr) : MetaM Expr := do
  if undecided e then return e
  unless e.hasFVar do return ← whnf e
  let core ← whnfCore e
  if undecided core then return core
  match ← unfoldDefinition? core with
  | some opened => advanced opened
  | none => return core

/-- `e` run until it waits, with `hole` in the place of what it waits for, and that. -/
partial def waiting (e : Expr) : MetaM (Option (Expr × Expr)) := do
  let e ← advanced e
  if undecided e then return some (.bvar 0, e)
  if let .proj family index held := e then
    return (← waiting held).map fun (around, wanted) => (.proj family index around, wanted)
  let .const name _ := e.getAppFn | return none
  match ← getConstInfo name with
  | .recInfo info =>
    let args := e.getAppArgs
    let some held := args[info.getMajorIdx]? | return none
    if name == ``Decidable.rec then
      return some (mkAppN e.getAppFn (args.set! info.getMajorIdx (.bvar 0)), held)
    return (← waiting held).map fun (around, wanted) =>
      (mkAppN e.getAppFn (args.set! info.getMajorIdx around), wanted)
  -- A finished value may still hold an unfinished part, such as the flag inside `some (.int flag)`.
  | .ctorInfo info =>
    let args := e.getAppArgs
    for at_ in [info.numParams:args.size] do
      if let some (around, wanted) := ← waiting args[at_]! then
        return some (mkAppN e.getAppFn (args.set! at_ around), wanted)
    return none
  | .defnInfo _ => match ← delta? e with
    | some opened => if opened == e then return none else waiting opened.headBeta
    | none => return none
  | _ => return none

/-- `e` computed everywhere, leaving each undecided comparison as it stands. -/
def computed (e : Expr) : MetaM Expr :=
  withTransparency .all <| Meta.transform e (pre := fun part => do
    if undecided part then return .done part
    if part.hasLooseBVars || part.isSort || part.isLambda || part.isForall then return .continue
    let further ← whnf part
    return if further == part then .continue else .visit further)

/-- The number a closed machine integer is. -/
def number? (e : Expr) : MetaM (Option Int) := do
  let e ← whnf e
  unless e.isAppOfArity ``Int.ofNat 1 || e.isAppOfArity ``Int.negSucc 1 do return none
  let some size := (← whnf e.appArg!).rawNatLit? | return none
  return some (if e.isAppOf ``Int.ofNat then .ofNat size else .negSucc size)

/-- Whether two sides of comparisons are the same number. A side with an unknown is never compared with one without,
    which could only unfold both to the end and fail. -/
def sameSide (one other : Expr) : MetaM Bool := do
  if one.hasFVar != other.hasFVar then return false
  unless one.hasFVar do
    if let (some left, some right) := (← number? one, ← number? other) then return left == right
  if one.isAppOfArity ``LlvmSubset.asSigned 2 && other.isAppOfArity ``LlvmSubset.asSigned 2 then
    return (← isDefEq one.appFn!.appArg! other.appFn!.appArg!) && (← isDefEq one.appArg! other.appArg!)
  isDefEq one other

/-- Whether `asked` and `test` are one question. -/
def sameQuestion (asked test : Expr) : MetaM Bool := do
  unless undecided asked && undecided test do return ← isDefEq asked test
  if asked.getAppFn != test.getAppFn then return false
  return (← sameSide asked.appFn!.appArg! test.appFn!.appArg!) && (← sameSide asked.appArg! test.appArg!)

/-- The fact about `test` among `facts`: the comparison, its answer and the proof. -/
def recalled (facts : List (Expr × Bool × Expr)) (test : Expr) : MetaM (Option (Expr × Bool × Expr)) :=
  withTransparency .all <| facts.findM? fun (asked, _, _) => sameQuestion asked test

/-- What the facts so far say of a condition: it holds or fails, with the proof, or a comparison must be split first. -/
inductive Settled where
  | known (holds : Bool) (proof : Expr)
  | needs (question : Expr)

/-- Settle `condition`, resolving what each of its sides waits for. -/
partial def settle (facts : List (Expr × Bool × Expr)) (condition : Expr) : MetaM Settled := do
  let condition ← whnfR condition
  if let some inner := condition.not? then
    match ← settle facts inner with
    | .known true proof => return .known false (← withLocalDeclD `failed (mkNot inner) fun failed =>
        mkLambdaFVars #[failed] (mkApp failed proof))
    | .known false proof => return .known true proof
    | asked => return asked
  let resolved (domain around wanted : Expr) : MetaM Settled := do
    -- `goal reached` settled, carried back to the condition by `lemma_`.
    let through (reached : Expr) (lemma_ : Expr → Expr → Expr) : MetaM Settled := do
      let .known holds proof ← settle facts (around.instantiate1 reached) | settle facts (around.instantiate1 reached)
      let body := if holds then around else mkNot around
      return .known holds (lemma_ (.lam `answer domain body .default) proof)
    if undecided wanted then
      let some (_, answer, fact) ← recalled facts wanted | return .needs wanted
      through (toExpr answer) fun motive proof => mkAppN (mkConst ``carried) #[wanted, toExpr answer, motive, fact, proof]
    else
      let inner := (← whnf domain).appArg!
      let .known holds fact ← settle facts inner | settle facts inner
      let (ctor, lemma_) := if holds then (``Decidable.isTrue, ``taken) else (``Decidable.isFalse, ``refused)
      through (mkApp2 (mkConst ctor) inner fact) fun motive proof => mkAppN (mkConst lemma_) #[inner, motive, fact, proof, wanted]
  if let some (α, left, right) := condition.eq? then
    let equal (left right : Expr) : MetaM Expr := return mkApp3 (mkConst ``Eq [← getLevel α]) α left right
    if let some (around, wanted) := ← waiting left then
      return ← resolved (← inferType wanted) (← equal around right) wanted
    if let some (around, wanted) := ← waiting right then
      return ← resolved (← inferType wanted) (← equal left around) wanted
    -- Two machine integers are equal exactly when the numbers in them are.
    let (left, right) := (← whnf left, ← whnf right)
    if left.isAppOfArity ``LlvmSubset.Val.int 1 && right.isAppOfArity ``LlvmSubset.Val.int 1 then
      let inner ← mkEq left.appArg! right.appArg!
      match ← settle facts inner with
      | .known true proof => return .known true (← mkCongrArg (mkConst ``LlvmSubset.Val.int) proof)
      | .known false proof => return .known false (mkApp3 (mkConst ``apart) left.appArg! right.appArg! proof)
      | asked => return asked
  -- Computed first: the decision below is looked up without unfolding the runs still inside the condition.
  let condition ← computed condition
  if condition.hasFVar then
    let some (_, answer, fact) ← recalled facts condition | return .needs condition
    return .known answer fact
  let decision ← whnf (← synthInstance (← mkAppM ``Decidable #[condition]))
  let holds := decision.isAppOf ``Decidable.isTrue
  unless holds || decision.isAppOf ``Decidable.isFalse do throwError "every_input: cannot decide {condition}: {decision}"
  return .known holds (← mkDecideProof (if holds then condition else mkNot condition))

/-- Run both sides of the goal, splitting on each comparison they wait for, until they are the same value. -/
partial def run (goal : MVarId) (facts : List (Expr × Bool × Expr)) (depth : Nat) : MetaM Unit := goal.withContext do
  if depth = 0 then throwError "every_input: the run did not end"
  let type ← instantiateMVars (← goal.getType)
  let some (α, lhs, rhs) := type.eq? | throwError "every_input: the goal is not an equality"
  let level ← getLevel α
  let claim (left right : Expr) := mkApp3 (mkConst ``Eq [level]) α left right
  -- Go on with `motive reached`, which `justified` turns back into the goal.
  let next (motive reached : Expr) (justified : Expr → Expr) : MetaM Unit := do
    let rest ← mkFreshExprSyntheticOpaqueMVar (motive.beta #[reached])
    goal.assign (justified rest)
    run rest.mvarId! facts (depth - 1)
  -- One side of a split: the goal again, knowing `fact`.
  let arm (key fact : Expr) (answer : Bool) : MetaM Expr := withLocalDeclD `fact fact fun held => do
    let rest ← mkFreshExprSyntheticOpaqueMVar type
    run rest.mvarId! ((key, answer, held) :: facts) (depth - 1)
    mkLambdaFVars #[held] (← instantiateMVars rest)
  let ask (question : Expr) : MetaM Unit := do
    if undecided question then
      goal.assign (mkAppN (mkConst ``split) #[question, type,
        ← arm question (← mkEq question (toExpr true)) true, ← arm question (← mkEq question (toExpr false)) false])
    else
      let decision ← synthInstance (← mkAppM ``Decidable #[question])
      goal.assign (mkAppN (mkConst ``either) #[question, decision, type,
        ← arm question question true, ← arm question (mkNot question) false])
  let found ← withTransparency .all do
    if let some (around, wanted) := ← waiting lhs then return some (claim around rhs, wanted)
    return (← waiting rhs).map fun (around, wanted) => (claim lhs around, wanted)
  match found with
  | none =>
    unless ← withTransparency .all (isDefEq lhs rhs) do
      throwError "every_input: the code answers {← computed lhs}, the theorem says {← computed rhs}"
    goal.assign (mkApp2 (mkConst ``Eq.refl [level]) α rhs)
  | some (around, wanted) =>
    let domain ← inferType wanted
    let motive := .lam `answer domain around .default
    if undecided wanted then
      let some (_, answer, fact) ← recalled facts wanted | ask wanted
      next motive (toExpr answer) fun rest => mkAppN (mkConst ``known) #[wanted, toExpr answer, motive, fact, rest]
    else
      let condition := (← withTransparency .all (whnf domain)).appArg!
      match ← withTransparency .all (settle facts condition) with
      | .needs question => ask question
      | .known holds fact =>
        let (ctor, lemma_) := if holds then (``Decidable.isTrue, ``taken) else (``Decidable.isFalse, ``refused)
        next motive (mkApp2 (mkConst ctor) condition fact) fun rest =>
          mkAppN (mkConst lemma_) #[condition, motive, fact, rest, wanted]

elab "every_input" : tactic => do
  -- The theorem's name goes into every refusal, so a broken copy of the code is seen to lose that theorem.
  let name := (← Term.getDeclName?).getD .anonymous
  withTacticInfoContext (← getRef) <| try run (← getMainGoal) [] 400
    catch refusal => throwError "{name}: {refusal.toMessageData}"
  setGoals []

end EveryInput
