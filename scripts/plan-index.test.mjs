// [PLAN-INDEX-GRAPH] The plan index and GitHub's open issues are compared in both directions, tier by tier.
import assert from 'node:assert/strict'
import { test } from 'node:test'
import { constellations, drift } from './plan-index.mjs'

const issues = [{ number: 7, priority: 'showstopper' }, { number: 8, priority: 'high' }, { number: 70, priority: 'normal' }]
const row = (number) => `| [#${number}](https://github.com/o/r/issues/${number}) | why, unlike #99 |`
const index = (...tiers) => tiers.map(([name, ...numbers]) => [`## ${name} [ID]`, ...numbers.map(row)].join('\n')).join('\n')

test('an index with every open issue once, under its own priority, agrees', () => {
  assert.deepEqual(drift(issues, index(['Showstopper', 7], ['Critical'], ['High', 8], ['Normal', 70])), [])
  assert.deepEqual(drift([], 'See #7 and [#8](x).'), [])
})

test('each disagreement is named', () => {
  const cases = [
    [index(['Showstopper', 7], ['High', 8]), ['#70 is open and has no row']],
    [index(['Showstopper', 7], ['High', 8], ['Normal', 70, 9]), ['#9 has a row and is not open']],
    [index(['Critical', 7], ['High', 8], ['Normal', 70]), ['#7 is listed as critical and labelled showstopper']],
    [index(['Showstopper', 7], ['High', 8], ['Plans', 70]), ['#70 is listed as undefined and labelled normal']],
    [index(['Showstopper', 7], ['High', 8, 8, 8], ['Normal', 70]), ['#8 has more than one row']],
    ['', ['#7 is open and has no row', '#8 is open and has no row', '#70 is open and has no row']],
  ]
  for (const [text, want] of cases) assert.deepEqual(drift(issues, text), want, text)
})

test('linked issues form constellations, however long the chain', () => {
  const issues = [1, 2, 3, 4, 5, 6, 7].map((number) => ({ number }))
  const edges = [[1, 2], [4, 3], [2, 3], [5, 6], [6, 5], [7, 99]].map(([source, target]) => ({ source, target }))
  assert.deepEqual(constellations(issues, edges).map((group) => group.sort()), [[1, 2, 3, 4], [5, 6]])
  assert.deepEqual(constellations(issues, []), [])
})
