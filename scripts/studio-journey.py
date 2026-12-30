#!/usr/bin/env python3
"""[BUILD-INCREMENTAL] Compile and run only the Studio journeys whose names hold one of the given phrases.

Usage: OSPREY_BIN=<osprey> scripts/studio-journey.py PHRASE...

It writes a small test project under target/journeys that reads this checkout's own sources, so nothing is copied.
A phrase that matches no journey is an error: `osprey test --filter` runs nothing and passes (Nimblesite/osprey#1012).
"""

import os
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SUITE = REPO / "src/studio/test"
DECLARES = re.compile(r"\s*(?:journeyTest|hostedTest|test) \(\"((?:[^\"\\]|\\.)*)\"")


def statements(text):
    """The file's top-level statements, each with the indented lines below it."""
    return re.split(r"\n(?=[^\s)\]}])", text)


def main():
    phrases = [phrase.strip().lower() for phrase in sys.argv[1:] if phrase.strip()]
    if not phrases:
        sys.exit(__doc__)
    kept, chosen = [], []
    for statement in statements((SUITE / "main.ospml").read_text()):
        declared = DECLARES.match(statement)
        if declared and not any(phrase in declared[1].lower() for phrase in phrases):
            continue
        if declared:
            chosen.append(declared[1])
        kept.append(statement)
    for phrase in phrases:
        if not any(phrase in name.lower() for name in chosen):
            sys.exit(
                f'no journey in src/studio/test/main.ospml has a name with "{phrase}"'
            )
    print("\n".join(f"running: {name}" for name in chosen), flush=True)
    project = (
        REPO
        / "target/journeys"
        / re.sub(r"[^a-z0-9]+", "-", " ".join(phrases)).strip("-")[:60]
    )
    project.mkdir(parents=True, exist_ok=True)
    (project / "main.ospml").write_text("\n".join(kept))
    others = [
        f'"{path}"'
        for path in sorted(SUITE.glob("*.osp*"))
        if path.name != "main.ospml"
    ]

    def root(match):
        path = match[1]
        return (
            ", ".join(['"main.ospml"', *others])
            if path == "../test"
            else f'"{(SUITE / path).resolve()}"'
        )

    settings = re.sub(
        r"^source_roots = .*$",
        lambda line: re.sub(r'"([^"]+)"', root, line[0]),
        (SUITE / "osprey.toml").read_text(),
        flags=re.MULTILINE,
    )
    (project / "osprey.toml").write_text(settings)
    sys.exit(
        subprocess.run(
            [os.environ["OSPREY_BIN"], "test", str(project)], cwd=REPO, check=False
        ).returncode
    )


main()
