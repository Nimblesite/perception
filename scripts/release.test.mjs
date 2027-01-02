// [RELEASE-DISPATCH] Runs the release workflow's own checks against a stand-in for `gh`: only a whole version on a commit of main that CI passed is released, and only as its five installers [RELEASE-INSTALLERS].
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { generateKeyPairSync, verify } from 'node:crypto'
import { once } from 'node:events'
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { test } from 'node:test'

const workflow = readFileSync('.github/workflows/release.yml', 'utf8')

// The shell of the step called `name`.
const script = (name) => {
  const lines = workflow.split('\n')
  const start = lines.findIndex((line) => line.trim() === `- name: ${name}`)
  assert.notEqual(start, -1, name)
  const run = lines.findIndex((line, at) => at > start && line.trim() === 'run: |')
  const end = lines.findIndex((line, at) => at > run && /^ {6}- /.test(line))
  return lines.slice(run + 1, end).join('\n')
}

// `answers` pairs a part of the request with what `gh` prints for it; null is a request that fails.
const passes = (name, answers, env = {}) => {
  const bin = mkdtempSync(join(tmpdir(), 'release-gate-'))
  try {
    const cases = answers.map(([part, said]) => `*${JSON.stringify(part)}*) ${said === null ? 'echo unreachable >&2; exit 1' : `echo ${JSON.stringify(said)}`} ;;`)
    writeFileSync(join(bin, 'gh'), `#!/bin/sh\ncase "$*" in\n${cases.join('\n')}\n*) echo "unexpected: $*" >&2; exit 1 ;;\nesac\n`)
    chmodSync(join(bin, 'gh'), 0o755)
    const ran = spawnSync('bash', ['-c', script(name)], {
      encoding: 'utf8',
      env: { ...process.env, PATH: `${bin}:${process.env.PATH}`, GITHUB_REPOSITORY: 'o/r', GITHUB_REF: 'refs/heads/main', COMMIT: 'c0de', TAG: 'v1.2.3', ...env },
    })
    return ran.status === 0
  } finally {
    rmSync(bin, { recursive: true })
  }
}

test('a commit is released only once CI is known to have passed on it or on its merged pull request', () => {
  const gate = 'The commit is on main and CI passed'
  const runs = (sha) => `head_sha=${sha}&`
  const cases = [
    [true, 'identical', '0', '', 'null'],
    [true, 'ahead', '2', '', 'null'],
    [true, 'identical', 'null', 'beef', '0'],
    [false, 'identical', 'null', 'beef', 'null'],
    [false, 'identical', 'null', '', 'null'],
    [false, 'behind', '0', '', '0'],
    [false, 'diverged', '0', '', '0'],
    [false, null, '0', '', '0'],
    // What cannot be read has not passed.
    [false, 'identical', null, 'beef', '0'],
    [false, 'identical', '', '', '0'],
    [false, 'identical', 'null', 'beef', null],
    [false, 'identical', 'null', 'beef', ''],
    [false, 'identical', 'null', null, '0'],
  ]
  for (const [want, compared, own, head, merged] of cases) {
    const answers = [['/compare/', compared], [runs('c0de'), own], ['/pulls', head], [runs('beef'), merged]]
    assert.equal(passes(gate, answers), want, JSON.stringify([compared, own, head, merged]))
  }
})

test('a tag is a whole version, however the release was started', () => {
  for (const TAG of ['v1.2.3', 'v0.9.0', 'v10.20.30']) assert.ok(passes('The tag is a version', [], { TAG }), TAG)
  for (const TAG of ['', 'v1.2', '1.2.3', 'v1.2.3-rc.1', 'v1/2/3.4.5', 'v1.2.3 ', 'v1.2.3\nv1.2.4', 'v$(id).1.1']) {
    assert.ok(!passes('The tag is a version', [], { TAG }), JSON.stringify(TAG))
  }
})

test('a manual start needs a new tag, on main', () => {
  const name = 'A manual start names a new tag'
  assert.ok(passes(name, [['/matching-refs/', 'refs/tags/v1.2.30']]))
  assert.ok(!passes(name, [['/matching-refs/', 'refs/tags/v1.2.3']]))
  assert.ok(!passes(name, [['/matching-refs/', null]]))
  assert.ok(!passes(name, [['/matching-refs/', '']], { GITHUB_REF: 'refs/heads/topic' }))
})

test("a release is Studio's three installers and the VST3's two, never a subset and never anything else", () => {
  const studio = ['Perception-Studio-macos-arm64.dmg', 'Perception-Studio-windows-x64-setup.exe', 'Perception-Studio-linux-x64.deb']
  const vst3 = ['Perception-Modular-macos-arm64.pkg', 'Perception-Modular-windows-x64-setup.exe']
  const whole = Object.fromEntries([...studio.map((name) => [name, 2 * 1024 * 1024]), ...vst3.map((name) => [name, 200 * 1024])])
  const names = Object.keys(whole)
  const cases = [
    [true, whole],
    [false, {}],
    [false, Object.fromEntries(studio.map((name) => [name, whole[name]]))],
    [false, Object.fromEntries(vst3.map((name) => [name, whole[name]]))],
    ...names.map((missing) => [false, Object.fromEntries(names.filter((name) => name !== missing).map((name) => [name, whole[name]]))]),
    ...names.flatMap((cut) => [0, 10].map((size) => [false, { ...whole, [cut]: size }])),
    // A plug-in's size is not an app's.
    ...studio.map((cut) => [false, { ...whole, [cut]: 200 * 1024 }]),
    [false, { ...whole, 'perception-1.2.3.tar.gz': 2 * 1024 * 1024 }],
    [false, { ...whole, 'Perception-Modular-source.zip': 200 * 1024 }],
    [false, { ...whole, 'source.zip': 10 }],
  ]
  for (const [want, files] of cases) {
    const cwd = mkdtempSync(join(tmpdir(), 'release-files-'))
    try {
      mkdirSync(join(cwd, 'installers'))
      for (const [name, size] of Object.entries(files)) writeFileSync(join(cwd, 'installers', name), Buffer.alloc(size, 1))
      const ran = spawnSync('bash', ['-c', script('All five installers and nothing else')], { cwd, encoding: 'utf8' })
      assert.equal(ran.status === 0, want, `${JSON.stringify(files)} ${ran.stdout}${ran.stderr}`)
    } finally {
      rmSync(cwd, { recursive: true })
    }
  }
  assert.match(workflow, /gh release create "\$TAG" installers\/\* /)
})

// [RELEASE-SIGNING] [RELEASE-TESTFLIGHT]
const withoutApple = Object.fromEntries(Object.entries(process.env).filter(([name]) => !/^(APPLE|APP_STORE)_/.test(name)))
const ran = (file, args, env) => spawnSync('bash', [file, ...args], { encoding: 'utf8', env: { ...withoutApple, ...env } })

test("Nimblesite's Apple secrets reach a release and never a pull request", () => {
  const ci = readFileSync('.github/workflows/ci.yml', 'utf8')
  assert.doesNotMatch(ci, /secrets: inherit|secrets\.(APPLE|APP_STORE)/)
  assert.match(workflow, /uses: \.\/\.github\/workflows\/installers\.yml\n(?: {4}.*\n)*? {4}secrets: inherit/)
  assert.match(workflow, /\n {2}testflight:\n(?: {4}.*\n)*? {4}needs: release\n/)
})

test('without its Apple secrets a release says what it leaves out; with only some of them it fails', () => {
  const all = { APPLE_SIGNING_CERTIFICATES_P12: 'x', APPLE_SIGNING_CERTIFICATES_PASSWORD: 'x', APP_STORE_CONNECT_PRIVATE_KEY: 'x', APP_STORE_CONNECT_KEY_ID: 'K1', APP_STORE_CONNECT_ISSUER_ID: 'i' }
  for (const [file, args, names, said] of [
    ['scripts/installers/keychain.sh', ['set-up'], Object.keys(all), 'NOT signed'],
    ['scripts/installers/testflight.sh', ['no.dmg'], Object.keys(all).slice(2), 'NOT sent to TestFlight'],
  ]) {
    const none = ran(file, args, {})
    assert.equal(none.status, 0, none.stderr)
    assert.match(none.stdout, new RegExp(`::warning::.*${said}`))
    for (const name of names) {
      const some = ran(file, args, Object.fromEntries(names.filter((n) => n !== name).map((n) => [n, all[n]])))
      assert.notEqual(some.status, 0, `${file} without ${name}`)
      assert.match(some.stderr, new RegExp(name))
    }
  }
})

test('a trial push of the installers, which has no inputs, builds all three', () => {
  const installers = readFileSync('.github/workflows/installers.yml', 'utf8')
  const chosen = installers.split('\n').filter((line) => /^ {4}if: .*inputs\.include_/.test(line))
  assert.equal(chosen.length, 4)
  // GitHub reads an absent input as equal to false, so `!= false` would skip the job.
  for (const line of chosen) assert.match(line, /^ {4}if: \$\{\{ inputs\.version == '' \|\| [^!]*\}\}$/)
})

// [RELEASE-TESTFLIGHT] A stand-in for App Store Connect, which checks every login as Apple does.
const publicTesters = async ({ states = ['VALID'], groups = ['g1'], notes = [], review = [], refuses } = {}) => {
  const { publicKey, privateKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' })
  const asked = []
  const answers = {
    'GET apps': () => [{ id: 'a1' }],
    'GET betaGroups': () => groups.map((id) => ({ id })),
    'GET builds': () => {
      const state = states.length > 1 ? states.shift() : states[0]
      return state ? [{ id: 'b1', attributes: { processingState: state } }] : []
    },
    'GET builds/b1/betaBuildLocalizations': () => notes,
    'GET betaAppReviewSubmissions': () => review,
    'POST betaAppReviewSubmissions': () => ({ attributes: { betaReviewState: 'WAITING_FOR_REVIEW' } }),
  }
  const server = createServer(async (request, reply) => {
    let body = ''
    for await (const part of request) body += part
    const [head, claims, signature] = request.headers.authorization.replace('Bearer ', '').split('.')
    const signed = verify('sha256', Buffer.from(`${head}.${claims}`), { key: publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(signature, 'base64url'))
    const { iss, aud, iat, exp } = JSON.parse(Buffer.from(claims, 'base64url'))
    assert.ok(signed && iss === 'i' && aud === 'appstoreconnect-v1' && exp - iat <= 1200)
    const { pathname, searchParams } = new URL(request.url, 'http://apple')
    const name = `${request.method} ${pathname.replace('/v1/', '')}`
    asked.push({ name, query: Object.fromEntries(searchParams), data: body && JSON.parse(body).data })
    reply.statusCode = name === refuses ? 409 : 200
    reply.end(name === refuses ? 'ANOTHER_BUILD_IN_REVIEW' : JSON.stringify({ data: answers[name]?.() ?? {} }))
  })
  await once(server.listen(0, '127.0.0.1'), 'listening')
  try {
    const env = { ...withoutApple, APP_STORE_CONNECT_URL: `http://127.0.0.1:${server.address().port}`, APP_STORE_CONNECT_PAUSE: '0', APP_STORE_CONNECT_KEY_ID: 'K1', APP_STORE_CONNECT_ISSUER_ID: 'i', APP_STORE_CONNECT_PRIVATE_KEY: privateKey.export({ type: 'pkcs8', format: 'pem' }).trim() }
    const child = spawn('python3', ['scripts/installers/testflight-public.py', '1.2.3'], { env })
    let said = ''
    for (const stream of [child.stdout, child.stderr]) stream.on('data', (part) => { said += part })
    const [status] = await once(child, 'close')
    return { status, said, asked, changed: asked.filter(({ name }) => !name.startsWith('GET ')) }
  } finally {
    server.close()
  }
}

test('public testers get this very build, described and sent for review, once Apple has processed it', async () => {
  const { status, said, asked, changed } = await publicTesters({ states: [null, 'PROCESSING', 'PROCESSING', 'VALID'] })
  assert.equal(status, 0, said)
  assert.match(said, /1\.2\.3 is in Public Beta; review: WAITING_FOR_REVIEW/)
  const builds = asked.filter(({ name }) => name === 'GET builds')
  assert.equal(builds.length, 4)
  for (const { query } of builds) assert.deepEqual(query, { 'filter[app]': 'a1', 'filter[version]': '1.2.3', 'filter[preReleaseVersion.version]': '1.2.3' })
  assert.deepEqual(asked.find(({ name }) => name === 'GET apps').query, { 'filter[bundleId]': 'com.nimblesite.PerceptionStudio' })
  assert.deepEqual(asked.find(({ name }) => name === 'GET betaGroups').query, { 'filter[app]': 'a1', 'filter[name]': 'Public Beta' })
  assert.deepEqual(changed.map(({ name }) => name), ['POST betaBuildLocalizations', 'POST betaGroups/g1/relationships/builds', 'POST betaAppReviewSubmissions'])
  const [note, member, review] = changed.map(({ data }) => data)
  assert.equal(note.attributes.locale, 'en-US')
  assert.match(note.attributes.whatsNew, /releases\/tag\/v1\.2\.3\n[^]*Not working yet/)
  assert.deepEqual(member, [{ type: 'builds', id: 'b1' }])
  for (const { relationships } of [note, review]) assert.deepEqual(relationships.build.data, { type: 'builds', id: 'b1' })
})

test('a second run corrects the description and asks for no second review', async () => {
  const notes = [{ id: 'fr', attributes: { locale: 'fr-FR' } }, { id: 'en', attributes: { locale: 'en-US', whatsNew: 'old' } }]
  const { status, said, changed } = await publicTesters({ notes, review: [{ attributes: { betaReviewState: 'APPROVED' } }] })
  assert.equal(status, 0, said)
  assert.match(said, /review: APPROVED/)
  assert.deepEqual(changed.map(({ name }) => name), ['PATCH betaBuildLocalizations/en', 'POST betaGroups/g1/relationships/builds'])
})

test('a build the public testers cannot have fails the job, and says why', async () => {
  for (const [world, why, changes] of [
    [{ states: ['INVALID'] }, /refused build 1\.2\.3: INVALID/, 0],
    [{ states: ['PROCESSING', 'FAILED'] }, /refused build 1\.2\.3: FAILED/, 0],
    [{ states: [null] }, /has not processed build 1\.2\.3/, 0],
    [{ groups: [] }, /0 of the group Public Beta/, 0],
    [{ groups: ['g1', 'g2'] }, /2 of the group Public Beta/, 0],
    [{ refuses: 'GET apps' }, /GET apps: 409/, 0],
    [{ refuses: 'POST betaAppReviewSubmissions' }, /409 ANOTHER_BUILD_IN_REVIEW/, 3],
  ]) {
    const { status, said, changed } = await publicTesters(world)
    assert.equal(status, 1, said)
    assert.match(said, why)
    assert.equal(changed.length, changes)
  }
  assert.match(workflow, /\n {2}testflight-public:\n(?: {4}.*\n)*? {4}needs: \[allowed, testflight\]\n/)
})
