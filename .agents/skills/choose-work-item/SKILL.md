---
name: choose-work-item
description: Picks and claims the next Perception work item from docs/plans and GitHub issues. `easy` takes low-hanging fruit (nearly finished plans, small community issues, docs); `hard` takes the highest-impact fundamental work others wait on. Use when the user says "choose work item", "what next", "pick an issue", "next task", or from the factory skill.
argument-hint: "easy | hard"
---

# Choose work item

`/choose-work-item easy` or `/choose-work-item hard`; default `hard`.

🛑 **Choose, don't ask.** Pick one item, claim it, report it in one line.

## 0. One branch first

🛑 All work goes on ONE feature branch. Skip if a factory run did this already this session.

1. **Find loose work:** `git status --short`, `git stash list`, `git branch --no-merged HEAD`, `git branch -r --no-merged HEAD`, `gh pr list --author @me`.
2. **Pick the branch:** the current feature branch; on `main`, `git switch -c <topic>`.
3. **Merge it in:** commit uncommitted files (explicit paths; another agent's files only after its TMC owner commits them or ignores a 10-minute deadline), pop and commit each stash, `git merge` each unmerged branch keeping both sides' intent; build after each merge.
4. **Prune:** (the captain only, when another agent shares the branch) push, delete every branch now merged (local and remote), close superseded PRs naming the branch that carries them.

## 1. Gather candidates

📌 **Read the [plan index](../../../docs/plans/README.md) first [PLAN-INDEX].** It ranks every plan and open issue by how critical it is for the product, and its order beats the scoring in step 3, which only breaks ties. `make _issue-graph` draws the open issues and fails while the index disagrees with GitHub: fix the index before choosing.

```sh
gh issue list --repo Nimblesite/perception --state open --limit 200 \
  --json number,title,labels,author,createdAt,comments,reactionGroups,body
grep -rc '^\s*- \[ \]' docs/plans    # open plan items
grep -rc '^\s*- \[x\]' docs/plans    # done plan items
```

Drop anything another agent has locked or named on Too Many Cooks (`status`).

Candidates also come from the [factory's quality goal](../factory/SKILL.md#-goal-higher-software-quality): dead or duplicate code, lax lints, doc drift, unanswered issue sentiment, slow paths or CI, avoidable spend, stale packages, coverage or mutation gaps, unproved code, UI/UX defects, unclear docs, stale SEO metadata.

## 2. Filters

- **Safety first:** an open memory-safety or security issue, or a `showstopper`/`critical` label, beats everything.
- ❌ generating music: every note is hand-written ([AGENTS.md](../../../AGENTS.md)).
- ❌ live-playback latency tuning: deferred [DAW-TRANSPORT-LIVE-LATENCY].
- ❌ items that need another repository (ospreylang, Osprey Native) to change first: message its agent instead.
- ❌ items already fixed: reproduce on `main` HEAD first. Fixed but open → comment the evidence, leave it for `verify-release`.

## 3. Score

**`easy`**, highest first: plans ≥80% ticked with ≤3 small items left; community issues (author not `MelbourneDeveloper` or a bot) with a clear repro and a local fix under ~200 lines; wrong or stale docs in the website or `learn/` pages or specs (`/spec-check`); one-file bugs. Tie-break: oldest community issue, then most 👍.

**`hard`**, highest first: blockers other issues, plans, agents or users wait on (count `gh search issues "#<n>" --repo Nimblesite/perception`, "blocked by" lines, TMC requests); fundamental work: Studio, song-renderer or synth architecture, the FerroUI host, audio-path correctness, porting the legacy C++ VST3 worker to Osprey. Tie-break: most items unblocked, then most 👍 and comments.

## 4. Claim

- Issue: `gh issue edit <n> --add-assignee @me` and comment "Working on this."
- Plan item: append `(in progress)` and commit.
- TMC: `lock` the files you expect to touch.

## 5. Report and start

One line: the item, the mode, why it won. Bugs go through `/fix-bug`; the rest straight to work. Mid-item, run only its own test or repro; when done, run the tests for the touched code once. ❌ `make ci`, `make test` or whole-repo suites: they run once, in `/release`. Done = tested and committed; tick the plan item or comment the SHA on the issue. ❌ closing issues: only `verify-release` closes them.
