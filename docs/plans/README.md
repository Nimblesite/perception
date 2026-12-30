# Plan index [PLAN-INDEX]

What gets worked on next in Perception: every plan and every open GitHub issue, most critical for the product first. [`/choose-work-item`](../../.agents/skills/choose-work-item/SKILL.md) and [`/factory`](../../.agents/skills/factory/SKILL.md) read this page first and take the highest line nobody has claimed.

🗺️ **[The issue graph](https://perceptionsynth.studio/plans/graph.svg)** draws the same issues with their priorities and links, as they stood at the last website release. `make _issue-graph` draws them as they are now.

## Rules [PLAN-INDEX-RULES]

- **Order:** all showstoppers, then critical issues, then the [plans](#plans-plan-index-plans) from the top, with a high issue taken before the plan its row names. Normal issues come last.
- **An issue's label is its priority.** `showstopper`, `critical` or `high` on GitHub; no label means normal. The graph reads the label, and this page adds the order and the reason.

| Priority | Means |
|---|---|
| Showstopper | It loses someone's work, or stops people getting or using Perception |
| Critical | The sound is wrong, or a control does nothing |
| High | It gets in the way of everyday use, or slows all other work |
| Normal | Everything else, and fixes waiting for a check on a release |

- **Every open issue has one row here**, under its own priority. A new issue gets its label and its row in the same change.
- **Issues close only through [`/verify-release`](../../.agents/skills/verify-release/SKILL.md)**, which also removes the row.
- A plan whose items are all done and proven is deleted, with its row.

## The graph [PLAN-INDEX-GRAPH]

Osprey's [issue graph generator](https://github.com/Nimblesite/osprey/blob/main/docs/specs/ecosystem/IssueGraph.md) draws it. `scripts/issue-graph.sh` runs that tool from Osprey's source at the version in `scripts/osprey-version`; nothing of it is copied here. The script then compares this page with GitHub and names every issue with a missing, extra or wrongly placed row (`scripts/plan-index.mjs`).

- **At a desk:** `make _issue-graph` writes `target/issue-graph/graph.svg` and `graph.json`, and fails until this page agrees with GitHub.
- **In a release:** the website workflow (`pages.yml`), which every release starts, draws the graph again and publishes it. There a disagreement is only a warning, so a new issue never holds up a release.

## Showstoppers [PLAN-INDEX-SHOWSTOPPER]

🛑 **Nobody can install Perception Studio.** No release has been published, so on 31 December 2026 both installer links and the [download page](https://perceptionsynth.studio/download/) answered 404. The installers are built and tested in CI; what remains is merging [PR #60](https://github.com/Nimblesite/perception/pull/60) and running [`/release`](../../.agents/skills/release/SKILL.md). Signing makes them open without a warning, but does not hold the release up. Plan: [installers](studio/studio.md#installers-release-installers).

| Issue | Why it is here | Plan |
|---|---|---|
| [#70](https://github.com/Nimblesite/perception/issues/70) Saving overwrites a song changed outside Studio | Silent data loss | [project file](studio/studio.md#project-file-daw-project) |

## Critical [PLAN-INDEX-CRITICAL]

| Issue | Why it is here | Plan |
|---|---|---|
| [#72](https://github.com/Nimblesite/perception/issues/72) Moving a control sends envelopes and the reference track back to their start | Any fader move while playing from mid-song makes the song wrong. A fix is ticked in the plan: check the reference track part | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#71](https://github.com/Nimblesite/perception/issues/71) Play from exactly on an envelope point starts with NaN | An invalid number goes to the sound engine. A fix is ticked in the plan | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#77](https://github.com/Nimblesite/perception/issues/77) Switching off Audio Output does nothing | A switch that lies about the sound | [routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#78](https://github.com/Nimblesite/perception/issues/78) A reference track ignores its own patch | Its Gain and Enabled do nothing. Close to #77 in the code | [reference](studio/studio.md#reference-mix-checks-daw-reference) |
| [#19](https://github.com/Nimblesite/perception/issues/19) The audio worker reports more sound played than time passed | After a stall the playhead is ahead of what is heard | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |

## High [PLAN-INDEX-HIGH]

| Issue | Why it is here | Plan |
|---|---|---|
| [#69](https://github.com/Nimblesite/perception/issues/69) Show edits made to the open song outside Studio | The other half of #70. Do it straight after | [project file](studio/studio.md#project-file-daw-project) |
| [#74](https://github.com/Nimblesite/perception/issues/74) Working files are written beside the song | A song should be one file | [project file](studio/studio.md#project-file-daw-project) |
| [#67](https://github.com/Nimblesite/perception/issues/67) Knobs don't move with the sound | You can't see what automation does | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#66](https://github.com/Nimblesite/perception/issues/66) An LFO's modulation is invisible | A patch hides what drives its sound. Shares #67's signals | [modulators](studio/studio.md#modulator-modules-daw-modulators) |
| [#75](https://github.com/Nimblesite/perception/issues/75) OSC input fails with "port 9000 in use" | OSC control stops working until the next Play | [OSC](studio/studio.md#osc-daw-osc) |
| [#82](https://github.com/Nimblesite/perception/issues/82) "Quit Perception Studio" in the menu does nothing | A Mac app that will not quit. The fix may belong in osprey-native | [patch windows](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#81](https://github.com/Nimblesite/perception/issues/81) The wheel doesn't scroll the arrangement's tracks | Any song with many tracks | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#64](https://github.com/Nimblesite/perception/issues/64) Dragging the patch canvas pans wrongly | Every patch, at every zoom | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#65](https://github.com/Nimblesite/perception/issues/65) Zoom smoothly with two fingers | Same canvas code as #64 | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#62](https://github.com/Nimblesite/perception/issues/62) The Routing page can't be read, zoomed or rearranged | A main page is unusable on a real song. After #64 and #65 | [routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#79](https://github.com/Nimblesite/perception/issues/79) The Gain card reads 137.3 dB and runs off the card | A wrong number on a common module | [patch controls](studio/studio.md#patch-controls-and-chrome-daw-controls-dial-daw-pages-strip) |
| [#23](https://github.com/Nimblesite/perception/issues/23) Releasing a Mix fader nears the frame budget | Moved to the background in 0.9.0; needs measuring | [controls while playing](studio/studio.md#controls-while-playing-daw-mix-drag) |
| [#44](https://github.com/Nimblesite/perception/issues/44) Play takes 671–1514 ms to start | Felt on every Play. ⏸️ Latency tuning is deferred until the user asks [DAW-TRANSPORT-LIVE-LATENCY] | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#42](https://github.com/Nimblesite/perception/issues/42) A shipped song's sub track is silent | People judge the app by its songs. Needs a listen before the cable goes back | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#76](https://github.com/Nimblesite/perception/issues/76) Builds and tests take many minutes | Slows every other line on this page | [builds](ci/builds.md) |
| [#26](https://github.com/Nimblesite/perception/issues/26) The guarantees gate passes with unchecked calls | 127 calls were still open in 0.9.0 | [guarantees](synth/guarantees-upstream.md) |

## Normal [PLAN-INDEX-NORMAL]

| Issue | State | Plan |
|---|---|---|
| [#80](https://github.com/Nimblesite/perception/issues/80) No splitter between the patch canvas and the module panel | To do | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#68](https://github.com/Nimblesite/perception/issues/68) No splitter between the arrangement and the piano roll | To do, with #80 | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#73](https://github.com/Nimblesite/perception/issues/73) Tempo labels overlap | To do | [tempo changes](studio/studio.md#tempo-changes-daw-tempo-changes) |
| [#63](https://github.com/Nimblesite/perception/issues/63) The prompt box ignores the design system | To do | [prompting](studio/studio.md#prompting-prompt-box) |
| [#14](https://github.com/Nimblesite/perception/issues/14) Scrolling the song overview doesn't move the play marker | Dragging works; scrolling waits for [osprey-native#40](https://github.com/Nimblesite/osprey-native/issues/40) | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#45](https://github.com/Nimblesite/perception/issues/45) A release's source archive has placeholder files | One GitHub setting. Releases are now installers, so it matters less | [released Osprey](repo-split/released-osprey.md) |
| [#61](https://github.com/Nimblesite/perception/issues/61) The overview and markers can't be dragged while playing | Fixed in `cffe7691`; check it on the release | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#28](https://github.com/Nimblesite/perception/issues/28) Song patches have no instrument controls | Songs fixed in 0.9.0; its test is completed in PR #60 | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#29](https://github.com/Nimblesite/perception/issues/29) The instrument panel fills gaps with "Unassigned" | Check it on the release | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#30](https://github.com/Nimblesite/perception/issues/30) The instrument panel says STUDIO | Check it on the release | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#39](https://github.com/Nimblesite/perception/issues/39) Modules can't be added from the patch window | Check it on the release | [module browser](studio/studio.md#module-browser-studio-module-browser) |
| [#40](https://github.com/Nimblesite/perception/issues/40) Patch modules are too big, with no pan or zoom | Check it on the release, after #64 | [patch layout](studio/studio.md#patch-layout-studio-patch-layout) |
| [#38](https://github.com/Nimblesite/perception/issues/38) Website films play with no sound | Check the live site | None |
| [#34](https://github.com/Nimblesite/perception/issues/34) The front page doesn't show the Instrument view | Check the live site | None |
| [#31](https://github.com/Nimblesite/perception/issues/31) Instrument screenshots repeat the same panel | Check the live site | None |
| [#35](https://github.com/Nimblesite/perception/issues/35) Module filters scroll sideways on a phone | Check the live site | None |
| [#33](https://github.com/Nimblesite/perception/issues/33) The modules page doesn't show formulas | Check the live site | None |
| [#36](https://github.com/Nimblesite/perception/issues/36) Learn mixes tutorials with reference | Check the live site | None |
| [#37](https://github.com/Nimblesite/perception/issues/37) Website copy reads like an engineering blog | Check the live site | None |
| [#32](https://github.com/Nimblesite/perception/issues/32) Blog posts need search optimisation | Check the live site | None |

## Plans [PLAN-INDEX-PLANS]

Most critical first. The Studio plan is one file, so its sections are ranked separately.

| # | Plan | Why it comes here |
|---|---|---|
| 1 | [Installers](studio/studio.md#installers-release-installers) | Without them nobody has the product |
| 2 | [Project file](studio/studio.md#project-file-daw-project) | People's work must be safe (#70, #69, #74) |
| 3 | [Real-time play](studio/studio.md#real-time-play-daw-transport-live) and [continuous playback](studio/studio.md#continuous-playback-and-the-device-queue-studio-routing-audio-studio-routing-sessions-studio-routing-continuous-studio-routing-throughput-studio-routing-grains) | A DAW that drops out is useless. Start with the cold-start dropouts; latency is deferred |
| 4 | [Live Play on Windows](studio/studio.md#arrangements-synth-arrangement) | The Windows app renders songs but cannot play them live |
| 5 | [Envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) and [clips](studio/studio.md#midi-clips-daw-clips) | Core arranging tools, in progress now |
| 6 | [Window layout](studio/studio.md#window-layout-daw-layout-fill), [patch windows and routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) and [review regressions](studio/studio.md#native-review-regressions-daw-pages-regressions) | Most user reports are here |
| 7 | [Incremental builds](ci/builds.md) | Every other plan goes faster |
| 8 | [One graph](studio/studio.md#one-graph-daw-graph) and [controls while playing](studio/studio.md#controls-while-playing-daw-mix-drag) | The foundation under routing, buses and live controls |
| 9 | [Dynamics, buses and EQ](studio/studio.md#dynamics-buses-and-eq-daw-dynamics-daw-mix-bus-daw-mix-bus-eq), [reference checks](studio/studio.md#reference-mix-checks-daw-reference) and [analysis](studio/studio.md#analysis-and-mix-advice-daw-analysis) | Finishing a mix |
| 10 | The rest of the [Studio plan](studio/studio.md), in its own order | Instruments, browsing, prompting, OSC, singing and commands |
| 11 | [Released Osprey only](repo-split/released-osprey.md) and [guarantees upstream](synth/guarantees-upstream.md) | Upkeep, partly waiting for Osprey releases |
| 12 | [Advanced synthesis](synth/advanced.md) | New sounds, once the DAW is dependable |
| 13 | [Perception Modular](studio/studio.md#perception-modular-as-a-vst3-plug-in-studio-vst) | A second product, after the first one ships |
| 14 | [Pocket Orchestra](orchestra/pocket-orchestra.md) | A separate product that plays into Studio over OSC |
| ⏸️ | [Perception device](device/device.md) | Starts only when the user lifts stabilisation mode for it |
| ✅ | [One engine](synth/one-engine.md) | Every item is ticked. Delete it once a release proves it |
