# Incremental builds [BUILD-INCREMENTAL]

A build does only the work a change needs, by itself. Nobody passes a flag, cleans a folder or picks what to rebuild. Work on this is tracked in the [plan](../../plans/ci/builds.md).

## What a rebuild costs

| Change since the last build | Work allowed |
|---|---|
| Nothing | None: no compiler starts |
| A song, a document or a test | None of the app or the renderer |
| A source only the app reads | The app |
| A source only the renderer reads | The renderer |
| A source both read | Both, at the same time |
| A skin, launcher or model script | Copied into the app, with nothing compiled |
| One function | That function, whatever uses it if its type changed, and the link ([BUILD-INCREMENTAL-COMPILER]) |
| The compiler, host or build settings | Everything built with them |

## In this repository [BUILD-UNCHANGED]

- **Inputs come from the project.** What a program reads is the `source_roots` of its `osprey.toml`, never a second list kept by hand.
- **Content decides, not dates.** `scripts/unless-unchanged.sh` digests every input, the compiler and the settings. Checking out a branch and coming back costs nothing.
- **A failed or interrupted build is never reused.** Nor is one whose sources were edited while it ran.
- **One build at a time per program.** Anyone else who asks for the same one waits, then uses the finished result. This holds for every agent in the checkout.
- **Each program is compiled once.** Checking the whole app and then compiling it again from nothing is a defect.
- **Tests always run.** Only compiling is skipped, never a test or a check.

## In the Osprey compiler [BUILD-INCREMENTAL-COMPILER]

This repository can only skip whole programs. Rebuilding part of one is the compiler's job, asked for in [osprey#1011](https://github.com/Nimblesite/osprey/issues/1011):

- `osprey build`, `test`, `run`, `--check` and the language server share one store of finished work, on by default.
- Checked interfaces and compiled code are kept for each module, keyed by its source, the interfaces it uses, the compiler and the flags.
- A change inside a function that leaves its type alone rechecks and recompiles nothing that uses it.
- Independent modules are checked and compiled on every core.
- An incremental build gives the same bytes, errors and warnings as a clean one. A test proves it over random edits.
- **Targets for Perception Studio:** under 1 s with nothing changed, and under 5 s after an edit to one function.
