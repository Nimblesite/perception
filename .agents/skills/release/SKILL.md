---
name: release
description: Drives the current branch to a live Perception release — CI prep, PR, CI babysitting with root-cause fixes, squash merge, adversarial release review — looping until the review finds no regressions, then tags and verifies the published release. Use when the user says "release", "ship a release", "get a release live", or "cut a release".
---

# Release

```
ci-prep → submit-pr → watch CI, fix root causes → squash merge on green
   → release-review → regressions? → fix on a new branch → back to ci-prep
                    → clean?      → tag → verify-release
```

🛑 **Don't stop until the release is live and verified.** Red CI, a failed review or a broken publish is the next fix, not a stopping point.

🛑 **ILLEGAL release:** one that ships a known regression, or one whose `/release-review` against the previous tag was skipped, partial, or run on any commit other than the one tagged.

🛑 **NO RELEASE WITHOUT OFFICIAL SIGN-OFFS ([RELEASE-SIGN-OFF]).** No merge and no tag until **every agent currently working on this repository on TMC** has officially signed off. **Always at least 2 sign-offs:** with fewer than 2 agents, at least one pi (`zai/glm-5.4`) must review and sign off as well.
- A sign-off is `SIGN-OFF release <name> PASS @ <SHA>` on TMC, after that agent's own review of the diff, including any UI it changes. The captain relays a pi's verdict word for word.
- **All agents are the gate.** Whoever signs off is officially RESPONSIBLE, together with the author and the captain, for every regression and every weakened verification in that SHA: deleted, skipped or loosened tests, dropped assertions, lowered thresholds, lost proofs. So check for both before signing; the sign-off says you did.
- One that gets out: every signer helps find it, pin it with a test and fix it before any other work, and the release report names who signed.
- It counts only for that SHA: a new commit needs every sign-off again. `FAIL`, silence, an ACK or green CI is not a sign-off.
- Every review finding ends in a fix SHA or a stated reason, never ignored. The captain lists the sign-offs in the release report.
- A silent agent is pinged after 15 minutes; after 15 more it is marked `absent` and a pi reviews and signs off in its place.

🚨 **RELEASE = INSTALLERS ([RELEASE-INSTALLERS]): one for Mac, one for Windows and one for Linux, plus the website.** ❌ Never upload source code to a release, in any form, for any reason. ❌ Never publish with any installer missing. Sign and notarize with Nimblesite's certificates wherever possible ([RELEASE-SIGNING]); while an installer is unsigned, the notes say how to open it.

### 1. `/ci-prep`

Skip only if the diff is docs-only or `make ci` passed on this exact HEAD; say why in the PR body.

### 2. `/submit-pr`

Update the body if the PR exists. ❌ closing keywords (`fixes #n`): issues close in step 7 only.

### 3. Watch CI, fix root causes

- **You are release captain.** On Too Many Cooks, `lock` `branch:<name>` and message every active agent: "Release in progress on <branch>. I hold the push lock. No pushes without my go." Each must acknowledge. If one pushes or stays silent, revert its push and tell the user.
- **Enlist them:** one failing job or fix per agent, file-locked, reported on TMC. They commit locally and send you the SHA; you review, batch and push, once per CI run.
- Watch with `gh pr checks <pr> --watch`. On failure: `gh run view <id> --log-failed`, then fix the **root cause** via `fix-bug`. ❌ reruns, skipped or weakened tests, raised thresholds, lint `allow`s, `continue-on-error`.
- 🛑 **Never ignore a flake.** It's a bug: remove the nondeterminism before merging. ❌ "unrelated flake".
- 🛑 **CI has three phases:** (1) checks (format, analysis, lint, build, cached) → (2) tests with coverage, in parallel on that build → (3) coverage checks. If a phase is mixed or missing, fix the workflow first.
- When green, release the lock and tell agents pushes are open.

### 4. Squash merge on green

Only with every sign-off on the PR's last commit ([RELEASE-SIGN-OFF]): `gh pr merge <pr> --squash --delete-branch`, then `git checkout main && git pull`. ❌ merging red, pending or skipped checks; ❌ admin overrides.

### 5. `/release-review`

A full review of `main` HEAD against the last tag. Each confirmed regression is a release defect.

### 6. Loop or tag

- **Before tagging, `make _issue-graph` passes [PLAN-INDEX-GRAPH]:** every open issue has its label and its row in the [plan index](../../../docs/plans/README.md). The release's website run then publishes the graph at <https://perceptionsynth.studio/learn/issues/>.

- **Regressions:** branch off `main`, fix each by root cause with a pinning test, and go back to step 1.
- **Clean on the exact HEAD, with every sign-off ([RELEASE-SIGN-OFF]) on it:** bump from the newest tag, `git ls-remote --tags --sort=-v:refname origin 'v*' | head -1` (minor for features, patch for fixes only), `git tag vX.Y.Z && git push origin vX.Y.Z`. That starts `release.yml`, which builds and proves the Mac, Windows and Linux installers, publishes exactly those three files and releases the website; then put the notes on it with `gh release edit vX.Y.Z --notes-file <notes.md>` (Added / Changed / Fixed, spec IDs cited). Where tags can't be pushed, such as a cloud session, start the same workflow by hand, and it makes the tag after its checks ([RELEASE-DISPATCH]): `gh api -X POST repos/Nimblesite/perception/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[tag]=vX.Y.Z'`, while `main` is still the signed-off commit.

### 7. `verify-release`

## Pi agents: use, never trust

Offload bounded legwork. **You own every line.**

- **Models:** `zai/glm-5.4` and `kimi-coding/k3.1-pro` only. Run `pi auth check --model <id>` first; on a 429, switch models.
- **Leash:** one file-scoped task per pi, run under `timeout`, and read its log. ❌ commits, pushes, stash/reset/checkout, threshold or gate edits, suppressions, deleting or weakening tests.
- **TMC:** it registers as `PerceptionPi<N>` (repo, harness, number), locks before editing and posts its status. A silent pi, or one editing unlocked files: kill it, revert its work, relaunch narrower.
- **Review the whole diff:**
  - clippy/tsc/eslint clean;
  - no dropped cases or assertions;
  - no new `#[allow]`, `.skip`, `#[ignore]`, `eslint-disable` or swallowed errors;
  - behaviour unchanged unless it's a fix;
  - nothing outside its area.

  Fix every defect yourself. ❌ committing unreviewed pi output.
- After exit, remove its TMC registration and log the model, date and result in `~/Documents/Code/PiNotes`.

## Rules

- One branch, one worktree. Commit and push every step; only the captain pushes.
- Never kill a VS Code process.
- Report: PR, merge commit, review verdict, sign-offs (name, SHA), tag, release URL, issues verified.
