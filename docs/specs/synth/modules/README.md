# The synth's modules [SYNTH-MODULES]

One section for every module, in the file of its family. This is the only list: the [module pages on the website](https://perceptionsynth.studio/learn/modules/) are built from it, and `make lint` fails when a module lacks a part. Modules still missing some are open in [the plan](../../../plans/synth/modules.md).

| Family | File |
|---|---|
| [Oscillators and instruments](oscillators.md) | `oscillators.md` |
| [Granular](granular.md) | `granular.md` |
| [Spectral and analysis](spectral.md) | `spectral.md` |
| [Physical models](physical.md) | `physical.md` |
| [Filters and EQ](filters.md) | `filters.md` |
| [Distortion and modulation effects](distortion.md) | `distortion.md` |
| [Reverb](reverb.md) | `reverb.md` |
| [Dynamics, mixing and mastering](dynamics.md) | `dynamics.md` |
| [Modulators, MIDI and sequencing](modulators.md) | `modulators.md` |
| [The engine](engine.md) | `engine.md` |

A section looks like this. `Card` is only for a module whose card on the website has another name.

```markdown
### Filters [SYNTH-MODULES-FILTERS]

What it does, in a sentence or two, and which choices are our own design.

- **Card:** Filter
- **Papers:** [Author Year](https://…), §4.1, eq. (4.2): what it gives; [Author Year](https://…), eq. (3): what it gives
- **Definition:** [filters.ospml](../../../../src/synth/src/filters.ospml): which function computes which equation
- **Proof:** `theoremName` in [Filters.lean](../../../../src/proofs/synth/exact/Filters.lean): what it says, and what it leaves out
- **Test:** [filter_journeys.ospml](../../../../src/synth/tests/filter_journeys.ospml)
```

- **The ID** is `SYNTH-MODULES-` and the module's name in capitals. The module's own doc comment, the comment right above each theorem, and the test's name cite it. The website never shows it.
- **Papers** are also linked from the module's doc comment. An equation number is written only by someone who has read it in the paper. Without one, write `none, our own design` and a reason.
- **A theorem** is in `src/proofs/synth/exact`, `src/proofs/osprey` or `src/proofs/ir` and has to be about code the module runs ([SYNTH-DSP-PROOFS-RULES](../dsp.md#what-counts-as-a-proof-synth-dsp-proofs-rules)).
- **A test** counts when a linked file calls the module, or a module that calls it directly.
- **A formula** that no program runs is refused.

## Generated models [CONV-OSPREY]

Files that start with `@generated` come from a [typeDiagram](https://typediagram.dev/docs/language-reference.html) schema (`.td`) through `scripts/make/osprey-schema.mjs`. Edit the schema and generate again; never edit the file.
