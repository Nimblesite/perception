#!/usr/bin/env python3
"""[BUILD-INCREMENTAL] Compile and run only the Studio journeys whose names hold one of the given phrases.

Usage: OSPREY_BIN=<osprey> scripts/studio-journey.py PHRASE...

It writes a small test project under target/journeys that reads this checkout's own sources, with only the helpers and
test files those journeys use: the compiler checks every line it is given, used or not (Nimblesite/osprey#1011).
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


def words(text):
    """Every name in the text, leaving out whole-line comments."""
    return set(re.findall(r"\w+", re.sub(r"(?m)^\s*//.*$", "", text)))


def defines(statement):
    """The names a top-level statement gives the others: a function's own, or a type's and its constructors'."""
    if re.match(r"(?:export )?(?:type|effect)\b", statement):
        return words(statement)
    name = re.match(r"(?:export )?(\w+)[^\n]*=(?!=)", statement)
    return {name[1]} if name else set()


def needed(main_text, chosen):
    """The parts of main.ospml the chosen journeys use, and the other test files they use."""
    parts = statements(main_text)
    files = {
        path: path.read_text()
        for path in sorted(SUITE.glob("*.osp*"))
        if path.name != "main.ospml"
    }
    gives = {part: defines(part) for part in parts if not DECLARES.match(part)} | {
        path: set().union(*map(defines, statements(text)))
        for path, text in files.items()
    }
    kept = {part for part in parts if part in chosen or part.startswith("import ")}
    wanted = set().union(*map(words, kept))
    while more := {
        one for one, names in gives.items() if one not in kept and names & wanted
    }:
        kept |= more
        wanted |= set().union(*(words(files.get(one, one)) for one in more))
    return [part for part in parts if part in kept], [p for p in files if p in kept]


def main():
    phrases = [phrase.strip().lower() for phrase in sys.argv[1:] if phrase.strip()]
    if not phrases:
        sys.exit(__doc__)
    main_text = (SUITE / "main.ospml").read_text()
    declared = {
        part: match[1]
        for part in statements(main_text)
        if (match := DECLARES.match(part))
        and any(phrase in match[1].lower() for phrase in phrases)
    }
    chosen = list(declared.values())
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
    kept, files = needed(main_text, declared)
    (project / "main.ospml").write_text("\n".join(kept) + "\n")
    others = [f'"{path}"' for path in files]
    print(f"with {len(files)} other test files", flush=True)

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
