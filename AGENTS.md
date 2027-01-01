# AGENTS.md 🎛️

**Perception:** the transparent modular DAW in Osprey: Perception Studio (DAW + modular patch editor), song renderer, FerroUI host, VST3 worker (temporary, isolated), Perception Modular (one patch as a VST3, planned), website. 🌐 <https://perceptionsynth.studio/>

## 📐 Formal verification first
- 🏗️ **Correct by construction** [SYNTH-DSP-PROOFS-RULES] (`docs/specs/synth/dsp.md`). Five rules, no exceptions:
  1. **The definitions ARE the code**, or generate it. ❌ proofs about a handmade model, copy or simplification of the code passed off as proofs of the code. **Osprey first, Lean second:** prove the Osprey itself; only where that's impossible, define and prove it in Lean and GENERATE the Osprey from it: a `.lean` formula file in `src/synth/src`, theorems in `src/proofs/synth/exact` [SYNTH-DSP-PROOFS-GENERATED]
     - 🏷️ **A proof about a handmade model that isn't compiled into a module is marked `EXPLANATORY ONLY`**, with a note saying why it can't generate the code. It lives in `src/proofs/synth/Explanatory.lean` and never counts as a proof of Perception
     - ⚖️ **Every proof MUST match the actual code, or say exactly where and why it doesn't. In most cases ONE IS WRONG:** find out which, say so, and fix it. Code wrong → fix the code, test first. Proof wrong → fix or delete the proof. ❌ leave a mismatch unexplained
  2. **Proofs are directly on those definitions**, for every input, no axioms, replayed in [Osprey's proof kernel](https://www.ospreylang.dev/docs/proofs/formal-verification/) (`make _synth-proofs`, `make _generated-proofs`); compiled code via [IR→Lean](https://www.ospreylang.dev/spec/irtolean/) (`make _ir-lean-proofs`). ❌ chosen inputs dressed up as a theorem, ❌ a theorem that only repeats the code, ❌ an assumption the code doesn't meet
  3. **Every proof passes [Mutant Kit](https://github.com/Nimblesite/mutantkit)'s bullshit detector** (`make _proof-mutants`; `mutantkit fake-check`: REAL, never FAKE or UNDECIDED), and `mutantkit run` covers the whole proof and test suite for a high mutation score that only goes ⬆️ [SYNTH-DSP-PROOFS-MUTANTS]. Survivor = hole: strengthen the theorem or stop claiming it. ❌ a new or changed proof without its mutants run
  4. **Statements come from academic research**, cited by paper, section and equation next to the theorem. ❌ properties pulled out of your arse
  5. **Every module's doc comment points to its proof and its academic paper** wherever they exist, and says plainly when there is no proof yet
- Tests cover only what proofs can't
- 🎯 **Goldens are change detectors, not oracles**, until proven. Judge changed output against the exact signal (spectral analysis, exact arithmetic, proofs); keep the more correct, regenerate the golden. ❌ revert code to match a golden

## 🎛️ Project
- 🎼🚫 **Music is hand-written.** ❌ scripted or generated notes, patterns, arrangements or project files; every note in `src/studio/tracks/` is composed by hand. Use ollama models good at writing music
- 🧵 **A track is not a channel** [DAW-TERMS] (`docs/specs/studio/studio.md`): track = one patch: at most one audio output, optional MIDI output, also works alone as a self-contained VST3; channel = audio stream (stereo or more inside); bus = channel with no track
- 🔇 **Samples: this repo is public.** ❌ commit, push or upload anything ripped from someone else's song, or DAW library sounds (Ableton's included), edited or not. Every committed recording has its origin and licence in [the sample credits](src/studio/tracks/samples/README.md), in the same commit. Git ignores audio: `git add -f` only a credited file
- 🎚️ `@osprey/synth` lives in `src/synth`; `@osprey/signal-flow` comes from the registry (`scripts/packages/osprey.lock`)
- 🧪 `make ci` = compiler, canary, website. `make test` = canary: Studio's host-free journeys, ARC song renderer
- 🚫 **GPUI is banned. FerroUI is the only legal UI host** [DAW-HOST-FERROUI]: no GPUI host, build, test, script or fallback, ever. Get it: `brew trust --formula nimblesite/tap/{osprey,osprey-pkg,osprey-native}`, `brew install nimblesite/tap/osprey-native` / `scoop install osprey-native`; run `osprey-native run --host ferroui`. Hosts = kits, never packages
- 🖥️ Apps run headless or windowed, screenshot vs goldens. Windows = WinUI in an MSIX AppContainer
- 📜 Log via the standard Osprey effect package. ❌ logs in the repo root

## 📦 A release is installers [RELEASE-INSTALLERS]
- 🚨 **RELEASE = INSTALLERS: one for Mac, one for Windows and one for Linux.** Nobody using Perception Studio builds it. ❌ a release with any installer missing. ❌ ever upload source code, a source archive or a bundle of the repository to a release
- 🎹 **Plus the VST3 installers:** Perception Modular, the VST3 version of Perception that other DAWs load [STUDIO-VST]. v0.10.0 alone ships without them; every later release must include them
- 🖊️ Sign and notarize with Nimblesite's certificates wherever possible [RELEASE-SIGNING]
- 🌐 The website goes out with every release: its [download page](https://perceptionsynth.studio/download/) gives the installers. [How](docs/specs/ci/ci.md)

## 🐦 Osprey
- 🚫 C++ banned: new code is Osprey only. ❌ write or grow C/C++ (the legacy VST3 worker included)
- 🚀 Synthesis MUST move to the GPU wherever it makes sense: seize every opportunity to use Osprey's GPU capabilities ([docs](https://www.ospreylang.dev/spec/0034-gpucomputation/)). Measure against the CPU and judge the sound [SYNTH-GPU] (`docs/specs/synth/gpu.md`)
- ⏱️ Live playback must get faster (device cadence, queue latency) [DAW-TRANSPORT-LIVE-LATENCY], but not now: deferred. ❌ tune it unasked
- 🛠️ Compiler: use what's installed. 1️⃣ the VS Code extension's bundled one (`~/.vscode/extensions/nimblesite.osprey-<version>-<platform>/bin/<platform>/osprey`), 2️⃣ `brew install nimblesite/tap/osprey` (macOS/Linux) or `scoop install osprey` (Windows, [bucket](https://github.com/Nimblesite/scoop-bucket)). ❌ build ospreylang just to run a program. [Install](https://www.ospreylang.dev/docs/installation/)
- 📖 Learn it: [docs](https://www.ospreylang.dev/docs/) · [first app](https://www.ospreylang.dev/docs/my-first-app/) · [types](https://www.ospreylang.dev/docs/types/) · [functions](https://www.ospreylang.dev/docs/functions/) · [operators](https://www.ospreylang.dev/docs/operators/) · [keywords](https://www.ospreylang.dev/docs/keywords/) · [stdlib](https://www.ospreylang.dev/docs/stdlib/)
- ⚡ Effects = how Osprey does I/O and testing: [effects](https://www.ospreylang.dev/docs/effects/)
- ✅ Proofs + bug hunting: [formal verification](https://www.ospreylang.dev/docs/proofs/formal-verification/) · [hunt](https://www.ospreylang.dev/docs/hunt/)
- 🤖 For agents: [Python flavor for AI](https://www.ospreylang.dev/docs/python/for-ai/) · 📜 [language spec](https://www.ospreylang.dev/spec/) · 🏷️ [releases](https://www.ospreylang.dev/docs/releases/)
- 🎛️ Here: [audio synthesis](https://perceptionsynth.studio/learn/) · [reactive signals](https://www.ospreylang.dev/docs/reactive-signals/)

## 🏗️ Workspace
- 📍 Builds run from this checkout alone: the released compiler (`scripts/osprey-compiler.sh`), registry packages laid into the gitignored `src/osprey/packages` (`make packages`), hosts from brew/scoop. ❌ clone, overlay or copy ospreylang. Only exceptions, fetched at a pinned tag by `scripts/osprey-source.sh`: the proof tools, until ospreylang ships a proof kit, and the issue graph generator
- 🎯 `make help` first. 3–7 everyday targets in `Makefile`; rarely used ones start with `_` (`make _synth-vst` runs that recipe from `scripts/make/perception.mk`)
- 🐤 `make test` (`perception.mk canary`) = what ospreylang's CI runs from this repo's `main` on Linux, macOS and Windows. 🔴 Canary broken → fix it here on `main` first
- 🚨 **Released Osprey only** [REPO-SPLIT-DISTRIBUTION] (`docs/specs/ci/osprey-distribution.md`): packages come ONLY from the standard package manager (`osprey-pkg`, packages-api). Hosts come ONLY from brew and scoop (`osprey-native` and its kits). ❌ the compiler tarball's bundled registry, the `packages` kit, or any checkout or copy of ospreylang or osprey-native
- 📌 Need a newer compiler → bump `scripts/osprey-version` to a released tag. ❌ Edit ospreylang files from here
- 🗺️ **[Plan index](docs/plans/README.md) [PLAN-INDEX] = what to do next. Plans are the backlog; GitHub issues are bugs.** New issue → priority label + row, then `make _issue-graph`
- 🧾 Specs + plans live in `docs/`; cite their IDs (`// Implements [GROUP-TOPIC]`). Language specs stay in ospreylang

## 🔒 Safety
- 1️⃣ Memory safety + security first. 0️⃣ tolerance. Attack first
- 🛑 Osprey never panics, aborts or exits: every failure is `Result` or a handled effect. ❌ fake zero/empty values
- 🟥 Red = fail: every tracked program compiles
- 🧹 Run `make lint` routinely: every project checked with `--warnings-as-errors`. ⚠️ Any warning fails CI [CI-LINT]. Fix it; ❌ silence it (`--no-warnings`, `[lints]` downgrades)

## 🧪 Tests
- ✅ E2E use-case tests: many inputs, many interactions, many assertions. Unit tests only when isolation is needed
- 🧪 Test before fix. ❌ weaken, skip or delete a red test
- 💯 coverage aim; `scripts/coverage-thresholds.json` only goes ⬆️
- 🚦 CI = 3 phases, each once: build + check → tests with coverage → coverage gate. ❌ weaken gates, `if:` or timeouts

## ✍️ Code
- 🐛 Duplication + dead code = bugs. Run [deslop](https://deslop.live/docs/for-ai/)
- 📏 Files < 500 LOC, functions < 20 LOC. Pure functions, immutable types, expressions over statements
- 🧹 Osprey: drop every inferable type annotation (Hindley-Milner)
- 📦 Minimize deps. 🚫📦 No build output in git: generate, gitignore, ship as CI artifacts
- 🗺️ Data models in [typeDiagram](https://typediagram.dev/docs/language-reference.html); mermaid, ❌ ASCII art

## 📈 Quality mandate
- 🎯 **Every session leaves the software better than it found it.** Leaner code: dead and duplicated code gone, static analysis one notch stricter, code reshaped to match this file's rules, tools and packages current. Faster and cheaper: profiled hot paths, shorter CI runs, smaller cloud, Supabase, GitHub and AI bills
- 🧪 **Prove it, finish it, ship it clearly.** More coverage, a higher mutation score from extra assertions and input permutations, formal verification ratcheted up wherever it reaches; unfinished work completed; UI/UX defects fixed; specs, plans, tests, code and docs agreeing with each other; user sentiment in GitHub issues answered; website docs simpler and clearer with sharper messaging, SEO tuned to Google Trends and page metadata kept current

## 🤝 Workflow
- 🎯 **Choose one: a feature from the [plans](docs/plans/README.md) (the default) or a constellation of bugs, ended at its root cause [PLAN-INDEX-CHOOSE]. A feature is worked until the WHOLE feature is finished**: every box in its plan section ticked, tested and proven. ❌ hop between plans, or leave a feature half done to pick off issues
- Check off plan items as you go, delete finished plans, and update the index after completing any work
- 🏷️ **TMC names = repo + harness + number** (`PerceptionClaude1`, `PerceptionCodex1`, `PerceptionPi1`): anyone reading TMC must see which repo and which harness an agent is. Register under that name; ❌ names without both
- 🚧 **All agents are the gate ([RELEASE-SIGN-OFF]).** Every agent is officially RESPONSIBLE for regressions and for any weakening of verification, whoever wrote them. Nothing merges for a release or gets tagged without every agent's sign-off on that exact commit, never fewer than 2 ([release skill](.agents/skills/release/SKILL.md))
- 🚢 **ONLY the captain pushes** (holder of the TMC lock `branch:<name>`). Everyone else commits locally and sends the captain the SHA
- ❌ subagents, linked worktrees, git hooks. One checkout
- ⏱️ Heavy CPU runs: `nice` + strict timeouts
- 🤖 Legwork → pi: ONLY `zai/glm-5.4` or `kimi-coding/k3.1-pro`
- 🙅 Never commit as co-author. Never merge PRs
