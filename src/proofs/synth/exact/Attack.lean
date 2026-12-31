import Lean
import Order
/- [SYNTH-DSP-PROOFS-MUTANTS] What Mutant Kit needs to attack the formulas and their theorems.

   `#python` prints a formula as Python, so Mutant Kit's own Python generator makes the mutants. `#refute` looks for
   an input that makes a theorem's statement false on the code as it now is. A mutant is killed only by such an input,
   never because a proof stopped working. -/
open Lean Meta Elab Command

namespace Attack
def unary : List (Name × String) := [(``Exact.sqrt, "sqrt"), (``Exact.exp, "exp"), (``Exact.log, "log"),
  (``Exact.sin, "sin"), (``Exact.cos, "cos"), (``Exact.tan, "tan"), (``Exact.floor, "floor"), (``Exact.ceil, "ceil"),
  (``Exact.abs, "abs"), (``Exact.log2, "log2"), (``Exact.log10, "log10"), (``Exact.atan2, "atan2")]

def decimal (m e : Nat) : String :=
  let digits := toString m
  let padded := "".pushn '0' (e + 1 - digits.length) ++ digits
  (padded.take (padded.length - e)) ++ "." ++ padded.drop (padded.length - e)

partial def python (e : Expr) : MetaM String := do
  let e := e.consumeMData
  let two (op : String) (a b : Expr) := do return s!"({← python a} {op} {← python b})"
  match e.getAppFnArgs with
  | (``HAdd.hAdd, #[_, _, _, _, a, b]) => two "+" a b
  | (``HSub.hSub, #[_, _, _, _, a, b]) => two "-" a b
  | (``HMul.hMul, #[_, _, _, _, a, b]) => two "*" a b
  | (``HDiv.hDiv, #[_, _, _, _, a, b]) => two "/" a b
  | (``HPow.hPow, #[_, _, _, _, a, b]) => two "**" a b
  | (``Neg.neg, #[_, _, a]) => return s!"(-{← python a})"
  | (``LE.le, #[_, _, a, b]) => two "<=" a b
  | (``LT.lt, #[_, _, a, b]) => two "<" a b
  | (``GE.ge, #[_, _, a, b]) => two ">=" a b
  | (``GT.gt, #[_, _, a, b]) => two ">" a b
  | (``BEq.beq, #[_, _, a, b]) => two "==" a b
  | (``Eq, #[_, a, _]) => python a
  | (``And, #[a, b]) => two "and" a b
  | (``Or, #[a, b]) => two "or" a b
  | (``and, #[a, b]) => two "and" a b
  | (``or, #[a, b]) => two "or" a b
  | (``Not, #[a]) => return s!"(not {← python a})"
  | (``not, #[a]) => return s!"(not {← python a})"
  | (``Decidable.decide, #[a, _]) => python a
  | (``Max.max, #[_, _, a, b]) => return s!"max({← python a}, {← python b})"
  | (``Min.min, #[_, _, a, b]) => return s!"min({← python a}, {← python b})"
  | (``ite, #[_, c, _, a, b]) => return s!"({← python a} if {← python c} else {← python b})"
  | (``OfNat.ofNat, #[_, n, _]) => return toString ((← getNatValue? n).getD 0)
  | (``OfScientific.ofScientific, #[_, _, m, _, x]) => return decimal ((← getNatValue? m).getD 0) ((← getNatValue? x).getD 0)
  | (name, args) =>
    if let .fvar id := e then return toString (← id.getUserName)
    let shown := (unary.lookup name).getD name.getString!
    let given ← args.filterM fun a => do
      let t ← inferType a
      return !(t.isSort || t.isAppOf ``Ops || t.isAppOf ``Field)
    if given.isEmpty then return s!"{shown}()"
    return s!"{shown}({", ".intercalate (← given.toList.mapM python)})"

partial def body (e : Expr) : MetaM String := do
  match e.consumeMData with
  | .letE name type value rest _ =>
    let line := s!"    {name} = {← python value}\n"
    withLetDecl name type value fun x => do return line ++ (← body (rest.instantiate1 x))
  | e => return s!"    return {← python e}\n"

/-- Print each formula of a namespace as Python, in the order given. -/
elab "#python " names:ident* : command => liftTermElabM do
  for name in names do
    let info ← getConstInfo (← resolveGlobalConstNoOverload name)
    lambdaTelescope info.value! fun xs e => do
      let given ← xs.filterM fun x => do return (← x.fvarId!.getBinderInfo) == .default
      let kind (e : Expr) := do return if (← inferType e).isConstOf ``Bool then "bool" else "float"
      let shown ← given.toList.mapM fun x => return s!"{← x.fvarId!.getUserName}: {← kind x}"
      IO.print s!"def {info.name.getString!}({", ".intercalate shown}) -> {← kind e}:\n{← body e}\n\n"

def small (x : Float) : Nat := x.abs.toUInt64.toNat % 9

/-- Up to eight values. -/
def several (v : Nat → Float) (i : Nat) : List Float := (List.range (small (v i))).map fun j => v (i + 31 * (j + 1))

def finite (x : Float) : Bool := x.isFinite && x.abs < 1e12
def apart (a b : Float) : Bool := finite a && finite b && (a - b).abs > 1e-6 * (1 + a.abs + b.abs)
def above (a b : Float) : Bool := finite a && finite b && a > b + 1e-6 * (1 + a.abs + b.abs)
def notBelow (a b : Float) : Bool := finite a && finite b && !(a < b)
def equal (a b : Float) : Bool := a == b
def invert (a : Float) : Float := 1 / a

def positive (x : Float) : Bool := x > 0

/-- The statement's own operations are the machine's. -/
def concrete (e : Expr) : MetaM Expr := do
  Meta.transform e (pre := fun e => do
    if e.isAppOf ``Field.toOps || (e.isFVar && (← inferType e).isAppOf ``Ops) then return .done (mkConst ``machine)
    if e.isAppOfArity ``Field.inv 3 then return .visit (mkApp (mkConst ``invert) e.appArg!)
    return .continue)

mutual
/-- True where the proposition is false by more than rounding explains. -/
partial def broken (v : Expr) (next : IO.Ref Nat) (p : Expr) : MetaM Expr := do
  let p := p.consumeMData.headBeta
  match p with
  | .forallE _ type rest _ =>
    if ← isProp type then
      return ← mkAppM ``and #[← holds v next type, ← broken v next (rest.instantiate1 (← mkSorry type false))]
    if type.isAppOf ``Ops || type.isAppOf ``Field || type.isAppOf ``Elementary then
      return ← withLocalDeclD `laws type fun x => do broken v next (← concrete (rest.instantiate1 x))
    if type.isSort then return ← broken v next (rest.instantiate1 (mkConst ``Float))
    let i ← next.modifyGet fun i => (i, i + 1)
    let value := mkApp v (mkRawNatLit i)
    let type ← whnf type
    if type.isConstOf ``Float then return ← broken v next (rest.instantiate1 value)
    if type.isConstOf ``Nat then return ← broken v next (rest.instantiate1 (← mkAppM ``small #[value]))
    if type.isAppOf ``List then return ← broken v next (rest.instantiate1 (← mkAppM ``several #[v, mkRawNatLit i]))
    if type.isConstOf ``Bool then return ← broken v next (rest.instantiate1 (← mkAppM ``positive #[value]))
    throwError "refute: cannot choose a {type}"
  | .letE _ _ value rest _ => broken v next (rest.instantiate1 value)
  | _ => match p.getAppFnArgs with
    | (``Eq, #[type, a, b]) => if type.isConstOf ``Float then mkAppM ``apart #[a, b] else mkAppM ``bne #[a, b]
    | (``Ne, #[_, a, b]) => mkAppM ``equal #[a, b]
    | (``LE.le, #[_, _, a, b]) => mkAppM ``above #[a, b]
    | (``LT.lt, #[_, _, a, b]) => mkAppM ``notBelow #[a, b]
    | (``And, #[a, b]) => do mkAppM ``or #[← broken v next a, ← broken v next b]
    | (``Or, #[a, b]) => do mkAppM ``and #[← broken v next a, ← broken v next b]
    | (``Not, #[a]) => holds v next a
    | _ => throwError "refute: cannot judge {p}"
/-- Whether an assumption holds for the chosen input. -/
partial def holds (v : Expr) (next : IO.Ref Nat) (p : Expr) : MetaM Expr := do
  match p.consumeMData.getAppFnArgs with
  | (``Eq, #[_, a, b]) => mkAppM ``BEq.beq #[a, b]
  | (``Ne, #[_, a, b]) => mkAppM ``bne #[a, b]
  | (``LE.le, _) | (``LT.lt, _) => mkDecide p
  | (``And, #[a, b]) => do mkAppM ``and #[← holds v next a, ← holds v next b]
  | (``Or, #[a, b]) => do mkAppM ``or #[← holds v next a, ← holds v next b]
  | (``Not, #[a]) => do mkAppM ``not #[← holds v next a]
  | _ => throwError "refute: cannot check the assumption {p}"
end
def likely : Array Float := #[0, 1, -1, 0.5, -0.5, 2, -2, 0.25, 0.75, 3, 4, 8, 0.1, -0.3, 1.7, 10, 0.9, 20, 0.05, -5]
def chosen (seed i : Nat) : Float :=
  let r := (seed * 7919 + i * 104729 + seed * seed * 31 + 17) * 48271 % 2147483647
  if r % 3 == 0 then (Float.ofNat (r / 3 % 40001) - 20000) / 4000 else likely[r / 3 % likely.size]!

/-- The first seed whose input makes the test true. -/
def search (test : (Nat → Float) → Bool) : Option Nat := (List.range 20000).find? fun seed => test (chosen seed)

/-- The formulas a statement names. -/
def named (type : Expr) : MetaM (Array Name) := do
  let env ← getEnv
  return (type.getUsedConstants.filter fun n => (`Exact.synth).isPrefixOf n && (env.find? n matches some (.defnInfo _)) &&
    !((env.find? n).any fun info => info.type.getUsedConstants.contains ``List)).qsort Name.lt

/-- Useless code in a formula's place: it always answers 0 or 1, or hands back one of its arguments. -/
def useless (name : Name) : MetaM (Array (String × Expr)) := do
  forallTelescope (← getConstInfo name).type fun xs result => do
    if result.isConstOf ``Bool then
      return #[("always false", ← mkLambdaFVars xs (mkConst ``false)), ("always true", ← mkLambdaFVars xs (mkConst ``true))]
    let mut out := #[]
    for n in [0, 1] do
      out := out.push (s!"always {n}", ← mkLambdaFVars xs (← mkAppOptM ``OfNat.ofNat #[result, mkRawNatLit n, none]))
    for x in xs do
      if (← inferType x) == result then out := out.push (s!"hands back {← x.fvarId!.getUserName}", ← mkLambdaFVars xs x)
    return out

/-- The first seed whose input makes a statement false. -/
def refuted (type : Expr) : MetaM (Option Nat) := do
  let next ← IO.mkRef 0
  let test ← withLocalDeclD `v (← mkArrow (mkConst ``Nat) (mkConst ``Float)) fun v => do
    mkLambdaFVars #[v] (← instantiateMVars (← broken v next type))
  unsafe evalExpr (Option Nat) (← mkAppM ``Option #[mkConst ``Nat]) (← mkAppM ``search #[test])

/-- Search for an input that makes a theorem's statement false. Prints it and fails when there is one. The search is
    evaluated as one closed term, so no `Float` crosses between compiled and interpreted code. -/
elab "#refute " name:ident : command => liftTermElabM do
  let info ← getConstInfo (← resolveGlobalConstNoOverload name)
  match ← refuted info.type with
  | some seed => throwError "FALSE {info.name} at {(List.range 12).map (chosen seed)}"
  | none => logInfo m!"HOLDS {info.name}"

/-- Whether a claim is the formula's own text: with the names unfolded, nothing is left to prove. -/
partial def repeats (p : Expr) : MetaM Bool := do
  match p.consumeMData.getAppFnArgs with
  | (``Eq, #[_, a, b]) => withTransparency .all (isDefEq a b)
  | (``And, #[a, b]) => return (← repeats a) && (← repeats b)
  | _ => return false

/-- [SYNTH-DSP-PROOFS-FAKES] Judge one theorem for `mutantkit fake-check`: each formula it names is replaced with useless
    code, and only an input that makes the statement false counts as noticing. Code that no input tells from the
    formula itself is not a replacement. Prints Mutant Kit's `PROOF` line. -/
elab "#judge " name:ident : command => liftTermElabM do
  let info ← getConstInfo (← resolveGlobalConstNoOverload name)
  let mut made := 0
  let mut missed := #[]
  for formula in ← named info.type do
    for (label, code) in ← useless formula do
      let real ← mkConstWithLevelParams formula
      let same ← forallTelescope (← getConstInfo formula).type fun xs _ => do
        mkForallFVars xs (← mkEq (mkAppN real xs) (code.beta xs))
      if (← refuted same).isNone then continue
      made := made + 1
      let swapped := info.type.replace fun e => if e.isConstOf formula then some code else none
      if (← refuted (← Core.betaReduce swapped)).isNone then missed := missed.push s!"{formula.getString!} {label}"
  let copied ← forallTelescope info.type fun _ claim => repeats claim
  let verdict :=
    if made == 0 then "no break was made"
    else if copied then "it only repeats the code"
    else if missed.isEmpty then "pass"
    else s!"stays true for useless code: {"; ".intercalate missed.toList}"
  IO.println s!"PROOF\t{info.name}\t{made}\t{made - missed.size}\t{verdict}"
end Attack

/-- A file of theorems read for its statements alone: whether a proof still works says nothing about a mutant. -/
macro_rules
  | `(command| $_:declModifiers theorem $name:declId $sig:declSig $_:declVal) => `(command| axiom $name:declId $sig:declSig)
