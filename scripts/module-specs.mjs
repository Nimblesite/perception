// [SYNTH-MODULES] Every synth module has its own spec ID, papers, definition, proof and test, and the spec is the only list of them: this
// check and the website both read docs/specs/synth/modules/*.md through here. A module still open (☐) in the plan is the only exception,
// and there may never be more of those than scripts/modules-open says.
// Usage: node scripts/module-specs.mjs
import { existsSync, globSync, readFileSync } from 'node:fs'
import { dirname, join, normalize, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
import { about, definitions, emitted, exercised, functions, reaches, translated, unused } from './module-code.mjs'

const ROOT = resolve(import.meta.dirname, '..')
const SPECS = 'docs/specs/synth/modules'
const PARTS = ['Papers', 'Definition', 'Proof', 'Test']
const PROOFS = ['src/proofs/synth/exact', 'src/proofs/osprey', 'src/proofs/ir']
const OWN_DESIGN = /^none, our own design\b/
const LINK = /\[([^\]]+)\]\(([^)\s]+)\)/g

export const specId = (module) => `SYNTH-MODULES-${module.toUpperCase()}`
const links = (text) => [...text.matchAll(LINK)].map(([, label, url]) => ({ label, url }))
const plain = (text) => text.replace(LINK, '$1').replaceAll('`', '').trim()

// "[label](url), eq. (3): what it gives; [next](url)…" as one entry a paper.
const papers = (text) => text.split(/;\s+(?=\[)/).flatMap((entry) => {
  const [link] = links(entry)
  return link ? [{ ...link, note: plain(entry.slice(entry.indexOf(link.url) + link.url.length + 1)).replace(/^[,:]\s*/, '').replace(/\.$/, '') }] : []
})

// The sections of one family's file: `### Module [ID]`, its description, then one bullet a part.
export const sections = (text, file = '') => {
  const family = text.match(/^# ([^[\n]+)/m)?.[1].trim() ?? ''
  return text.split(/^### /m).slice(1).map((body) => {
    const [heading, ...lines] = body.split(/^## /m)[0].split('\n')
    const [, module, id] = heading.match(/^(\w+) \[([A-Z0-9-]+)\]$/) ?? [, heading, '']
    const bullets = Object.fromEntries([...lines.join('\n').matchAll(/^- \*\*(\w+):\*\* (.+)$/gm)].map(([, part, said]) => [part, said]))
    const about = plain(lines.join('\n').split(/^- \*\*/m)[0])
    return { module, id, file, family, about, bullets, card: bullets.Card?.trim() ?? module, papers: papers(bullets.Papers ?? ''), ownDesign: OWN_DESIGN.test(bullets.Papers ?? '') }
  })
}

// The plan's rows: module to whether it is done.
export const planned = (text) => new Map([...text.matchAll(/^\| (☐|✅) \| (\w+) \|/gm)].map(([, mark, module]) => [module, mark === '✅']))

const DOC = { ospml: (text, module) => text.match(new RegExp(`\\(\\*\\*((?:(?!\\*\\))[^])*)\\*\\)\\s*module ${module}\\b`))?.[1], lean: (text) => text.match(/^\/-!([^]*?)-\//)?.[1] }

// What a section lacks. `read` gives a repository file's text, or nothing when there is none; `runs` says whether the module runs what a
// theorem of a proof file is about, and `calls` whether a test's text calls the module or one that calls it.
export const lacks = (section, source, read, runs, calls) => {
  const { module, id, bullets, file } = section
  const at = (url) => normalize(join(dirname(file), url.split('#')[0]))
  const linked = (part) => links(bullets[part] ?? '').map(({ url }) => at(url))
  const code = read(source)
  const doc = DOC[source.split('.').pop()](code, module) ?? ''
  const theorems = [...(bullets.Proof ?? '').split('](')[0].matchAll(/`(\w+)`/g)].map(([, name]) => name)
  const proofs = linked('Proof').map((path) => [path, read(path) ?? ''])
  // A theorem's comment is the one that ends right above it.
  const isProof = (path) => PROOFS.some((folder) => path.startsWith(`${folder}/`))
  const cited = (name) => proofs.some(([path, text]) => isProof(path) && new RegExp(`/--(?:(?!-/)[^])*\\[${id}\\](?:(?!-/)[^])*-/\\s*theorem ${name}\\b`).test(text))
  return [
    [id === specId(module), `its ID must be ${specId(module)}`],
    [section.about, 'no description'],
    ...PARTS.map((part) => [bullets[part], `no ${part}`]),
    [section.papers.length || section.ownDesign, 'no paper, and it does not say "none, our own design"'],
    ...section.papers.map(({ url }) => [/^https?:\/\//.test(url) && doc.includes(url), `its doc comment does not link ${url}`]),
    [doc.includes(`[${id}]`), `its doc comment does not cite [${id}]`],
    [linked('Definition').includes(source), `its Definition does not link ${source}`],
    [theorems.length, 'its Proof names no theorem'],
    ...theorems.map((name) => [cited(name), `no theorem ${name} whose comment cites [${id}] in the files of ${PROOFS.join(', ')} its Proof links`]),
    ...theorems.filter(cited).map((name) => [proofs.some(([path]) => runs(module, path, name)), `theorem ${name} is not about any code it runs`]),
    [linked('Test').some((path) => path.startsWith('src/synth/tests/') && read(path) !== undefined), 'its Test links no file of src/synth/tests'],
    [linked('Test').some((path) => calls(read(path) ?? '', module)), `no file its Test links calls ${module}:: or a module that does`],
  ].flatMap(([ok, why]) => (ok ? [] : [why]))
}

export const problems = ({ sources, specs, plan, limit, tests, read, runs, calls, idle = [] }) => {
  const done = planned(plan)
  const all = specs.flatMap(([file, text]) => sections(text, file))
  const names = all.map(({ module }) => module)
  const open = [...sources.keys()].filter((module) => done.get(module) === false)
  const named = (id) => [...tests.matchAll(/(?:\btest \(|\btitle = )"((?:[^"\\]|\\.)*)"/g)].some(([, name]) => name.includes(`[${id}]`))
  return [
    ...names.filter((name, at) => names.indexOf(name) !== at).map((name) => `${name} has two sections`),
    ...names.filter((name) => !sources.has(name)).map((name) => `${name} has a section and no module`),
    ...[...done.keys()].filter((name) => !sources.has(name)).map((name) => `${name} has a row in the plan and no module`),
    ...idle.map((name) => `${name} is a formula no program runs`),
    ...(open.length > limit ? [`${open.length} modules are open and scripts/modules-open allows ${limit}: it only goes down`] : []),
    ...(open.length < limit ? [`${open.length} modules are open: lower scripts/modules-open from ${limit}`] : []),
    ...[...sources].filter(([module]) => !open.includes(module)).flatMap(([module, source]) => {
      const section = all.find((each) => each.module === module)
      if (!section) return [`${module} has no section in ${SPECS}`]
      return [...lacks(section, source, read, runs, calls), ...(named(specId(module)) ? [] : [`no test's name cites [${specId(module)}]`])].map((why) => `${module}: ${why}`)
    }),
  ]
}

const at = (path) => join(ROOT, path)
const text = (path) => (existsSync(at(path)) ? readFileSync(at(path), 'utf8') : undefined)
const files = (pattern) => globSync(pattern, { cwd: ROOT }).sort()

// Every module the synth ships: the handwritten Osprey, and the Lean files that generate Osprey.
const shipped = () => new Map([
  ...files('src/synth/src/*.ospml').flatMap((path) => [...text(path).matchAll(/^module (\w+)/gm)].map(([, name]) => [name, path])),
  ...files('src/synth/src/*.lean').map((path) => [text(path).match(/^namespace synth\.(\w+)/m)[1], path]),
])
export const specs = () => files(`${SPECS}/*.md`).filter((path) => !path.endsWith('/README.md')).map((path) => [path, text(path)])
export const plan = () => text('docs/plans/synth/modules.md') ?? ''

// Whether a module runs what a theorem is about: one of its formulas, a compiled function it is or calls, or its own translated code.
export const runner = ({ code, formulas, checks, read }) => {
  const reached = reaches(code, formulas)
  const own = (module) => [...formulas.keys()].filter((name) => name.startsWith(`${module}::`))
  const written = (module) => code.some(([name]) => name.startsWith(`${module}::`))
  return (module, path, theorem) => {
    if (path.startsWith('src/proofs/osprey/')) return translated(read(path), theorem, module)
    if (path.startsWith('src/proofs/ir/')) return emitted(checks, path.split('/').pop().replace('.lean', '')).some((name) => reached.direct(module).has(name))
    return about(read(path), theorem, written(module) ? reached.formulas(module) : own(module))
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const sources = shipped()
  const limit = Number(text('scripts/modules-open'))
  const code = files('src/synth/src/*.ospml').flatMap((path) => functions(text(path)))
  const formulas = new Map(files('src/synth/src/*.lean').flatMap((path) => definitions(text(path))))
  const programs = files('src/*/{src,render,plugin,worker}/**/*.ospml').map(text)
  const runs = runner({ code, formulas, checks: text('scripts/proof/ir-lean.sh'), read: text })
  const calls = exercised(code, formulas)
  const found = problems({ sources, specs: specs(), plan: plan(), limit, tests: files('src/synth/tests/*.ospml').map(text).join('\n'), read: text, runs, calls, idle: unused(programs, formulas) })
  for (const line of found) console.error(`[SYNTH-MODULES] ${line}`)
  if (found.length) process.exit(1)
  console.log(`[SYNTH-MODULES] ${sources.size - limit} of ${sources.size} modules have all their parts; ${limit} are open in the plan.`)
}
