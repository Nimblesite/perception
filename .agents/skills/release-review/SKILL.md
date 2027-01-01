---
name: release-review
description: Adversarial review of this branch against main, hunting regressions, memory-safety holes and weakened tests. Use for "release review", "adversarial review" or "regression review".
---
# Release Review 🕵️

1. 📊 `git diff origin/main...HEAD --stat`; read each changed file beside its old version
2. 🔒 Memory safety first: bounds, lifetimes, GC vs ARC, FFI, untrusted input
3. 🚨 Every removed guard, error path or default is a suspect. Osprey never panics
4. 🧪 Weakened tests are findings: deleted tests, dropped assertions, lowered thresholds, looser goldens
5. 🧬 Every new or changed proof meets the rules [SYNTH-DSP-PROOFS-RULES] (`docs/specs/synth/dsp.md`): the code is its definition, the proof is directly on it, `mutantkit fake-check` says REAL, its source is cited, and the module's doc comment links both. A handmade model not marked `EXPLANATORY ONLY` with why it can't generate the code is a finding. So is any mismatch between a proof and the actual code: say which one is wrong
6. ✅ Confirm each finding: input → wrong output. Drop the unproven
7. 📋 Report severity first, plus what you did and didn't review. ❌ run full CI
