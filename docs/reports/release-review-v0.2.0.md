# Release review: v0.2.0 (`v0.1.0..d8aaf90`)

This is an adversarial review of all 192 changed files (+5,986 / −1,648) in the modulators release, PR #5 [DAW-MODULATORS] [ORCHESTRA-PLAN-ENSEMBLE].

## Findings

1. **Regression, fixed in v0.2.1: the Track patch and Bus routing tab icons were redrawn wrong** (`src/studio/src/header_view.ospml`).
   - **Where it came from:** a duplication fold added a `dots` helper that put every disc at the icon's middle height and took a fixed radius that wasn't scaled by `u`.
   - **Patch-cable icon:** its plugs lost their ±4u offsets, so they no longer met the cable's ends. Their radius became 2.4 rather than 2.4·u.
   - **Faders icon:** two of its three rails were dropped, and its knobs lost their +2u, −3u and +3u heights. Their radius became 2.6 rather than 2.6·u.
   - **Fix:** the design's shapes are restored. `header_icons.ospml` pins every stroke and disc of both icons at the song window's scale and the patch window's.
2. **Dead code in the release: `PartialBanks::block` and `SpectralStreams::block`.**
   - Only the uncommitted block renderer calls them.
   - `SpectralStreams::block` reads a missing input sample as 0.0.
   - They aren't reachable from v0.2.0, so this isn't a regression. They should be removed, or start being called, when the block renderer lands.

## What was checked

- **Configuration guards (64 call sites).** A script expanded every `Ranges::within`, `Ranges::audioRate` and `Outcomes::requiring` back to its original comparison and `match`. Every site is identical to v0.1.0: inclusive bounds, the same faults and the same messages. NaN is still refused.
- **Removed error paths.**
  - The `ModalBanks` mismatch errors are unreachable because `next` checks the lengths first.
  - `PartialBanks.fixed` is behind the bank-length guard in `withCoefficients`, and its active-partial count, `ceil count`, equals the old `index < count`.
  - The rewrites of `Sequences` (`take`, `drop`, `chunks`, `combined`, `mapIndexed`) keep the same results for negative, oversized and empty inputs.
- **FFT proofs.** `18c3c2a` removed the bodies that the synthesis proofs reflect. They were restored in `ab748b0`, and the proofs pass in CI.
- **New modulation code.**
  - `Graphs::modulate` and `Modulations::checked` refuse each of these with a typed fault: a missing node, a non-control outlet, an undeclared or non-automatable parameter, a non-finite depth, a repeated modulation and a cycle through modulation.
  - Values are clamped to the parameter's range.
- **Project files.** `modulations` is optional: a missing key reads as an empty list, so v0.1.0 projects open. All committed tracks lack the key and pass "every example song opens".
- **Untrusted input: Light Orchestra.**
  - `Server.swift`, `Audio.swift` and the other Swift host files are byte-identical to ospreylang `v0.35.0`.
  - HTTP requests are capped at 8 KiB, with a 4 KiB body and a single content length. Diagnostics need the origin and the token.
  - WebSocket frames are text of at most 4 KiB with the `orchestra.v1` subprotocol and the right origin, and a peer must join within 5 s. There are at most 16 peers and 16 HTTP connections.
  - Numbers are checked finite, non-boolean and integral.
  - `audio_ring.c` is a correct single-producer, single-consumer ring: acquire and release on positions, and writes clamped to free space. It changed only in formatting, and it is raced under ASan and UBSan in CI.
- **Behaviour changes that were intended.**
  - The lane scrollbar now shows when the lanes scroll. v0.1.0 showed it only when they didn't, which is inverted against [DAW-LAYOUT-FIXED-SCALE].
  - The sample inspector shows the full path (`76a3cfc`, pinned by `installedSampleJourney`).
- **Weakened tests.**
  - Every test name in the v0.1.0-era main canary still runs: all 108 synth tests (112 now) and all 43 Studio tests (49 now).
  - Doctests went from 653 to 675.
  - `scripts/coverage-thresholds.json` and the coverage gate are unchanged.
- **CI.** Lint became its own job, Light Orchestra joined the required jobs, and no gate, timeout or `if:` was loosened.

## Not reviewed

The prose of `README.md`, `docs/` and `.agents/skills` was skimmed, not proofread.
