// [CI-LINUX-SHARED-IMAGE] Verifies Perception's dev container shares Osprey's Linux CI image.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'

test('dev container shares the Osprey CI image and installs nothing after start', () => {
  const raw = readFileSync('.devcontainer/devcontainer.json', 'utf8')
  const cfg = JSON.parse(raw.replace(/^\s*\/\/.*$/gm, ''))
  assert.equal(cfg.image, 'ghcr.io/nimblesite/osprey-devcontainer:amd64')
  assert.ok(cfg.runArgs?.includes('--platform=linux/amd64'))
  for (const hook of ['onCreateCommand', 'updateContentCommand', 'postCreateCommand', 'postStartCommand', 'postAttachCommand', 'features']) {
    assert.equal(cfg[hook], undefined, hook)
  }
  const volumes = cfg.mounts.map((m) => m.match(/target=\/workspace\/([^,]+),type=volume$/)?.[1])
  for (const dir of ['target', 'src/studio/website/node_modules', 'src/proofs/synth/.lake']) assert.ok(volumes.includes(dir), dir)
  assert.equal(cfg.containerEnv?.CLAUDE_CONFIG_DIR, '/home/vscode/.claude')
  assert.ok(cfg.mounts.some((m) => m.includes('target=/home/vscode/.claude,type=volume')))
})
