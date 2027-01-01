// [SYNTH-MODULES] The module check accepts a module with all its parts, and names whatever one lacks.
import assert from 'node:assert/strict'
import { test } from 'node:test'
import { lacks, planned, problems, sections } from './module-specs.mjs'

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
  'src/synth/tests/filters.ospml': '',
}
const world = (edit = {}) => {
  const files = { ...tree, ...edit.files }
  return {
    sources: new Map([['Filters', SOURCE]]), specs: [['docs/specs/synth/modules/filters.md', edit.spec ?? spec]], plan: '| ✅ | Filters | ✅ |', limit: 0,
    tests: 'test ("[SYNTH-MODULES-FILTERS] sweeps", \\() => x)', read: (path) => files[path], ...edit,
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
  assert.deepEqual(lacks(sections(own, 'docs/specs/synth/modules/filters.md')[0], SOURCE, (path) => tree[path]), [])
  const irProof = 'src/proofs/ir/EmittedFilters.lean'
  assert.deepEqual(problems(world({ spec: spec.replaceAll(PROOF, irProof), files: { [irProof]: tree[PROOF] } })), [])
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
