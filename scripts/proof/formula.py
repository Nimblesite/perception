"""[SYNTH-DSP-PROOFS-GENERATED] Reads a shipped formula file a second time, over any type with a scalar's operations.

usage: formula.py <file.lean> exact|shipped

`exact` prints the file with `Float`, or `Int64` in a whole-number file, standing for any such type. The only change is that name. `shipped` prints one
line for each definition that Lean closes by `rfl`: the reading at `Float` is the definition the compiler ships.
"""

import re
import sys
from pathlib import Path

HEADER = "variable {R : Type} [Ops R]"


def spaces(text: str) -> tuple[str, list[str]]:
    """Find the namespace of a formula file and the names it exports."""
    found = re.search(r"^namespace (\S+)$", text, re.MULTILINE)
    if not found:
        sys.exit("a formula file needs one namespace")
    return found[1], re.findall(r"^def (\w+)", text, re.MULTILINE)


def exact(text: str, name: str) -> str:
    """Read the file over any scalar type."""
    code = re.sub(r"/-.*?-/", "", text, flags=re.DOTALL)
    code = code.replace("open Float (", "open Exact (").replace("private def", "def")
    code = re.sub(r"\bFloat\.", "Exact.", code)
    if re.search(r"\bInt64\b", code) and re.search(r"[/%]", code):
        sys.exit(
            "a whole-number formula may not divide: the exact reading has no rounding"
        )
    code = re.sub(r"\b(Float|Int64)\b", "R", code)
    code = code.replace(f"namespace {name}\n", f"namespace Exact.{name}\n{HEADER}\n", 1)
    code = code.replace(f"end {name}", f"end Exact.{name}")
    return f"import Exact\n{code}"


def shipped(text: str, name: str, names: list[str], stem: str) -> str:
    """State that each definition at the machine's numbers is the shipped one."""
    code = re.sub(r"/-.*?-/", "", text, flags=re.DOTALL)
    number = "Int64 words" if re.search(r"\bInt64\b", code) else "Float machine"
    if number == "Int64 words" and re.search(r"\bFloat\b", code):
        sys.exit("a formula file holds whole numbers or decimals, not both")
    rows = "".join(
        f"example : @Exact.{name}.{d} {number} = {name}.{d} := rfl\n" for d in names
    )
    return f"import Formula_{stem}\nimport Shipped_{stem}\n{rows}"


def main() -> None:
    """Print the asked-for reading."""
    path = Path(sys.argv[1])
    text = path.read_text(encoding="utf-8")
    name, names = spaces(text)
    print(
        exact(text, name)
        if sys.argv[2] == "exact"
        else shipped(text, name, names, path.stem)
    )


main()
