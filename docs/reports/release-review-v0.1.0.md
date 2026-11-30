# Release review: v0.1.0 (`hunt` against `main`)

Adversarial review of 87 files (+3,675 / −467) before the first minor release [CI-HUNT] [DAW-OSC-SAFETY].

## Findings

None confirmed. Nothing below produced a wrong output from a concrete input.

## What was checked

- **Untrusted input: `src/osc/src/osc.ospml`.**
  - Every byte is read through `byte`, which checks bounds and the 0–255 range. Words go through `word`.
  - Text ends at a terminator within its limit and must be zero-padded inside the packet.
  - A blob is checked against the bytes left (saturating subtraction) before its padding is read.
  - A bundle element's size is at least 4, a multiple of four and inside its bundle. Bundles nest at most eight deep and hold at most 1,024 elements.
  - Floats must be finite. The whole datagram must be consumed.
  - `encode` refuses anything `decode` would refuse. KLEE hunts this parser in CI (`src/osc/hunt/packet`).
- **Untrusted input: OSC project edits (`osc_routes.ospml`).**
  - Track numbers are plain decimal from 1, so `01`, `+1`, `0` and `99999999999` are refused.
  - A send id with a slash, an empty send id and an unknown bus are refused. Ranges are the project's own checked edits.
  - All 30 refusals are asserted in `osc_edits.ospml`.
- **Untrusted input: project files (`song_files.ospml`).**
  - An empty project now needs a valid tempo and rate. This was found by the hunt: a bare JSON number had opened as a 0 bpm project.
  - `Arrangements::valid` keeps every earlier condition through `timed`.
- **Guards removed in the diff.** Each one moved rather than disappeared:
  - Every refusal string removed from `clip_inputs`, `editor_state` and `timeline_view` (missing send source, outlet and audio outlet, missing cable, non-automatable parameter, formula, lane) is still produced by the merged helpers.
  - `DynamicsMath::released` was deleted because `smoothed` with attack 0 is the same function, and nothing calls it.
- **Weakened tests.**
  - Assertion counts:

    | File | Before | After |
    | --- | --- | --- |
    | history | 146 | 154 |
    | wave | 116 | 121 |
    | hosted | 130 | 132 |
    | clip | 111 | 112 |
    | room | 170 | 177 |
    | voice | 106 | 103 |
    | grain | 172 | 165 |

  - Every dropped voice and grain assertion was traced to a table or helper that still makes it: `lettersOf`, `heldIs`, the dial-tip rows, `decodesAs`, `transpositionRefused` and `prepareRefused`.
  - No test was skipped or deleted. The coverage threshold stays at 85.4.
- **CI.**
  - The hunt job is required by the `CI` gate.
  - The elan installer moved from `master | sh` to a pinned release with a SHA-256 check.

## Not reviewed

- Website film assets (binary media).
- The Lean proof template change (`ProductionSpectral.lean.in`) beyond its CI result.
- Per-byte `listGet` cost in the OSC parser: no slow input was measured, so it is not a finding.
