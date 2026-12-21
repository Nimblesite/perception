# @osprey/synth: the sound engine

Every sound Perception makes comes from this package: oscillators, filters, grains, physical models, spectral
processors, dynamics, the patch graph that wires them together and the renderer that turns a graph into samples. It has
no UI, no audio device and no I/O, so any host can use it.

**Used by:** [Perception Studio](../studio/README.md), which renders every track with it, and
[Light Orchestra](../osprey/examples/pocket_orchestra/README.md). [src/proofs](../proofs/README.md) proves its math.

A sine wired to an output, rendered offline (from [the IR proofs' driver](../proofs/ir/drive/drive.ospml)):

```osprey
graph = synth::Graph(nodes = [Components::sine (1, 440.0), Components::output 2], cables = [synth::Cable(source = 1, outlet = 0, destination = 2, inlet = 0)], modulations = [])
snapshot = Parameters::initial graph
edits = [synth::ParameterChange(node = 1, key = "frequency", value = 220.0, revision = 0, samplePosition = 3)]
match Graphs::prepare graph
    synth::Valid plan => match Renderer::start graph
        Success audio => print "${Renderer::automated (plan, 48000.0, snapshot, audio, 8, edits)}"
        Error _ => print "no start"
    synth::Invalid _ => print "no plan"
```

## Layout

| Path | Holds |
| --- | --- |
| `src/` | The modules |
| `*.td` | [typeDiagram](https://typediagram.dev/docs/language-reference.html) models; the matching `src/*.ospml` models are generated from them |
| `tests/` | Package journeys (`make test`) |
| `hunt/` | KLEE drivers for WAV files and VST3 worker replies, run like [Studio's](../studio/hunt/README.md) |

Regenerate a model:

```sh
node scripts/make/osprey-schema.mjs /path/to/typediagram/dist src/synth/patch.td src/synth/src/model.ospml synth
```

## Specs

| Spec | Covers |
| --- | --- |
| [Graph, signals and rendering](../../docs/specs/synth/graph.md) | Components, ports, channels, the reference API, block rendering |
| [DSP](../../docs/specs/synth/dsp.md) | DSP quality, proofs, range guarantees, spectral processing, formula melodies |
| [Grains and advanced synthesis](../../docs/specs/synth/advanced.md) | Grain engine, scheduling, WAV import, physical, spectral and neural families |
| [VST3 hosting](../../docs/specs/synth/vst-hosting.md) | The VST3 worker, MIDI oscillators, hosted graphs |
| [Research](../../docs/specs/synth/research.md) | Papers and the experiments they back |
