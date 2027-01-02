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

🛑 **Don't stop until the release is live and verified.** Red CI, a failed review or a broken publish is the next fix.

## 🧢 One captain

- **Captain = holder of the TMC lock `branch:<name>`.** Lock free → take it and tell every agent. Held → you are not the captain.
- **Only the captain pushes, merges and tags.** Everyone else commits locally and sends the captain the SHA. The captain reviews, batches and pushes once per CI run, and holds the lock until the release is verified.
- **The user says "push" to any agent** → commit, send the captain the SHA, and the captain pushes at once.
- **Clean tree before every push and freeze:** `git status --short` is empty. Each agent commits its own files; the captain commits leftovers. ❌ secrets, private tracks, uncredited audio.

## ✍️ Sign-offs [RELEASE-SIGN-OFF]

No merge and no tag until every agent working on this repository on TMC has signed that exact SHA. At least 2; short of that, a pi reviews and signs too.

- After your own review of the diff, including its UI, send `SIGN-OFF release <name> PASS @ <SHA>`. A new commit needs every sign-off again. `FAIL`, silence, an ACK or green CI is not a sign-off.
- Signers, author and captain are RESPONSIBLE for every regression and weakened check in that SHA: deleted, skipped or loosened tests, dropped assertions, lowered thresholds, lost proofs. One gets out → find it, pin it with a test and fix it before any other work.
- Every finding ends in a fix SHA or a stated reason.
- Silent for 15 minutes → ping. 15 more → mark `absent`; a pi signs in its place, its verdict relayed word for word.

## 📦 Installers [RELEASE-INSTALLERS]

One each for Mac, Windows and Linux, plus the website. After v0.10.0, also the VST3 installers: Perception Modular, for other DAWs [STUDIO-VST]. ❌ source code in a release. ❌ any installer missing. Sign and notarize wherever possible ([RELEASE-SIGNING]); for an unsigned one, the notes say how to open it.

## Steps

1. **`/ci-prep`.** Skip only if the diff is docs-only or `make ci` passed on this exact HEAD; say why in the PR body.
2. **`/submit-pr`.** PR exists → update its body. ❌ closing keywords (`fixes #n`): issues close in step 7 only.
3. **Watch CI:** `gh pr checks <pr> --watch`; on failure `gh run view <id> --log-failed`, then fix the **root cause** via `fix-bug`, one failure per agent, files locked.
   - ❌ reruns, skipped or weakened tests, loosened thresholds, lint `allow`s, `continue-on-error`. A flake is a bug: fix it before merging.
   - CI has three phases: checks (cached build) → tests with coverage, in parallel → coverage gate. Mixed or missing → fix the workflow first.
4. **Squash merge** on green with every sign-off: `gh pr merge <pr> --squash --delete-branch`, then `git checkout main && git pull`. ❌ red, pending or skipped checks; ❌ admin overrides.
5. **`/release-review`** of all of `main` HEAD against the last tag. Regression → branch off `main`, fix it with a pinning test, back to step 1. ❌ tagging a known regression, or any commit but the one reviewed.
6. **Tag**, once `make _issue-graph` passes [PLAN-INDEX-GRAPH] and every sign-off is on this HEAD:
   - Newest tag: `git ls-remote --tags --sort=-v:refname origin 'v*' | head -1`. Minor for features, patch for fixes only.
   - `git tag vX.Y.Z && git push origin vX.Y.Z` starts `release.yml`: it builds and proves the installers, publishes exactly those files and releases the website.
   - Can't push tags → same workflow by hand, while `main` is still the signed commit [RELEASE-DISPATCH]: `gh api -X POST repos/Nimblesite/perception/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[tag]=vX.Y.Z'`
   - Notes: `gh release edit vX.Y.Z --notes-file <notes.md>` (Added / Changed / Fixed, spec IDs cited).
7. **`/verify-release`.** Then report: PR, merge commit, review verdict, sign-offs (name, SHA), tag, release URL, issues verified.

## 🤖 Pi: use, never trust

- `zai/glm-5.4` or `kimi-coding/k3.1-pro` only. First `pi auth check --model <id>`; on a 429, switch models.
- One file-scoped task each, under `timeout`; read its log. ❌ commits, pushes, stash/reset/checkout, gate edits, suppressions, weakened tests.
- It registers on TMC as `PerceptionPi<N>` and locks before editing. Silent, or editing unlocked files → kill it, revert its work, relaunch narrower.
- Review its whole diff and fix every defect yourself: lint clean, nothing dropped, no suppressions or swallowed errors, no unasked behaviour change, nothing outside its area.
- Afterwards remove its TMC registration and log model, date and result in `~/Documents/Code/PiNotes`.

One branch, one worktree. Never kill a VS Code process.
