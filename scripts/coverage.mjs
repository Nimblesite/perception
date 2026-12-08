// The coverage gate: merges every `osprey test --coverage-json` report the test jobs wrote, keeps only the
// files this repository tracks (so the registry packages in the gitignored src/osprey/packages never count), and
// fails when the merged line coverage is below scripts/coverage-thresholds.json. Reports name files by absolute path
// on whichever runner wrote them, through the suite's own folder (`tests/../src/x.ospml`), so each path is
// normalized and matched to the tracked file it ends with. A line counts as covered
// when any suite, under any memory backend, ran it. Reads reports only; runs nothing.
// usage: node scripts/coverage.mjs <report.json...>
import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { dirname, join, posix, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const reports = process.argv.slice(2)
if (reports.length === 0) {
  console.error('usage: node scripts/coverage.mjs <report.json...>')
  process.exit(2)
}
const tracked = new Set(execFileSync('git', ['-C', here, 'ls-files'], { encoding: 'utf8' }).split('\n').filter(Boolean))
const { threshold } = JSON.parse(readFileSync(join(here, 'scripts', 'coverage-thresholds.json'), 'utf8'))
const ours = (absolute) => {
  const parts = posix.normalize(absolute.replaceAll('\\', '/')).split('/')
  return parts.map((_, start) => parts.slice(start).join('/')).find((file) => tracked.has(file))
}

const lines = new Map()
for (const report of reports) {
  const { files } = JSON.parse(readFileSync(report, 'utf8'))
  for (const [absolute, { lines: counts }] of Object.entries(files)) {
    const file = ours(absolute)
    if (!file) continue
    const hits = lines.get(file) ?? new Map()
    for (const [line, count] of Object.entries(counts)) hits.set(line, (hits.get(line) ?? 0) + count)
    lines.set(file, hits)
  }
}
const counted = [...lines.values()].flatMap((hits) => [...hits.values()])
const covered = counted.filter((count) => count > 0).length
const percent = counted.length === 0 ? 0 : Math.floor((covered / counted.length) * 1000) / 10
console.log(`${lines.size} files, ${covered}/${counted.length} lines, ${percent}% (threshold ${threshold}%)`)
if (counted.length === 0 || percent < threshold) {
  console.error(counted.length === 0 ? 'no coverage of this repository\'s files was reported' : `coverage ${percent}% is below ${threshold}%`)
  process.exit(1)
}
