---
name: verify-release
description: After a Perception release, tests every open issue the release may have fixed in the app its RELEASED installers install, logs the evidence on each issue, and closes only the ones that pass. Use after a release goes live, or when the user says "verify the release", "close fixed issues", or "check tickets against the release".
---

# Verify Release

A release is Perception Studio's Mac, Windows and Linux installers ([RELEASE-INSTALLERS]). Issues close only on evidence from **the app those installers install**. A working-tree build proves nothing: its evidence is void and the issue stays open.

## 1. Install the release

```
V=$(gh release view --repo Nimblesite/perception --json tagName -q .tagName)
mkdir -p "/tmp/perception-$V" && cd "/tmp/perception-$V"
gh release view $V --repo Nimblesite/perception --json assets -q '.assets[]|"\(.name) \(.digest)"'   # exactly the .dmg, the setup.exe and the .deb
gh release download $V --repo Nimblesite/perception && shasum -a 256 Perception-Studio-*
hdiutil attach -nobrowse -readonly -mountpoint disk Perception-Studio-macos-arm64.dmg
ditto "disk/Perception Studio.app" "Perception Studio.app" && hdiutil detach disk
plutil -extract CFBundleShortVersionString raw "Perception Studio.app/Contents/Info.plist"
```

- 🛑 Anything but those three files on the release, or a digest or version that does not match: stop and report.
- **Mac:** run `src/studio/bundle-check.sh "/tmp/perception-$V/Perception Studio.app"`, and `spctl --assess --type execute -v` on the app to say whether it is signed and notarized.
- **Windows:** the release run's *Windows installer* job installed, opened, rendered with and uninstalled that very file. Look at its `windows-window` picture.
- **Linux:** the release run's *Linux installer* job installed, opened headless, rendered with and uninstalled that very `.deb`. Look at its `linux-window` picture.
- **Website:** <https://perceptionsynth.studio/download/> is live, and all three of its links download files with the release's digests.

## 2. Collect candidates

Open issues touched since the previous tag: those referenced in PRs or commits between the two tags (`git log v<prev>..v$V`, `gh pr list --state merged --search "merged:>=<prev-date>"`), plus any open issue whose area the diff touched. Skip nothing because it looks unrelated.

## 3. Test each issue against the release

- Reproduce using the issue's own **Steps To Reproduce** and acceptance criteria, exactly, with the release.
- Confirm the pinning test named in the fix PR exists on the release tag and passed in that commit's CI (`git show v$V:<path>`). No pinning test means the fix isn't verified: write one, land it through the `release` skill, and leave the issue open.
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

- ✅ Close only when every step passed on the released version: `gh issue close <n> --reason completed`. Remove its row from the [plan index](../../../docs/plans/README.md) and run `make _issue-graph` [PLAN-INDEX].
- 🔴 Keep it open, add the `regression` label if the issue was said to be fixed, and feed it into the next `release` loop.
- ❌ Closing via PR keywords, closing without a version-stamped evidence comment, or closing on a dev build's result.

Pi agents may run repros; their evidence counts only after you rerun it yourself on the release (see `release` → Pi agents).

Report: version tested, issues closed, issues still open with the reason.
