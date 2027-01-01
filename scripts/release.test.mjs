// [RELEASE-DISPATCH] Runs the release workflow's own checks against a stand-in for `gh`: only a whole version on a commit of main that CI passed is released, and only as its three installers [RELEASE-INSTALLERS].
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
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

test('a release is the Mac, Windows and Linux installers, never a subset and never anything else', () => {
  const mac = 'Perception-Studio-macos-arm64.dmg'
  const windows = 'Perception-Studio-windows-x64-setup.exe'
  const linux = 'Perception-Studio-linux-x64.deb'
  const whole = 2 * 1024 * 1024
  const cases = [
    [true, { [mac]: whole, [windows]: whole, [linux]: whole }],
    [false, {}],
    [false, { [mac]: whole }],
    [false, { [windows]: whole }],
    [false, { [linux]: whole }],
    [false, { [mac]: whole, [windows]: whole }],
    [false, { [mac]: whole, [linux]: whole }],
    [false, { [windows]: whole, [linux]: whole }],
    [false, { [mac]: whole, [windows]: whole, [linux]: 10 }],
    [false, { [mac]: whole, [windows]: 10, [linux]: whole }],
    [false, { [mac]: 0, [windows]: whole, [linux]: whole }],
    [false, { [mac]: whole, [windows]: whole, [linux]: whole, 'perception-1.2.3.tar.gz': whole }],
    [false, { [mac]: whole, [windows]: whole, [linux]: whole, 'source.zip': 10 }],
  ]
  for (const [want, files] of cases) {
    const cwd = mkdtempSync(join(tmpdir(), 'release-files-'))
    try {
      mkdirSync(join(cwd, 'installers'))
      for (const [name, size] of Object.entries(files)) writeFileSync(join(cwd, 'installers', name), Buffer.alloc(size, 1))
      const ran = spawnSync('bash', ['-c', script('All three installers and nothing else')], { cwd, encoding: 'utf8' })
      assert.equal(ran.status === 0, want, `${JSON.stringify(files)} ${ran.stdout}${ran.stderr}`)
    } finally {
      rmSync(cwd, { recursive: true })
    }
  }
  assert.match(workflow, /gh release create "\$TAG" installers\/\* /)
})
