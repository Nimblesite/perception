---
name: choose-work-item
description: Picks and claims the next Perception work item, either a whole feature from docs/plans (the backlog, the default) or a constellation of bugs from GitHub issues. `easy` takes low-hanging fruit (nearly finished features, small bugs); `hard` takes the highest-ranked feature or constellation. Use when the user says "choose work item", "what next", "pick an issue", "next task", or from the factory skill.
argument-hint: "easy | hard [feature | bug]"
---

# Choose work item

`/choose-work-item easy` or `/choose-work-item hard bug`; default `hard feature`. 🛑 **Choose, don't ask.**

🎯 Plans are the backlog; GitHub issues are bugs [PLAN-INDEX-CHOOSE]. Choose one:

- **`feature` (default):** one plan section, worked until the whole feature is finished. Carry on with an unfinished one first.
- **`bug`:** one **constellation**: the bugs that share a root cause, fixed there once. ❌ Picking them off one by one.

## 0. One branch first

🛑 All work goes on ONE feature branch. Skip if a factory run did this already this session.

1. **Find loose work:** `git status --short`, `git stash list`, `git branch --no-merged HEAD`, `git branch -r --no-merged HEAD`, `gh pr list --author @me`.
2. **Pick the branch:** the current feature branch; on `main`, `git switch -c <topic>`.
3. **Merge it in:** commit uncommitted files (explicit paths; another agent's files only after its TMC owner commits them or ignores a 10-minute deadline), pop and commit each stash, `git merge` each unmerged branch keeping both sides' intent; build after each merge.
4. **Prune:** (the captain only, when another agent shares the branch) push, delete every branch now merged (local and remote), close superseded PRs naming the branch that carries them.

## 1. Look

Read the [plan index](../../../docs/plans/README.md) [PLAN-INDEX]: only the list you chose, in its order.

For a bug, `make _issue-graph` first: it lists the constellations, and fails until the index agrees with GitHub (fix the index). Add the issues that share a plan, a file or a symptom but no link, then read the code for the cause they share.

Both lists exhausted → the [factory's quality goal](../factory/SKILL.md#-goal-higher-software-quality).

## 2. Skip

- Anything locked or named by another agent on Too Many Cooks (`status`).
- Generating music: every note is hand-written. Live-playback latency: deferred [DAW-TRANSPORT-LIVE-LATENCY].
- Work another repository must do first: message its agent.
- Bugs already fixed on HEAD: comment the evidence, leave them for `verify-release`.

## 3. Pick

A memory-safety or security hole beats everything. Then:

| | Feature | Constellation |
|---|---|---|
| `hard` | The highest plan | The one with the worst bug; between equals, the one whose root cause ends the most bugs |
| `easy` | The one closest to finished, then stale docs (`/spec-check`) | The smallest root-cause fix, community reports first |

## 4. Claim

- Feature: add `(in progress)` to the section's first open item and commit. You own the whole section.
- Constellation: assign yourself every issue in it and comment the shared cause on each.
- TMC: `lock` the files you expect to touch.

## 5. Finish

Say in one line what you took and why. Bugs go through `/fix-bug`. Run only your own tests; ❌ `make ci`, `make test` or whole-repo suites until `/release`.

- **Feature:** every box ticked, tested, proven where proofs reach, and committed box by box. Its bugs are part of it. Stop short only when blocked, and write why in the plan.
- **Constellation:** the root cause is gone, every bug in it has its own failing-then-passing test, and each issue has the SHA. One that survives had another cause: say so on it.

❌ Closing issues: only `verify-release` does.
