---
name: update-docs
description: Brings Perception's docs, mostly the website docs, in line with the code and the messaging brief. Fixes wrong and stale facts first, runs every documented step, cuts fluff, and structures each page concept → examples → screenshots. Use when the user says "update docs" or "fix the docs", after a feature lands, and from /submit-pr before every push.
---
# Update Docs 📝

🎯 Accuracy first: wrong docs are bugs. Fluff second, style last. 📣 Read [the Perception messaging brief](<../../../docs/messaging/perception messaging.md>) first; every word follows it.

**Scope:** the branch's diff (`git diff origin/main...HEAD --stat`): each changed behaviour needs its page. Standalone: everything since the docs last changed. **Mostly** the website, `src/studio/website/src/` (`learn/` tracks, modules, proofs and reference, the homepage, the blog); then `README.md`, `docs/specs/`.

1. 🔎 **Facts** from the code, never memory:
- **Modules, parameters and proofs:** the module sources and their proof files, never memory
- **Commands:** `make help`; **versions:** `gh release view --json tagName`
   Wrong → fix. Removed → delete. Not shipped → `🚧 not released yet` or remove
2. ✅ **Run every step** exactly as written: every patch, module example and build step works on the released build. A failing step is a doc bug or a `/fix-bug`
3. 🧱 **Each page:** the concept in 1–3 sentences, then real examples with real output, then screenshots or video where there is UI (descriptive `alt`), then rules
4. ✂️ **Cut** filler ("seamlessly", "robust", "powerful", "leverage", "simply", "comprehensive"), hedges and repetition. Numbers over adjectives
5. 🌐 **Light audit** of changed pages: title and meta description, links, headings, `alt` text. `make -C src/studio/website build` passes
6. 📋 Commit with explicit paths; report facts fixed, steps run, pages changed
