---
name: choose-work-item
description: Picks and claims the next Perception work item, either a whole feature from docs/plans (the backlog, the default) or a bug from GitHub issues. `easy` takes low-hanging fruit (nearly finished features, small bugs); `hard` takes the highest-ranked feature or bug. Use when the user says "choose work item", "what next", "pick an issue", "next task", or from the factory skill.
argument-hint: "easy | hard [feature | bug]"
---

# Choose work item

`/choose-work-item easy` or `/choose-work-item hard bug`; default `hard feature`.

🎯 **Plans are the backlog; GitHub issues are bugs [PLAN-INDEX-CHOOSE].** Choose one:

- **`feature` (default):** one plan section, worked until the whole feature is finished. Already have an unfinished one? Carry on with it; choose nothing new.
- **`bug`:** one GitHub issue.

🛑 **Choose, don't ask.** Pick one item, claim it, report it in one line.

## 0. One branch first

🛑 All work goes on ONE feature branch. Skip if a factory run did this already this session.

1. **Find loose work:** `git status --short`, `git stash list`, `git branch --no-merged HEAD`, `git branch -r --no-merged HEAD`, `gh pr list --author @me`.
2. **Pick the branch:** the current feature branch; on `main`, `git switch -c <topic>`.
3. **Merge it in:** commit uncommitted files (explicit paths; another agent's files only after its TMC owner commits them or ignores a 10-minute deadline), pop and commit each stash, `git merge` each unmerged branch keeping both sides' intent; build after each merge.
4. **Prune:** (the captain only, when another agent shares the branch) push, delete every branch now merged (local and remote), close superseded PRs naming the branch that carries them.

## 1. Gather candidates

📌 **Read the [plan index](../../../docs/plans/README.md) first [PLAN-INDEX].** It ranks the plans and the issues in two separate lists. Look only at the list you chose; its order beats the scoring in step 3, which only breaks ties. For a bug, run `make _issue-graph` first: it fails while the index disagrees with GitHub, so fix the index before choosing.

```sh
# feature
grep -rc '^\s*- \[ \]' docs/plans    # open plan items
grep -rc '^\s*- \[x\]' docs/plans    # done plan items
# bug
gh issue list --repo Nimblesite/perception --state open --limit 200 \
  --json number,title,labels,author,createdAt,comments,reactionGroups,body
```

Drop anything another agent has locked or named on Too Many Cooks (`status`).

Both lists exhausted → take work from the [factory's quality goal](../factory/SKILL.md#-goal-higher-software-quality): dead or duplicate code, lax lints, doc drift, unanswered issue sentiment, slow paths or CI, avoidable spend, stale packages, coverage or mutation gaps, unproved code, UI/UX defects, unclear docs, stale SEO metadata.

## 2. Filters

- **Safety first:** an open memory-safety or security hole beats everything, whichever list you chose. Among bugs, `showstopper` comes first, then `critical`.
- ❌ generating music: every note is hand-written ([AGENTS.md](../../../AGENTS.md)).
- ❌ live-playback latency tuning: deferred [DAW-TRANSPORT-LIVE-LATENCY].
- ❌ items that need another repository (ospreylang, Osprey Native) to change first: message its agent instead.
- ❌ items already fixed: reproduce on `main` HEAD first. Fixed but open → comment the evidence, leave it for `verify-release`.

## 3. Score

**`easy`**

- Feature: the one closest to finished (≥80% ticked, ≤3 small items left), then wrong or stale docs (`/spec-check`).
- Bug: community issues (author not `MelbourneDeveloper` or a bot) with a clear repro and a local fix under ~200 lines, then one-file bugs. Tie-break: oldest community issue, then most 👍.

**`hard`**: the highest one on the list. Tie-break: what most other plans, issues, agents or users wait on ("blocked by" lines, TMC requests, `gh search issues "#<n>" --repo Nimblesite/perception`), then most 👍 and comments.

## 4. Claim

- Issue: `gh issue edit <n> --add-assignee @me` and comment "Working on this."
- Feature: append `(in progress)` to its plan section's first open item and commit. You own the whole section, not one box.
- TMC: `lock` the files you expect to touch.

## 5. Report and start

One line: the item, the mode, why it won. Bugs go through `/fix-bug`; the rest straight to work. Mid-item, run only its own test or repro; when done, run the tests for the touched code once. ❌ `make ci`, `make test` or whole-repo suites: they run once, in `/release`.

**Done means finished:**

- Feature: every box in its section is ticked, tested and committed, with proofs where they reach. Tick and commit box by box, then go straight to the next box. Bugs in the feature are part of it. Stop short only when what is left is physically blocked: write why in the plan.
- Bug: tested and committed, with the SHA commented on the issue.

❌ closing issues: only `verify-release` closes them.
