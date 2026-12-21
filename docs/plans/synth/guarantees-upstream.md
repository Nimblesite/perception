# Move the `@bound` checker into Osprey [SYNTH-GUARANTEES-UPSTREAM]

Perception enforces `// @bound p in lo..hi` across modules with its own checker in `src/proofs/guarantees` (267 lines of Osprey). `scripts/proof/guarantees.sh` clones ospreylang's `src/osprey/examples/disciplines/bounded` at the pinned tag and patches `intervals.ospml` with `sed`. That breaks [REPO-SPLIT-DISTRIBUTION] (released Osprey only). The checker belongs in ospreylang [SYNTH-GUARANTEES].

## What Osprey takes in

| Perception module | Adds to stock `bounded` |
|---|---|
| `gathered.ospml` | Reads many modules in one run, as one JSON line per module (`path`, `source`, `ast`) |
| `crossings.ospml` | Checks calls into another module's `@bound` parameters: proved, open or broken |
| `builtins.ospml` | Interval rules for `satAdd`, `satSub`, `satMul`, `min`, `max`, `length`, `listLength`, `intDiv`, `bitAnd` and `shiftRight`, wired into `Intervals` through a `"Call"` case |
| `constants.ospml` | Replaces module integer constants with their values before judging |
| `paths.ospml` | Reads qualified names such as `Ranges::within` |
| `report.ospml` | Writes `GUARANTEES promises= finite= crossings= open= broken=`, and flags `@bound` lines that are not read, refer to no parameter, or whose name is bound again |
| `planted/` | Bad calls with a pinned verdict, so the checker is shown able to fail |

## Done when

- [ ] Ospreylang's `bounded` checker judges many modules and calls between them, and the interval rules for the builtins are proved in Lean like the rest of its arithmetic.
- [ ] A released compiler or registry package runs it on a project, e.g. `osprey --check --bounds <project>`, printing the `GUARANTEES` line.
- [ ] The planted cases move into ospreylang's tests.
- [ ] Perception bumps `scripts/osprey-version` and deletes the `.ospml` files, `osprey.toml` and `planted/` from `src/proofs/guarantees`, along with the clone and `sed` in `scripts/proof/guarantees.sh`. Only the `floor` and `ceiling` ratchets stay, under `scripts/proof/`.
