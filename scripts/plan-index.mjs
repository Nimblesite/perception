// [PLAN-INDEX-GRAPH] Says where the plan index disagrees with the issue graph: an open issue with no row, a row whose issue
// is closed, an issue with two rows, or a row under a heading its priority label does not match.
// Usage: node scripts/plan-index.mjs <graph.json> <index.md>
import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

const TIERS = ['showstopper', 'critical', 'high', 'normal']

// Every issue row (`| [#n](…`) with the tier its section's heading starts with.
const rows = (index) => {
  let tier
  return index.split('\n').flatMap((line) => {
    const heading = line.match(/^##+ (.*)/)?.[1].toLowerCase()
    if (heading) tier = TIERS.find((name) => heading.startsWith(name))
    const row = line.match(/^\| \[#(\d+)\]/)
    return row ? [{ number: Number(row[1]), tier }] : []
  })
}

export const drift = (issues, index) => {
  const open = new Map(issues.map(({ number, priority }) => [number, priority]))
  const listed = rows(index)
  const numbers = listed.map(({ number }) => number)
  return [
    ...[...open.keys()].filter((number) => !numbers.includes(number)).map((number) => `#${number} is open and has no row`),
    ...listed.filter(({ number }) => !open.has(number)).map(({ number }) => `#${number} has a row and is not open`),
    ...listed.filter(({ number, tier }) => open.has(number) && open.get(number) !== tier)
      .map(({ number, tier }) => `#${number} is listed as ${tier} and labelled ${open.get(number)}`),
    ...new Set(numbers.filter((number, at) => numbers.indexOf(number) !== at).map((number) => `#${number} has more than one row`)),
  ]
}

// The issues that link to each other, directly or through others: the bugs likeliest to share a root cause. Biggest first.
export const constellations = (issues, edges) =>
  edges.reduce((groups, { source, target }) => {
    const joined = groups.filter((group) => group.includes(source) || group.includes(target))
    return joined.length < 2 ? groups : [...groups.filter((group) => !joined.includes(group)), joined.flat()]
  }, issues.map(({ number }) => [number])).filter((group) => group.length > 1).sort((a, b) => b.length - a.length)

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [graph, index] = process.argv.slice(2).map((path) => readFileSync(path, 'utf8'))
  const { issues, edges } = JSON.parse(graph)
  const found = drift(issues, index)
  for (const group of constellations(issues, edges)) console.log(`Constellation: ${group.sort((a, b) => a - b).map((number) => `#${number}`).join(' ')}`)
  // A new issue must not stop the website, so CI warns; at a desk the command fails until the index is right.
  for (const line of found) console.log(`${process.env.GITHUB_ACTIONS ? '::warning::' : ''}Plan index: ${line}`)
  if (!found.length) console.log('Plan index: agrees with GitHub.')
  if (found.length && !process.env.GITHUB_ACTIONS) process.exitCode = 1
}
