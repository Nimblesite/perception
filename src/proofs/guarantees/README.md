# src/proofs/guarantees: compile-time range checks on integer arguments

[src/synth](../../synth/README.md) and `src/osc` index arrays and size buffers with integers. A function states the
range it accepts:

```osprey
// @bound channelCount in 0..9223372036854775807
export initial (channelCount, c: GateConfig) = ...
```

This folder is the checker that proves, before anything runs, that every call passes a value inside that range, within a
module and between modules. An index out of range cannot reach the function. ↑ [All proofs](../README.md)

The checker is ospreylang's [`bounded` discipline](https://www.ospreylang.dev/docs/guarantees/), whose interval
arithmetic is proved in Lean. [scripts/proof/guarantees.sh](../../../scripts/proof/guarantees.sh) fetches it and
builds it with these modules, which add what synth needs: calls across modules (`crossings.ospml`), saturating
builtins such as `satAdd` (`builtins.ospml`) and named constants (`constants.ospml`).

```text
src/synth/src/waveguides.ospml:45: open: `initial` passes `` (FieldAccess) as `capacity` to `DelayLines::prepare`, promised [2, 1920000]
GUARANTEES promises=440 finite=110 crossings=294 open=129 broken=0
```

`broken` must be 0. An `open` call is one the checker cannot bound, so it is **not proved** and keeps its runtime
check. Three files stop the checker from going soft:

- `floor`: the counts of promises and proved calls may only rise
- `ceiling`: open calls may only fall, toward zero
- `planted/`: bad calls the checker must refuse; its verdict on them is pinned

**Run:** `make _guarantees` (needs jq). Runs in CI.
**Spec:** [SYNTH-GUARANTEES](../../../docs/specs/synth/dsp.md#compile-time-integer-range-guarantees-synth-guarantees)
· Siblings: [DSP proofs](../synth/README.md) · [emitted IR](../ir/README.md)
