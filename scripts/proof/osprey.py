"""[SYNTH-DSP-PROOFS-OSPREY] Write the Osprey functions a proof file names into it, as Lean.

A file of src/proofs/osprey holds Lean with these marked lines:
  --! type Observation                          the Osprey type, and every type it is made of
  --! Seek::count (items : List α) … : Int      the Osprey function, whose body comes from the compiler's own syntax tree;
                                                Lean checks the types written here against that body
      … : Int within items.length + 1         the same for a loop, with the number of steps its proof must fit in
  --? Graphs::node (K) : Graph → Int → …            a function called but not read: what is proven holds whatever it does; `(K)`
                                                is for one that works on any type K
Anything this cannot translate exactly stops it.

  osprey.py <compiler> <proof.lean>                 print the Lean
  osprey.py <compiler> <proof.lean> --mutants       print how many wrong versions of those functions there are
  osprey.py <compiler> <proof.lean> --mutant <n>    print the Lean with the nth one, and what it is on stderr
"""

import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCES = ROOT / "src/synth/src"
PRIMITIVE = {"int": "Int", "float": "Flt", "string": "String", "bool": "Bool"}
BUILTIN = {
    "satAdd",
    "satSub",
    "satMul",
    "length",
    "listGet",
    "listAppend",
    "listPrepend",
    "listConcat",
    "listDrop",
    "listContains",
    "foldList",
    "mapList",
    "filterList",
    "structuralEquals",
    "floatToInt",
    "toFloat",
    "min",
    "max",
    "range",
    "map",
    "toList",
}
COMPARE = {
    "<": "Compared.less {0} {1}",
    ">": "Compared.less {1} {0}",
    "<=": "Compared.atMost {0} {1}",
    ">=": "Compared.atMost {1} {0}",
}
PLAIN = {"==", "!=", "&&", "||", "+", "-", "*", "/"}
WRONG = {
    "==": "!=",
    "!=": "==",
    "<": "<=",
    "<=": "<",
    ">": ">=",
    ">=": ">",
    "&&": "||",
    "||": "&&",
    "satAdd": "satSub",
    "satSub": "satAdd",
    "listAppend": "listPrepend",
}

REFUSALS = {
    "Outcomes::invalid",
    "Outcomes::misfit",
    "Outcomes::missing",
    "Outcomes::unsound",
    "Outcomes::requiring",
    "Ranges::checked",
}
FAULTS = {
    "InvalidConfiguration",
    "ExhaustedCapacity",
    "MissingResource",
    "IncompatibleLayout",
    "NumericalFailure",
}


def refuse(why: str) -> None:
    sys.exit(f"osprey.py: cannot translate {why}")


class Source:
    """The modules and types of the synth, read from the compiler's syntax trees."""

    def __init__(self, compiler: str) -> None:
        self.compiler, self.trees, self.files, self.type_files = compiler, {}, {}, {}
        for path in sorted(SOURCES.glob("*.ospml")):
            text = path.read_text()
            self.files.update(
                {
                    name: path
                    for name in re.findall(r"^module (\w+)", text, re.MULTILINE)
                }
            )
            self.type_files.update(
                {name: path for name in re.findall(r"^type (\w+)", text, re.MULTILINE)}
            )

    def body(self, path: pathlib.Path) -> list:
        if path not in self.trees:
            said = subprocess.run(
                [self.compiler, str(path), "--ast-json"],
                capture_output=True,
                text=True,
                check=True,
            ).stdout
            self.trees[path] = json.loads(said)["program"]["statements"][0]["body"]
        return self.trees[path]

    def function(self, module: str, name: str) -> dict:
        for each in self.body(self.files.get(module) or refuse(f"module {module}")):
            if each["kind"] == "Module" and each["path"]["segments"] == [module]:
                for item in each["body"]:
                    found = item["declaration"]
                    if found["name"] == name and found["kind"] in ("Function", "Let"):
                        return found
        refuse(f"{module}::{name}: there is no such function")

    def type(self, name: str) -> dict:
        path = self.type_files.get(name) or refuse(f"type {name}")
        return next(
            each
            for each in self.body(path)
            if each["kind"] == "Type" and each["name"] == name
        )

    def constructors(self) -> dict:
        """Every constructor of the types read so far: its type, its fields, and whether that type is a record."""
        rows = {
            "Success": ("Result", ["value"], False),
            "Error": ("Result", ["message"], False),
        }
        for tree in self.trees.values():
            for each in tree:
                for variant in each.get("variants", []):
                    record = (
                        len(each["variants"]) == 1 and variant["name"] == each["name"]
                    )
                    rows[variant["name"]] = (
                        each["name"],
                        [field["name"] for field in variant["fields"]],
                        record,
                    )
        return rows


def type_text(text: str) -> str:
    """`List<synth::Meter>` as `(List Meter)`."""
    text = text.replace("synth::", "").strip()
    found = re.fullmatch(r"(\w+)<(.+)>", text)
    if not found:
        return (
            PRIMITIVE.get(text, text)
            if re.fullmatch(r"\w+", text)
            else refuse(f"type {text}")
        )
    depth, parts = 0, [""]
    for char in found[2]:
        depth += (char == "<") - (char == ">")
        if char == "," and depth == 0:
            parts.append("")
        else:
            parts[-1] += char
    return f"({found[1]} {' '.join(type_text(part) for part in parts)})"


def type_lean(source: Source, name: str, done: set) -> str:
    """The Lean of one type, after the types of its fields."""
    if name in done:
        return ""
    done.add(name)
    found = source.type(name)
    own = {param["name"] for param in found["type_params"]}
    fields = [field for variant in found["variants"] for field in variant["fields"]]
    used = (
        {
            word
            for field in fields
            for word in re.findall(r"\w+", field["ty"].replace("synth::", ""))
        }
        - set(PRIMITIVE)
        - own
        - {"List", "Result"}
    )
    before = "".join(type_lean(source, each, done) for each in sorted(used))
    params = "".join(f" ({each} : Type)" for each in sorted(own))
    derived = "\n  deriving BEq\n\n"
    if source.constructors()[found["variants"][0]["name"]][2]:
        return (
            before
            + f"structure {name}{params} where\n"
            + "\n".join(
                f"  {field['name']} : {type_text(field['ty'])}" for field in fields
            )
            + derived
        )
    rows = (
        f"  | {variant['name']}"
        + "".join(
            f" ({field['name']} : {type_text(field['ty'])})"
            for field in variant["fields"]
        )
        for variant in found["variants"]
    )
    return before + f"inductive {name}{params} where\n" + "\n".join(rows) + derived


class Body:
    """One function's expressions as Lean. `known` is what the file already holds."""

    def __init__(self, source: Source, module: str, known: set) -> None:
        self.source, self.module, self.known, self.bound = source, module, known, []

    def name(self, text: str) -> str:
        return (
            "default_"
            if text == "$__osprey_result_default"
            else text.replace("$", "_")
            if text[0] == "$"
            else f"{text}_"
            if text
            in (
                "from",
                "at",
                "end",
                "open",
                "show",
                "match",
                "then",
                "matches",
                "continue",
            )
            else text
        )

    def function(self, segments: list) -> str:
        name = "::".join(segments)
        if name not in self.known:
            refuse(f"{self.module}: it calls {name}; add a --! or --? line for it")
        return ".".join([segments[0], self.name(segments[1])])

    def call(self, tree: dict) -> str:
        if tree["named_arguments"]:
            refuse("named arguments")
        args = [self.expr(each) for each in tree["arguments"]] or ["()"]
        return f"({self.callee(tree['function'])} {' '.join(args)})"

    def callee(self, tree: dict) -> str:
        if tree["kind"] == "Path":
            return self.function(tree["_0"]["segments"])
        return self.expr(tree)

    def within(self, names: list, tree: dict) -> str:
        """An expression where `names` are local, and hide the module's functions of the same name."""
        self.bound.append(names)
        said = self.expr(tree)
        self.bound.pop()
        return said

    def identifier(self, name: str) -> str:
        if any(name in names for names in self.bound):
            return self.name(name)
        if f"{self.module}::{name}" in self.known:
            return self.function([self.module, name])
        if name in self.source.constructors() and name[0].isupper():
            owner, fields, _ = self.source.constructors()[name]
            return (
                f"{owner}.{name}"
                if not fields
                else refuse(f"constructor {name} as a function")
            )
        return name if name in BUILTIN else self.name(name)

    def made(self, tree: dict) -> str:
        """`Meter(peak = a, rms = b)`: fields by name, in the type's own order."""
        owner, order, record = self.source.constructors().get(tree["name"]) or refuse(
            f"constructor {tree['name']}"
        )
        given = {field["name"]: self.expr(field["value"]) for field in tree["fields"]}
        if sorted(given) != sorted(order):
            refuse(f"{tree['name']} without all its fields")
        return f"({owner}.{'mk' if record else tree['name']} {' '.join(given[name] for name in order)})"

    def binary(self, tree: dict) -> str:
        sides = self.expr(tree["left"]), self.expr(tree["right"])
        if tree["op"] in COMPARE:
            return f"({COMPARE[tree['op']].format(*sides)})"
        return (
            f"({sides[0]} {tree['op']} {sides[1]})"
            if tree["op"] in PLAIN
            else refuse(f"operator {tree['op']}")
        )

    def block(self, tree: dict) -> str:
        *lets, last = [
            *tree["statements"],
            *([{"kind": "Expr", "_0": tree["value"]}] if tree.get("value") else []),
        ]
        if (
            any(each["kind"] != "Let" or each["mutable"] for each in lets)
            or last["kind"] != "Expr"
        ):
            refuse("a block that is not lets and a value")
        said, held = "", []
        for each in lets:
            said += (
                f"let {self.name(each['name'])} := {self.within(held, each['value'])}; "
            )
            held.append(each["name"])
        return f"({said}{self.within(held, last['_0'])})"

    def text(self, tree: dict) -> str:
        parts = [
            json.dumps(each["_0"], ensure_ascii=False)
            if each["kind"] == "Text"
            else self.expr(each["_0"])
            for each in tree["_0"]
        ]
        said = parts[0]
        for part in parts[1:]:
            said = f"(textJoin {said} {part})"
        return said

    def texts(self, value: str, arms: list) -> str:
        """A match on text, one `==` after the other: Osprey's proof kernel does not work out Lean's own match on text."""
        first, *rest = arms
        if first["pattern"]["kind"] == "Wildcard":
            return self.expr(first["body"])
        if first["pattern"]["kind"] != "Literal" or not rest:
            refuse("a match on text that does not end in `_`")
        return f"(match {value} == {self.pattern(first['pattern'])} with | true => {self.expr(first['body'])} | false => {self.texts(value, rest)})"

    def expr(self, tree: dict) -> str:
        kind = tree["kind"]
        if kind == "Identifier":
            return self.identifier(tree["_0"])
        if kind == "Path":
            return self.function(tree["_0"]["segments"])
        if kind == "Integer":
            return f"({tree['_0']} : Int)"
        if kind == "Float":
            if str(tree["_0"]).startswith("-0") and float(tree["_0"]) == 0:
                refuse("-0.0, which is not 0.0")
            digits = re.fullmatch(r"(-?\d+)(?:\.(\d+))?", repr(tree["_0"])) or refuse(
                f"the number {tree['_0']}"
            )
            fraction = (digits[2] or "").rstrip("0")
            return f"(Flt.lit {int(digits[1] + fraction)} {len(fraction)})"
        if kind == "Bool":
            return "true" if tree["_0"] else "false"
        if kind == "Str":
            return json.dumps(tree["_0"], ensure_ascii=False)
        if kind == "InterpolatedStr":
            return self.text(tree)
        if kind == "List":
            return f"[{', '.join(self.expr(each) for each in tree['_0'])}]"
        if kind == "FieldAccess":
            return f"{self.expr(tree['target'])}.{tree['field']}"
        if kind == "Unary" and tree["op"] == "!":
            return f"(!{self.expr(tree['operand'])})"
        if kind == "Binary":
            return self.binary(tree)
        if kind == "Call":
            return self.call(tree)
        if kind == "TypeConstructor":
            return self.made(tree)
        if kind == "Update":
            fields = ", ".join(
                f"{field['name']} := {self.expr(field['value'])}"
                for field in tree["fields"]
            )
            return f"{{ {self.name(tree['record'])} with {fields} }}"
        if kind == "Lambda":
            names = [self.name(each["name"]) for each in tree["parameters"]] or [
                "(_ : Nothing)"
            ]
            return f"(fun {' '.join(names)} => {self.within([each['name'] for each in tree['parameters']], tree['body'])})"
        if kind == "Block":
            return self.block(tree)
        if kind == "Match" and any(
            arm["pattern"].get("_0", {})
            and arm["pattern"]["kind"] == "Literal"
            and arm["pattern"]["_0"]["kind"] == "Str"
            for arm in tree["arms"]
        ):
            return self.texts(self.expr(tree["value"]), tree["arms"])
        if kind == "Match":
            arms = " ".join(
                f"| {self.pattern(arm['pattern'])} => {self.within(bindings(arm['pattern']), arm['body'])}"
                for arm in tree["arms"]
            )
            return f"(match {self.expr(tree['value'])} with {arms})"
        refuse(f"{kind} in {self.module}")

    def pattern(self, tree: dict) -> str:
        kind = tree["kind"]
        if kind == "Wildcard":
            return "_"
        if kind == "Literal":
            return (
                self.expr(tree["_0"])
                if tree["_0"]["kind"] in ("Bool", "Str")
                else str(tree["_0"]["_0"])
            )
        if kind == "Or":
            return " | ".join(self.pattern(each) for each in tree["_0"])
        if kind == "List":
            each = [self.pattern(item) for item in tree["elements"]]
            return (
                " :: ".join([*each, self.name(tree["rest"])])
                if tree["rest"]
                else f"[{', '.join(each)}]"
            )
        rows = self.source.constructors()
        if kind == "Binding":
            return f".{tree['_0']}" if tree["_0"] in rows else self.name(tree["_0"])
        if kind == "Constructor":
            name = tree["name"].split("::")[-1]
            inner = tree["sub_patterns"] or [
                {"kind": "Binding", "_0": each} for each in tree["fields"]
            ]
            if name not in rows or len(inner) != len(rows[name][1]):
                refuse(f"the pattern {name}")
            return f".{name}" + "".join(f" {self.pattern(each)}" for each in inner)
        refuse(f"the pattern {kind}")


def bindings(tree: dict) -> list:
    """The names a pattern gives to what it matches."""
    inner = (
        tree.get("sub_patterns")
        or tree.get("elements")
        or (tree["_0"] if tree["kind"] == "Or" else [])
    )
    own = (
        [tree["_0"]]
        if tree["kind"] == "Binding"
        else []
        if tree.get("sub_patterns")
        else tree.get("fields", [])
    )
    return (
        own
        + [name for each in inner for name in bindings(each)]
        + ([tree["rest"]] if tree.get("rest") else [])
    )


def swaps(tree: dict) -> list:
    """The neighbouring answers or list items of one node that can change places and still make sense."""
    if tree.get("kind") == "Match":
        plain = [
            each["pattern"]["kind"] in ("Literal", "Wildcard")
            or (
                each["pattern"]["kind"] == "Constructor"
                and not bindings(each["pattern"])
            )
            for each in tree["arms"]
        ]
        return [
            at
            for at in range(len(plain) - 1)
            if plain[at]
            and plain[at + 1]
            and bare(tree["arms"][at]["body"]) != bare(tree["arms"][at + 1]["body"])
        ]
    items = tree["elements"] if "elements" in tree else tree["_0"]
    return [
        at
        for at in range(len(items) - 1)
        if items[at]["kind"] == items[at + 1]["kind"]
        and bare(items[at]) != bare(items[at + 1])
    ]


def bare(tree: object) -> object:
    """A node without where it stands."""
    if isinstance(tree, dict):
        return {key: bare(value) for key, value in tree.items() if key != "position"}
    return [bare(each) for each in tree] if isinstance(tree, list) else tree


def places(tree: object, found: list) -> list:
    """Every node of a body that has a wrong version, with the place of the swap when it is one. The sentence of a refusal has none: the
    theorems say that it refuses, and the tests read the sentence."""
    if isinstance(tree, dict):
        kind = tree.get("kind")
        if (
            kind in ("Bool", "Integer", "Float", "Str")
            or (kind == "Binary" and tree["op"] in WRONG)
            or (kind == "Identifier" and tree["_0"] in WRONG)
            or kind == "Unary"
        ):
            found.append((tree, None))
        if kind in ("Match", "List"):
            found.extend((tree, at) for at in swaps(tree))
        if kind == "Match":
            found.extend(
                (arm["pattern"]["_0"], None)
                for arm in tree["arms"]
                if arm["pattern"]["kind"] == "Literal"
                and arm["pattern"]["_0"]["kind"] == "Str"
            )
        if kind == "Update" or (
            kind == "Call"
            and tree["function"].get("_0") in ("filterList", "listConcat")
        ):
            found.append((tree, None))
        refusal = (
            kind == "Call"
            and tree["function"]["kind"] == "Path"
            and "::".join(tree["function"]["_0"]["segments"]) in REFUSALS
        ) or (kind == "TypeConstructor" and tree["name"] in FAULTS)
        for key, value in tree.items():
            if key not in ("doc", "position", "return_type", "ty", "pattern"):
                inner = places(value, [])
                found.extend(
                    each
                    for each in inner
                    if not (refusal and each[0].get("kind") == "Str")
                )
    elif isinstance(tree, list):
        for each in tree:
            places(each, found)
    return found


def broken(tree: dict, at: int | None) -> str:
    """Make one node wrong, and say how."""
    kind = tree["kind"]
    if at is not None:
        row, part = (
            (tree["arms"], "body")
            if kind == "Match"
            else (tree["elements"] if "elements" in tree else tree["_0"], None)
        )
        if part:
            row[at][part], row[at + 1][part] = row[at + 1][part], row[at][part]
        else:
            row[at], row[at + 1] = row[at + 1], row[at]
        return f"{'answers' if part else 'items'} {at} and {at + 1} swapped"
    if kind == "Unary":
        inner = tree["operand"]
        tree.clear()
        tree.update(inner)
        return "`!` dropped"
    if kind == "Update":
        gone = tree["fields"].pop()["name"]
        if not tree["fields"]:
            record = tree["record"]
            tree.clear()
            tree.update({"kind": "Identifier", "_0": record})
        return f"`{gone}` left as it was"
    if kind == "Call":
        name, items = tree["function"]["_0"], tree["arguments"]
        if name == "listConcat":
            items.reverse()
            return "`listConcat` the other way round"
        tree.clear()
        tree.update(items[0])
        return "`filterList` keeps everything"
    key = "op" if kind == "Binary" else "_0"
    was = tree[key]
    tree[key] = (
        (not was)
        if kind == "Bool"
        else was + 1
        if kind in ("Integer", "Float")
        else f"{was}?"
        if kind == "Str"
        else WRONG[was]
    )
    return f"`{was}` -> `{tree[key]}`"


def imported(path: pathlib.Path) -> list:
    """The text of every proof file this one imports, and of those they import."""
    near = [
        path.with_name(f"{name}.lean")
        for name in re.findall(r"^import (\w+)$", path.read_text(), re.MULTILINE)
        if name != "Osprey"
    ]
    return [text for each in near for text in [*imported(each), each.read_text()]]


def main() -> None:
    compiler, path, *rest = sys.argv[1:]
    source, lines = Source(compiler), pathlib.Path(path).read_text().split("\n")
    heads = [re.match(r"--! (\w+)::(\w+)(.*)", line) for line in lines]
    for tree in {source.files[head[1]] for head in heads if head}:
        source.body(tree)
    for line in lines:
        for word in re.findall(r"\b[A-Z]\w+", line) if line.startswith("--") else []:
            if word in source.type_files:
                source.type(word)
    bodies = {
        (head[1], head[2]): source.function(head[1], head[2]) for head in heads if head
    }
    sites = [
        (name, node)
        for name, tree in bodies.items()
        for node in places(tree.get("body", tree.get("value")), [])
    ]
    if rest[:1] == ["--mutants"]:
        print(len(sites))
        return
    if rest[:1] == ["--mutant"]:
        name, (node, at) = sites[int(rest[1])]
        where = node.get("position", {}).get("line", "")
        print(f"{'::'.join(name)} {where}: {broken(node, at)}", file=sys.stderr)
    for other in imported(pathlib.Path(path)):
        known_before.update(re.findall(r"^--[!?] (\w+::\w+)", other, re.MULTILINE))
        for each in re.findall(r"^--! type (\w+)", other, re.MULTILINE):
            type_lean(source, each, types_done)
    given = [
        re.match(r"--\? (\w+)::(\w+)(?: \((\w+)\))? : (.*)", line) for line in lines
    ]
    if any(given):
        known_before.update(f"{each[1]}::{each[2]}" for each in given if each)
    for line, head, rest_given in zip(lines, heads, given):
        kind = re.match(r"--! type (\w+)$", line)
        if kind:
            print(type_lean(source, kind[1], types_done), end="")
        elif rest_given:
            owner, name, kind_of, shape = rest_given.groups()
            over, of, holds = (
                (f" ({kind_of} : Type)", f" {kind_of}", f" {{{kind_of} : Type}}")
                if kind_of
                else ("", "", "")
            )
            print(
                f"class {owner}.Given_{name}{over} where\n  run : {shape}\nvariable [{owner}.Given_{name}{of}]"
            )
            print(
                f"def {owner}.{name}{holds} [{owner}.Given_{name}{of}] : {shape} := {owner}.Given_{name}.run"
            )
        elif head:
            tree = bodies[head[1], head[2]]
            known_before.add(f"{head[1]}::{head[2]}")
            body = Body(source, head[1], known_before)
            names = [each["name"] for each in tree.get("parameters", [])]
            written = re.findall(r"[({](\w+) :", head[3])
            if [body.name(each) for each in names] != written:
                refuse(
                    f"{head[1]}::{head[2]}: its parameters are {names}, not {written}"
                )
            shape, _, steps = head[3].partition(" within ")
            value, name = (
                body.within(names, tree.get("body", tree.get("value"))),
                f"{head[1]}.{body.name(head[2])}",
            )
            if not steps:
                print(f"def {name}{shape} :=\n  {value}")
                continue
            inner = value.replace(f"({name} ", f"({name}Loop steps_ ")
            given_to = "".join(f" {each}" for each in written)
            print(
                f"def {name}Loop (steps_ : Nat){shape} := match steps_ with\n  | 0 => stuck\n  | steps_ + 1 => {inner}"
            )
            print(f"def {name}{shape} := {name}Loop ({steps}){given_to}")
        else:
            print(line)


known_before: set = set()
types_done: set = set()
if __name__ == "__main__":
    main()
