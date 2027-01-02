// [SYNTH-MODULES] The module check accepts a module with all its parts, and names whatever one lacks.
import assert from 'node:assert/strict'
import { test } from 'node:test'
import { exercised, functions, unused } from './module-code.mjs'
import { lacks, planned, problems, runner, sections } from './module-specs.mjs'

const SOURCE = 'src/synth/src/filters.ospml'
const PROOF = 'src/proofs/synth/exact/Filters.lean'
const spec = `# Filters and EQ [SYNTH-MODULES-FAMILY]

### Filters [SYNTH-MODULES-FILTERS]

A \`state-variable\` filter, after [Smith](https://a.org/s).

- **Card:** Filter
- **Papers:** [Zavalishin 2020](https://a.org/z_(2).pdf), §4.1, eq. (4.2): the circuit; [Smith](https://a.org/s): its poles.
- **Definition:** [filters.ospml](../../../../src/synth/src/filters.ospml): \`run\` is eq. (4.2)
- **Proof:** \`circuitSolved\` and \`stable\` in [Filters.lean](../../../../${PROOF}): it solves \`eq\`
- **Test:** [filters.ospml](../../../../src/synth/tests/filters.ospml)
`.replace('z_(2).pdf', 'z.pdf')
const tree = {
  [SOURCE]: '(** Other. *)\nmodule Other\n\n(** A filter [SYNTH-MODULES-FILTERS].\n\n    Source: [Z](https://a.org/z.pdf), [S](https://a.org/s). *)\nmodule Filters\n',
  [PROOF]: '/-- Solves it [SYNTH-MODULES-FILTERS]. -/\ntheorem circuitSolved : x := y\n\n/-- Stays [SYNTH-MODULES-FILTERS]. -/\ntheorem stable : x := y\n/-- Says nothing. -/\ntheorem uncited : x := y\n',
  'src/synth/tests/filters.ospml': 'expect (Filters::run 1.0, 1.0)',
}
const world = (edit = {}) => {
  const files = { ...tree, ...edit.files }
  return {
    sources: new Map([['Filters', SOURCE]]), specs: [['docs/specs/synth/modules/filters.md', edit.spec ?? spec]], plan: '| ✅ | Filters | ✅ |', limit: 0,
    tests: 'test ("[SYNTH-MODULES-FILTERS] sweeps", \\() => x)', read: (path) => files[path], runs: () => true, calls: (text, module) => text.includes(`${module}::`), ...edit,
  }
}

test('a section gives the website its description, card and papers', () => {
  const [found] = sections(spec, 'f.md')
  assert.deepEqual([found.module, found.family, found.card, found.about], ['Filters', 'Filters and EQ', 'Filter', 'A state-variable filter, after Smith.'])
  assert.deepEqual(found.papers, [
    { label: 'Zavalishin 2020', url: 'https://a.org/z.pdf', note: '§4.1, eq. (4.2): the circuit' },
    { label: 'Smith', url: 'https://a.org/s', note: 'its poles' },
  ])
  assert.deepEqual([...planned('| Done | Module |\n|---|---|\n| ☐ | A | x |\n| ✅ | B | x |')], [['A', false], ['B', true]])
})

test('a module with every part passes, and our own design needs no paper', () => {
  assert.deepEqual(problems(world()), [])
  const own = spec.replace(/Papers:\*\* .*/, 'Papers:** none, our own design')
  assert.deepEqual(lacks(sections(own, 'docs/specs/synth/modules/filters.md')[0], SOURCE, (path) => tree[path], () => true, () => true), [])
  for (const other of ['src/proofs/ir/EmittedFilters.lean', 'src/proofs/osprey/Filters.lean']) {
    assert.deepEqual(problems(world({ spec: spec.replaceAll(PROOF, other), files: { [other]: tree[PROOF] } })), [])
  }
})

test('each missing part is named', () => {
  for (const [edit, why] of [
    [{ spec: spec.replace('### Filters [SYNTH-MODULES-FILTERS]', '### Filters [SYNTH-DSP]') }, /its ID must be SYNTH-MODULES-FILTERS/],
    [{ spec: spec.replace(/A `state.*/, '') }, /no description/],
    ...['Papers', 'Definition', 'Proof', 'Test'].map((part) => [{ spec: spec.replace(new RegExp(`- \\*\\*${part}:.*\n`), '') }, new RegExp(`no ${part}`)]),
    [{ spec: spec.replace(/Papers:\*\* .*/, 'Papers:** somebody, 1950') }, /no paper, and it does not say/],
    [{ spec: spec.replace('](https://a.org/z.pdf)', '](https://a.org/other.pdf)') }, /doc comment does not link https:\/\/a\.org\/other\.pdf/],
    [{ spec: spec.replace('src/filters.ospml): `run`', 'src/gates.ospml): `run`') }, /its Definition does not link/],
    [{ spec: spec.replace('`stable`', '`uncited`') }, /no theorem uncited whose comment cites/],
    [{ spec: spec.replace('`stable`', '`invented`') }, /no theorem invented/],
    [{ spec: spec.replace('`circuitSolved` and `stable`', 'theorems') }, /its Proof names no theorem/],
    [{ spec: spec.replaceAll(PROOF, 'src/proofs/synth/Explanatory.lean'), files: { 'src/proofs/synth/Explanatory.lean': tree[PROOF] } }, /no theorem circuitSolved/],
    [{ files: { 'src/synth/tests/filters.ospml': undefined } }, /its Test links no file/],
    [{ files: { 'src/synth/tests/filters.ospml': 'expect (Gates::run 1.0, 1.0)' } }, /no file its Test links calls Filters::/],
    [{ runs: (_, path, name) => path === PROOF && name !== 'stable' }, /theorem stable is not about any code it runs/],
    [{ idle: ['Waves::ghost'] }, /Waves::ghost is a formula no program runs/],
    [{ files: { [SOURCE]: tree[SOURCE].replace('A filter [SYNTH-MODULES-FILTERS]', 'A filter') } }, /its doc comment does not cite/],
    // The ID must be in this module's own comment, not in its neighbour's.
    [{ files: { [SOURCE]: tree[SOURCE].replace('A filter [SYNTH-MODULES-FILTERS]', 'A filter').replace('Other.', 'Other [SYNTH-MODULES-FILTERS].') } }, /its doc comment does not cite/],
    [{ tests: '// [SYNTH-MODULES-FILTERS]\ntest ("sweeps", \\() => x)' }, /no test's name cites/],
    [{ specs: [] }, /Filters has no section/],
    [{ plan: '' , specs: [] }, /Filters has no section/],
    [{ plan: '| ☐ | Filters | ✅ |' }, /1 modules are open and scripts\/modules-open allows 0/],
    [{ limit: 2 }, /lower scripts\/modules-open from 2/],
    [{ plan: '| ✅ | Filters |\n| ☐ | Ghosts | x |' }, /Ghosts has a row in the plan and no module/],
    [{ spec: spec + spec }, /Filters has two sections/],
    [{ spec: spec + spec.replaceAll('Filters', 'Ghosts') }, /Ghosts has a section and no module/],
  ]) assert.match(problems(world(edit)).join('\n'), why, String(why))
  assert.deepEqual(problems(world({ plan: '| ☐ | Filters | ✅ |', limit: 1, specs: [] })), [])
})

// Filters runs Waves::saw through Steps::go, and the formula wrap inside saw. Nothing but a comment and a string mention Waves::ghost.
const code = [
  'module Filters\n    // Waves::ghost\n    export run x = Steps::go x\n    export idle x = "Waves::ghost"\n',
  'module Steps\n    export go x = near x\n    near x = Waves::saw x\n    export other x = Waves::pulse x\n',
].flatMap(functions)
const formulas = new Map([['Waves::saw', 'saw x := wrap x'], ['Waves::wrap', 'wrap x := x'], ['Waves::pulse', 'pulse x := x'], ['Waves::ghost', 'ghost x := x']])
const proofs = {
  'src/proofs/synth/exact/Waves.lean': 'namespace Exact.synth.Waves\ntheorem wraps (x : R) : wrap x = x := by rfl\ntheorem pulses (x : R) : pulse x = x := by rw [wrap]\nend Exact\n',
  'src/proofs/osprey/Filters.lean': '--! Filters::run (x : Int) : Int\ntheorem runs (x : Int) : Filters.run x = x := by rfl\ntheorem vague : 1 = 1 := by exact Filters.run\n',
  'src/proofs/osprey/Steps.lean': 'theorem stated (x : Int) : Steps.go x = x := by rfl\n',
}
const hex = (name) => `_${name.length}x${Buffer.from(name).toString('hex')}`
const runs = runner({ code, formulas, read: (path) => proofs[path], checks: `verify_ir_function '${hex('Steps')}${hex('go')}' go EmittedGo 's/a/b/' every every` })

test('a theorem counts only for a module that runs the code it is about', () => {
  for (const [module, path, theorem, counts, why] of [
    ['Filters', 'src/proofs/synth/exact/Waves.lean', 'wraps', true, 'a formula reached through another module and another formula'],
    ['Filters', 'src/proofs/synth/exact/Waves.lean', 'pulses', false, 'a formula of a function it never calls, named again only in the proof'],
    ['Steps', 'src/proofs/synth/exact/Waves.lean', 'pulses', true, 'its own function runs it'],
    ['Waves', 'src/proofs/synth/exact/Waves.lean', 'pulses', true, 'the formula file itself'],
    ['Filters', 'src/proofs/osprey/Filters.lean', 'runs', true, 'its own translated function'],
    ['Filters', 'src/proofs/osprey/Filters.lean', 'vague', false, 'a statement that names no function'],
    ['Steps', 'src/proofs/osprey/Steps.lean', 'stated', false, 'a function the file does not take from the source'],
    ['Filters', 'src/proofs/ir/EmittedGo.lean', 'every', true, 'a compiled function it calls'],
    ['Steps', 'src/proofs/ir/EmittedGo.lean', 'every', true, 'its own compiled function'],
    ['Waves', 'src/proofs/ir/EmittedGo.lean', 'every', false, 'a compiled function it never calls'],
    ['Steps', 'src/proofs/ir/EmittedOther.lean', 'every', false, 'a proof no compiled code is checked against'],
  ]) assert.equal(runs(module, path, theorem), counts, why)
})

test('a test exercises the modules it calls and the ones those call directly', () => {
  const calls = exercised(code, formulas)
  assert.deepEqual(['Filters', 'Steps', 'Waves'].map((module) => calls('expect (synth::Filters::run 1, 1)', module)), [true, true, false])
  assert.equal(calls('// Filters::run', 'Filters'), false)
})

test('a formula only a comment mentions is idle, and one an interpolated text prints is not', () => {
  const programs = ['run x = Waves::saw x // Waves::ghost', 'say x = "${Waves::pulse x}"']
  assert.deepEqual(unused(programs, formulas), ['Waves::ghost'])
})
