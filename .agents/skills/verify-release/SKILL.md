---
name: verify-release
description: After a Perception release, tests every open issue the release may have fixed against the RELEASED tagged source, logs the evidence on each issue, and closes only the ones that pass. Use after a release goes live, or when the user says "verify the release", "close fixed issues", or "check tickets against the release".
---

# Verify Release

Issues close only on evidence from the **released** Perception: the `v$V` source archive. A working-tree build or a locally built compiler proves nothing: its evidence is void and the issue stays open.

## 1. Install the release

```
V=$(gh release view --json tagName -q .tagName | sed 's/^v//')
mkdir -p /tmp/perception-$V && cd /tmp/perception-$V
gh release download v$V --repo Nimblesite/perception --archive tar.gz
tar -xzf *.tar.gz --strip-components 1
BIN=$(scripts/osprey-compiler.sh) && "$BIN" --version
```

The release is the tagged source ([REPO-SPLIT]), built with the released Osprey compiler that `scripts/osprey-version` pins. **Prove what you're testing:** `scripts/osprey-compiler.sh`, run in the extracted tree, is what CI and `make` build with: it checks the download's SHA-256 and the binary's version against the pin, and fails on a mismatch. Paste its version line. If it fails, 🛑 stop and report. The Osprey that Homebrew or the VS Code extension installed is not part of the release: ❌ test with it or compare it to the pin. Every `make` run happens in `/tmp/perception-$V`, never in this checkout.

## 2. Collect candidates

Open issues touched since the previous tag: those referenced in PRs or commits between the two tags (`git log v<prev>..v$V`, `gh pr list --state merged --search "merged:>=<prev-date>"`), plus any open issue whose area the diff touched. Skip nothing because it looks unrelated.

## 3. Test each issue against the release

- Reproduce using the issue's own **Steps To Reproduce** and acceptance criteria, exactly, with the release.
- Run the pinning test named in the fix PR, and confirm it exists on the release tag (`git show v$V:<path>`). No pinning test means the fix isn't verified: write one, land it through the `release` skill, and leave the issue open.
- Repeat with permutations: the original input plus variants (other inputs, edge sizes, platforms) where the issue allows.

## 4. Log evidence on the issue (always, pass or fail)

```
gh issue comment <n> --body-file <file>
```

The comment holds:
- **Version tested:** the pasted version proof from step 1, OS, and install channel
- **Steps:** the exact commands and UI actions
- **Inputs:** the repo or fixture, and its commit
- **Observed:** the actual output, figures and screenshots, not "works"
- **Verdict:** ✅ fixed in X.Y.Z / 🔴 still reproduces in X.Y.Z

## 5. Close or keep

- ✅ Close only when every step passed on the released version: `gh issue close <n> --reason completed`.
- 🔴 Keep it open, add the `regression` label if the issue was said to be fixed, and feed it into the next `release` loop.
- ❌ Closing via PR keywords, closing without a version-stamped evidence comment, or closing on a dev build's result.

Pi agents may run repros; their evidence counts only after you rerun it yourself on the release (see `release` → Pi agents).

Report: version tested, issues closed, issues still open with the reason.
