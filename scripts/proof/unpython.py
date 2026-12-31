"""[SYNTH-DSP-PROOFS-MUTANTS] Reads a formula printed as Python by `#python` (src/proofs/synth/exact/Attack.lean) back into Lean.

usage: unpython.py <file.py> <namespace>

Mutant Kit changes the Python; this gives the same change in Lean. Anything a formula cannot say is an error, so such
a mutant does not build and never counts as caught.
"""

import ast
import sys
from pathlib import Path

BINARY = {ast.Add: "+", ast.Sub: "-", ast.Mult: "*", ast.Div: "/", ast.Pow: "^"}
COMPARE = {
    ast.Lt: "<",
    ast.LtE: "≤",
    ast.Gt: ">",
    ast.GtE: "≥",
    ast.Eq: "==",
    ast.NotEq: "!=",
}
JOIN = {ast.And: "∧", ast.Or: "∨"}
TYPES = {"float": "R", "bool": "Bool"}


def literal(value: object) -> str:
    """Write a number or a truth value."""
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int | float):
        return repr(value)
    raise SyntaxError(f"not a formula's literal: {value!r}")


def term(node: ast.expr) -> str:
    """Write one expression."""
    match node:
        case ast.BinOp(left, op, right) if type(op) in BINARY:
            return f"({term(left)} {BINARY[type(op)]} {term(right)})"
        case ast.UnaryOp(ast.USub(), operand):
            return f"(-{term(operand)})"
        case ast.UnaryOp(ast.Not(), operand):
            return f"(¬{term(operand)})"
        case ast.Compare(left, [op], [right]) if type(op) in COMPARE:
            return f"({term(left)} {COMPARE[type(op)]} {term(right)})"
        case ast.BoolOp(op, values):
            return "(" + f" {JOIN[type(op)]} ".join(map(term, values)) + ")"
        case ast.IfExp(test, body, orelse):
            return f"(if {term(test)} then {term(body)} else {term(orelse)})"
        case ast.Call(ast.Name(name), args, []):
            return "(" + " ".join([name, *map(term, args)]) + ")" if args else name
        case ast.Name(name):
            return name
        case ast.Constant(value):
            return literal(value)
    raise SyntaxError(f"not a formula: {ast.unparse(node)}")


def formula(node: ast.FunctionDef) -> str:
    """Write one definition."""
    given = " ".join(
        f"({a.arg} : {TYPES[ast.unparse(a.annotation)]})"
        for a in node.args.args
        if a.annotation
    )
    rows = [
        f"def {node.name} {given} : {TYPES[ast.unparse(node.returns or ast.Constant(None))]} :="
    ]
    for row in node.body:
        match row:
            case ast.Assign([ast.Name(name)], value):
                rows.append(f"  let {name} := {term(value)}")
            case ast.Return(ast.expr() as value):
                rows.append(f"  {term(value)}")
            case _:
                raise SyntaxError(f"not a formula: {ast.unparse(row)}")
    return "\n".join(rows)


def main() -> None:
    """Print the Lean file."""
    tree = ast.parse(Path(sys.argv[1]).read_text(encoding="utf-8"))
    space = f"Exact.{sys.argv[2]}"
    opened = "open Exact (sqrt exp log sin cos tan floor ceil abs log2 log10 atan2)"
    print(f"import Exact\n{opened}\nnamespace {space}\nvariable {{R : Type}} [Ops R]")
    print(
        "\n".join(
            formula(node) for node in tree.body if isinstance(node, ast.FunctionDef)
        )
    )
    print(f"end {space}")


main()
