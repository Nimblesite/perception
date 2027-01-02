// [SYNTH-MODULES] What code a module really runs, so a proof can only be cited by a module that runs what it is about.
const uncommented = (ospml) => ospml.replace(/\(\*\*[^]*?\*\)|\/\/[^\n]*|"(?:[^"\\]|\\.)*"/g, ' ')
const interpolated = (ospml) => ospml.replace(/\(\*\*[^]*?\*\)|\/\/[^\n]*/g, ' ')
const unremarked = (lean) => lean.replace(/\/-[^]*?-\/|--[^\n]*/g, ' ')
const words = (text) => new Set(text.match(/\w+/g) ?? [])
const calls = (text) => [...new Set(text.replaceAll('synth::', '').match(/\b\w+::\w+\b/g) ?? [])].map((call) => call.split('::'))

// Everything `next` leads to from `start`, itself included.
const closure = (start, next) => {
  const seen = new Set(start)
  for (const item of seen) for (const more of next(item)) seen.add(more)
  return seen
}

// One formula file's definitions, each with its body. Names read `Waves::saw`, as the Osprey calls them.
export const definitions = (lean) => {
  const code = unremarked(lean)
  const space = code.match(/^namespace synth\.(\w+)/m)[1]
  return code.split(/^(?:private )?def /m).slice(1).map((body) => [`${space}::${body.match(/^\w+/)[0]}`, body])
}

// Formulas call one another by their bare name inside a file, and as `Waves.saw` across files.
const formulaCalls = (formulas) => (name) => {
  const [space] = name.split('::')
  const body = formulas.get(name)
  const near = words(body)
  return [...formulas.keys()].filter((other) => (other.startsWith(`${space}::`) ? near.has(other.split('::')[1]) : body.includes(other.replace('::', '.'))))
}

// One file's functions, as `Seek::count` and its body. A module's own functions call one another by their bare name.
export const functions = (ospml) => uncommented(ospml).split(/^module /m).slice(1).flatMap((body) => {
  const module = body.match(/^\w+/)[0]
  return body.split(/^ {4}(?:export )?(?=[a-z]\w*)/m).slice(1).map((each) => [`${module}::${each.match(/^\w+/)[0]}`, each])
})

const functionCalls = (code) => {
  const all = Map.groupBy(code, ([name]) => name)
  const near = Map.groupBy(all.keys(), (name) => name.split('::')[0])
  const called = new Map([...all].map(([name, parts]) => {
    const text = parts.map(([, body]) => body).join(' ')
    const said = words(text)
    return [name, [...calls(text).map((call) => call.join('::')), ...near.get(name.split('::')[0]).filter((other) => said.has(other.split('::')[1]))]]
  }))
  return (name) => called.get(name) ?? []
}

// What a handwritten module runs, itself or through the functions it calls. `direct` is what its own functions call.
export const reaches = (code, formulas) => {
  const next = functionCalls(code)
  const own = (module) => [...new Set(code.map(([name]) => name))].filter((name) => name.startsWith(`${module}::`))
  return {
    direct: (module) => new Set([...own(module), ...own(module).flatMap(next)]),
    formulas: (module) => closure([...closure(own(module), next)].filter((name) => formulas.has(name)), formulaCalls(formulas)),
  }
}

// Whether a test calls a module, itself or through a module that calls it directly.
export const exercised = (code, formulas) => {
  const { direct } = reaches(code, formulas)
  const through = new Map()
  for (const module of new Set(code.map(([name]) => name.split('::')[0]))) for (const name of direct(module)) through.set(name.split('::')[0], (through.get(name.split('::')[0]) ?? new Set([])).add(module))
  return (test, module) => calls(interpolated(test)).some(([to]) => to === module || through.get(module)?.has(to))
}

// Formulas no shipped program runs: nothing may be proven about code that does nothing.
export const unused = (programs, formulas) => {
  const first = programs.flatMap((text) => calls(interpolated(text))).map((call) => call.join('::')).filter((name) => formulas.has(name))
  const run = closure(first, formulaCalls(formulas))
  return [...formulas.keys()].filter((name) => !run.has(name))
}

const stated = (proof, theorem) => unremarked(proof).match(new RegExp(`^theorem ${theorem}\\b([^]*?)(?::= by\\b|:=$|^(?:private )?theorem |^end |$(?![^]))`, 'm'))?.[1] ?? ''

// Whether `theorem` of a proof file is about one of the formulas in `reached`: its statement must name one.
export const about = (proof, theorem, reached) => {
  const space = proof.match(/^namespace Exact\.synth\.(\w+)/m)?.[1]
  const statement = stated(proof, theorem)
  const said = words(statement)
  return [...reached].some((name) => (name.startsWith(`${space}::`) ? said.has(name.split('::')[1]) : statement.includes(name.replace('::', '.'))))
}

// Whether `theorem` of a file of src/proofs/osprey names a function of `module` that the file takes from the source: its `--!` line.
export const translated = (proof, theorem, module) => [...proof.matchAll(/^--! (\w+)::(\w+)/gm)]
  .some(([, space, name]) => space === module && new RegExp(`\\b${module}\\.${name}\\b`).test(stated(proof, theorem)))

// The functions whose compiled code a proof file is checked against. A symbol spells its module's and function's names in hex.
export const emitted = (checks, proof) => checks.split('\n').filter((line) => line.startsWith('verify_ir_function ') && line.split(/\s+/).includes(proof))
  .map((line) => [...line.matchAll(/_\d+x([0-9a-f]+)/g)].map(([, hex]) => Buffer.from(hex, 'hex').toString()).join('::'))
