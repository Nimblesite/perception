# src/studio/hunt: crash search on the bytes Studio reads

[Perception Studio](../README.md) reads bytes it does not control: song project files, the VST3 worker's replies and OSC
packets from the network. A crash or out-of-bounds read there is a security hole. These drivers let
[`osprey hunt`](https://www.ospreylang.dev/docs/hunt/) (KLEE symbolic execution) treat that input as unknown and follow
every path the parser takes, looking for crashes, aborts and bad reads.

Each folder is one driver: a small program that feeds symbolic standard input to one parser, both whole and spliced into
an otherwise valid input, so the search gets past the first check.

| Driver | Feeds | To |
| --- | --- | --- |
| `project/` | A song project: whole, and as its tempo, meter, decay and pitch | `SongFiles::decode` |
| `plugin/` | The worker's class inventory, folder inventory and descriptor | `PluginDocuments` |
| `osc/` | An OSC datagram routed to OSC in modules | `OscRoutes::received` |

Every path must end in a value or a typed refusal (from `project/main.ospml`):

```osprey
verdict outcome = match outcome
    Error why => "refused: ${why}"
    Success song => "opened ${song.title} with ${length song.tracks} tracks"
```

A finding is fixed test-first. The first run found that a bare JSON number opened as an untitled project at 0 bpm; that
input is now `emptyProjectJourney` in [test/history.ospml](../test/history.ospml).

The same kind of drivers live in `src/synth/hunt` (WAV files, worker replies, and the shared `stdin.ospml`) and
`src/osc/hunt/packet`.

**Run:** `make _perception-hunt` (needs `brew install klee`); reports land in `target/hunt/<driver>/`. Local only, not in
CI. A clean hunt is not a proof: for claims that hold on every input, see [src/proofs](../../proofs/README.md).
**Spec:** [CI-HUNT](../../../docs/specs/ci/ci.md#hunt-ci-hunt)
