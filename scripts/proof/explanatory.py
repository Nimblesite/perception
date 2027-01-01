"""[SYNTH-DSP-PROOFS-EXPLANATORY] Print the theorems marked EXPLANATORY ONLY, or fail when a note is missing."""

import re
import sys
from pathlib import Path

LABELS = ("Code:", "Mismatch:", "Cannot generate the code:", "Proof on the code:")
UNIT = re.compile(
    r"(?:/--((?:(?!-/).)*)-/\n)?^theorem (\w+)(.*?)(?=^(?:/--|theorem |def |end )|\Z)",
    re.MULTILINE | re.DOTALL,
)

units = UNIT.findall(Path(sys.argv[1]).read_text(encoding="utf-8"))
marked = {
    name: note for note, name, _ in units if note.startswith(" EXPLANATORY ONLY.")
}
faults = [
    f"{name}: missing {label}"
    for name, note in marked.items()
    for label in LABELS
    if label not in note
]
faults += [
    f"{name}: not marked EXPLANATORY ONLY, and no other theorem uses it"
    for _, name, _ in units
    if name not in marked
    and not any(
        re.search(rf"\b{name}\b", body) for _, other, body in units if other != name
    )
]
if faults or not marked:
    sys.exit("\n".join(faults) or "no explanatory theorems found")
print("\n".join(marked))
