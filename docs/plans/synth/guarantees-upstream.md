# Move the `@bound` checker into Osprey [SYNTH-GUARANTEES-UPSTREAM]

Perception checks `// @bound p in lo..hi` across modules with its own checker in `src/proofs/guarantees` (267 lines of Osprey). `scripts/proof/guarantees.sh` clones ospreylang's `bounded` discipline at the pinned tag and patches it with `sed`. That breaks [REPO-SPLIT-DISTRIBUTION] (released Osprey only) [SYNTH-GUARANTEES].

Osprey already owns this work: OspreyClaude3 builds it and pings Perception with the release tag. It follows Osprey's own design, not Perception's checker:

- Plan: ospreylang `docs/plans/proofs/contracts-and-verified-code.md` [VERIFY], item 1.2, open sub-items, plus CPP.4.
- Issue: [#603](https://github.com/Nimblesite/osprey/issues/603) (`@bound` not enforced across modules); [#609](https://github.com/Nimblesite/osprey/issues/609) (Lean `min`/`max`).
- Specs: 0050 [TYPES-DISCIPLINE-BOUNDARY] and 0058 [VERIFY-DISCIPLINE].

## How Osprey's design differs from Perception's checker

| Perception's checker | Osprey's design (#603, 0050) |
|---|---|
| Reads every module in one run from standard input | The discipline runner checks one module at a time under `// osprey: types=bounded`, given its imports' signatures |
| Gets the callee's bound by looking inside the other module's source | The bound travels in the callee's export signature |
| A call whose range it cannot work out is `open`, capped by `ceiling` (129) | Unknown is an error; the caller proves the range or converts with a check that returns a `Result` |
| `sed` adds a `"Call"` case for builtins to `intervals.ospml` | Builtin result ranges ship as a #603 item, with Lean proofs (#609) |

## What Perception gives Osprey

Logic and test cases go upstream. The whole-program driver does not.

| Perception file | Where it goes in ospreylang |
|---|---|
| `builtins.ospml` | Range rules for builtin results (#603 "builtin results"): `satAdd`, `satSub`, `satMul`, `min`, `max`, `length`, `listLength`, `intDiv`, `bitAnd`, `shiftRight`; proved in Lean (#609) |
| `constants.ospml` | Module integer constants read as their values, in `bounded`'s `intervals.ospml` |
| `crossings.ospml`, `paths.ospml` | Cross-module call cases for the `bounded` suite. Qualified-name resolution comes from the signature, not this code |
| `report.ospml`: idle, unread and shadowed `@bound` lines | `bounded` diagnostics, if not already present |
| `planted/` | Mutation twins in `bounded_roundtrip` |
| 440 `@bound`s across `src/synth` and `src/osc` | Real-world corpus for the CPP.4 blanket run |
| `gathered.ospml`, `main.ospml`, the `GUARANTEES` line, `floor`, `ceiling` | Nothing; deleted. Per-project `formal_verification` figures [COVERAGE-PER-PROJECT] take the ratchet's place |

## Done when

- [ ] Ospreylang releases #603's first two items (bounds in export signatures; unknown refused across modules), plus builtin result ranges.
- [ ] Perception bumps `scripts/osprey-version` and marks `src/synth/src` and `src/osc/src` modules `// osprey: types=bounded`. `osprey --check` refuses every call that breaks a bound or cannot show its range. Calls that are `open` today get fixed in the calling code, not capped.
- [ ] Osprey fixes [#1017](https://github.com/Nimblesite/osprey/issues/1017): 0.51.2's `@osprey/bounded` refuses a marked module that calls another module of its namespace. Until then `scripts/proof/guarantees.sh` keeps Perception's checker, with the judge's source from the `v0.49.0` tag, and the same floors and ceiling.
- [ ] Perception deletes `src/proofs/guarantees`, `scripts/proof/guarantees.sh`, `make _guarantees` and its CI step, the `src/proofs/guarantees/osprey.toml` exclusion in `scripts/lint.sh`, and rewrites `docs/specs/synth/dsp.md` [SYNTH-GUARANTEES].
