"""[SYNTH-DSP-PROOFS] Run reflected production-source mutations in parallel against Lean.

Reads tab-separated `<theorem>\t<sed-script>\t<source-path>` lines on stdin, mutates each source
file in an isolated directory, reflects the real Osprey sources with the production reflector,
and requires Lean to reject the mutation inside the named theorem's line range.
"""

import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

MARKER = "-- INSERT PRODUCTION BODIES"
WITH_FFT_TAIL = frozenset(
    {
        "ProductionSpectral.lean.in",
        "ProductionTransform.lean.in",
        "ProductionWaveshaper.lean.in",
    }
)


def find_templates(tools: Path) -> dict[str, Path]:
    """Map every `theorem <name>` to the Production*.lean.in file that declares it."""
    mapping: dict[str, Path] = {}
    for template in sorted(tools.glob("Production*.lean.in")):
        text = template.read_text(encoding="utf-8")
        for match in re.finditer(r"^theorem ([A-Za-z0-9_]+) ", text, re.MULTILINE):
            mapping[match.group(1)] = template
    return mapping


def assemble_lean(tools: Path, template: Path, bodies: str) -> str:
    """Build the minimal valid Lean source containing reflected bodies and `template`."""
    base = (tools / "ProductionFft.lean.in").read_text(encoding="utf-8")
    idx = base.index(MARKER)
    header, tail = base[:idx], base[idx + len(MARKER) :]
    if template.name == "ProductionFft.lean.in":
        return header + bodies + tail
    text = template.read_text(encoding="utf-8")
    if template.name in WITH_FFT_TAIL:
        return f"{header}{bodies}{tail}\n{text}"
    dsp = (tools / "ProductionDsp.lean.in").read_text(encoding="utf-8")
    prefix = f"{dsp}\n" if template.name != "ProductionDsp.lean.in" else ""
    return f"{header}{bodies}\nend ProductionFft\n{prefix}{text}"


def theorem_span(source: str, theorem: str) -> tuple[int, int]:
    """1-based [start, end) line range of `theorem` in `source`."""
    lines = source.splitlines()
    start = next(
        (i + 1 for i, ln in enumerate(lines) if ln.startswith(f"theorem {theorem} ")), 0
    )
    if not start:
        raise RuntimeError(f"theorem {theorem} not found in assembled Lean source")
    end = next(
        (
            i + 1
            for i in range(start, len(lines))
            if lines[i].startswith(("theorem ", "end "))
        ),
        len(lines) + 1,
    )
    return start, end


def error_in_span(log: str, check_name: str, start: int, end: int) -> bool:
    """Return True when Lean reported an error strictly inside [start, end)."""
    pattern = re.compile(rf"{re.escape(check_name)}:(\d+):\d+: error:")
    return any(start <= int(m.group(1)) < end for m in pattern.finditer(log))


def mutate_source(work: Path, rewrite: str, target: str) -> Path | None:
    """Write the sed-rewritten copy of `target`; return None if unchanged."""
    mutant = work / "mutant.ospml"
    sed = subprocess.run(["sed", rewrite, target], capture_output=True, check=True)
    mutant.write_bytes(sed.stdout)
    return None if mutant.read_bytes() == Path(target).read_bytes() else mutant


def reflect_and_check(
    work: Path, mutant: Path, theorem: str, target: str, cfg: dict
) -> str | None:
    """Reflect mutated sources, typecheck with Lean, and verify error lies in `theorem`."""
    sources = [str(mutant) if s == target else s for s in cfg["sources"]]
    ref = subprocess.run(
        [cfg["reflector"], *sources], capture_output=True, text=True, check=True
    )
    lean_src = assemble_lean(Path(cfg["tools"]), Path(cfg["template"]), ref.stdout)
    check_file = work / "ProductionFft.lean"
    check_file.write_text(lean_src, encoding="utf-8")
    env = {**os.environ, "LEAN_PATH": cfg["lean_path"]}
    res = subprocess.run(
        [cfg["lean_bin"], f"--root={cfg['out']}", str(check_file)],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode == 0:
        return f"accepted broken production {theorem}"
    start, end = theorem_span(lean_src, theorem)
    log = f"{res.stdout}\n{res.stderr}"
    if not error_in_span(log, "ProductionFft.lean", start, end):
        return f"rejection outside {theorem} ({start}..{end}):\n{log}"
    return None


def check_one(job: tuple) -> tuple[int, str, str | None]:
    """Run one isolated mutation check and clean up its scratch folder."""
    idx, theorem, rewrite, target, cfg = job
    work = Path(cfg["out"]) / "mutants" / f"m{idx}"
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True, exist_ok=True)
    try:
        mutant = mutate_source(work, rewrite, target)
        if mutant is None:
            return idx, theorem, f"mutation did not change {target}"
        return idx, theorem, reflect_and_check(work, mutant, theorem, target, cfg)
    finally:
        shutil.rmtree(work, ignore_errors=True)


def parse_jobs(argv: list[str]) -> list[tuple] | None:
    """Read tab-separated mutant specifications from stdin into worker jobs."""
    tools, out, reflector, lean_bin, lean_path = argv[1:6]
    sources = argv[6:]
    templates = find_templates(Path(tools))
    jobs = []
    for idx, raw in enumerate(sys.stdin):
        line = raw.rstrip("\n")
        if not line:
            continue
        theorem, rewrite, target = line.split("\t", 2)
        if theorem not in templates:
            print(f"unknown theorem: {theorem}", file=sys.stderr)
            return None
        cfg = {
            "tools": tools,
            "out": out,
            "reflector": reflector,
            "lean_bin": lean_bin,
            "lean_path": lean_path,
            "sources": sources,
            "template": str(templates[theorem]),
        }
        jobs.append((idx, theorem, rewrite, target, cfg))
    return jobs


def run_all(argv: list[str]) -> int:
    """Dispatch every mutation in parallel and print deterministic verdicts."""
    jobs = parse_jobs(argv)
    if jobs is None:
        return 1
    workers = int(os.environ.get("PROOF_JOBS", max(1, os.cpu_count() or 1)))
    with ProcessPoolExecutor(max_workers=workers) as pool:
        results = list(pool.map(check_one, jobs))
    failed = False
    for _, theorem, err in results:
        if err is not None:
            print(err, file=sys.stderr)
            failed = True
        else:
            print(f"REJECT {theorem} production mutation")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(run_all(sys.argv))
