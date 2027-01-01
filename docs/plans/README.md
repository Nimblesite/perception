# Plan index [PLAN-INDEX]

🎯 **[Plans](#plans-the-backlog-plan-index-plans) are the backlog. [GitHub issues](#issues-the-bugs-plan-index-issues) are bugs.** [Choose one](../../.agents/skills/choose-work-item/SKILL.md) [PLAN-INDEX-CHOOSE]:

- **A feature (the default):** the highest unclaimed plan, worked until the **whole feature** is finished, its bugs included.
- **A constellation of bugs:** the linked bugs around the highest unclaimed issue, ended by fixing the **root cause** they share. ❌ One bug at a time.

## Plans: the backlog [PLAN-INDEX-PLANS]

Most important first. One section of the Studio plan is one feature.

| # | Plan | Why it comes here |
|---|---|---|
| 1 | [Installers](studio/studio.md#installers-release-installers) | 🛑 Nobody can install Studio: no release is published, so on 31 December 2026 the installer links and the [download page](https://perceptionsynth.studio/download/) answered 404. CI builds and tests all three installers; what remains is merging [PR #60](https://github.com/Nimblesite/perception/pull/60) and running [`/release`](../../.agents/skills/release/SKILL.md). Signing does not hold it up |
| 2 | [Project file](studio/studio.md#project-file-daw-project) | Preserve external edits during autosave, manual Save and file refresh (#70, #69, #74) |
| 3 | [Real-time play](studio/studio.md#real-time-play-daw-transport-live) and [continuous playback](studio/studio.md#continuous-playback-and-the-device-queue-studio-routing-audio-studio-routing-sessions-studio-routing-continuous-studio-routing-throughput-studio-routing-grains) | A DAW that drops out is useless. Start with cold-start dropouts; latency is deferred |
| 4 | [Envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) and [clips](studio/studio.md#midi-clips-daw-clips) | Show live knob values and which placements share an edit. Check seeks and fader moves (#67, #71, #72) against the [editor design](../designs/studio-timeline/clips-and-envelopes.png) |
| 5 | [Reference checks](studio/studio.md#reference-mix-checks-daw-reference), [analysis](studio/studio.md#analysis-and-mix-advice-daw-analysis), [Spectral Goldens](studio/spectral-goldens.md) and [dynamics, buses and EQ](studio/studio.md#dynamics-buses-and-eq-daw-dynamics-daw-mix-bus-daw-mix-bus-eq) | Flag unexpected track silence on the Timeline [DAW-ANALYSIS-TRACK-SILENCE]. Verify reference isolation (#78) and true peak in Studio. Check the vocal entrance at bar 52, the last growl at bar 108 and the drop dynamics |
| 6 | [Live Play on Windows](studio/studio.md#arrangements-synth-arrangement) | The Windows app cannot play songs live |
| 7 | [Window layout](studio/studio.md#window-layout-daw-layout-fill), [patch windows and routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) and [review regressions](studio/studio.md#native-review-regressions-daw-pages-regressions) | Most user reports are here |
| 8 | [Plug-in data](studio/plugin-data.md) | A song is stuck when its VST3 is replaced by a newer version. Do step 1 early: songs saved before it can't name a plug-in that has gone missing |
| 9 | [Incremental builds](ci/builds.md) | Speeds up every other plan |
| 10 | [One graph](studio/studio.md#one-graph-daw-graph) and [controls while playing](studio/studio.md#controls-while-playing-daw-mix-drag) | Under routing, buses and live controls |
| 11 | The rest of the [Studio plan](studio/studio.md), in its own order | Instruments, prompting, OSC, singing and commands |
| 12 | [Released Osprey only](repo-split/released-osprey.md) and [guarantees upstream](synth/guarantees-upstream.md) | Upkeep, partly awaiting Osprey releases |
| 13 | [Advanced synthesis](synth/advanced.md) | Once the DAW is dependable |
| 14 | [Perception Modular](studio/studio.md#perception-modular-as-a-vst3-plug-in-studio-vst) | The VST3 for other DAWs. No release after v0.10.0 ships without its installers |
| 15 | [Pocket Orchestra](orchestra/pocket-orchestra.md) | A separate product, played into Studio over OSC |
| ⏸️ | [Perception device](device/device.md) | Waits for the user to lift stabilisation mode |
| ✅ | [One engine](synth/one-engine.md) | Done. Delete once a release proves it |

Delete a finished, proven plan with its row.

## Issues: the bugs [PLAN-INDEX-ISSUES]

Every open issue has one row, under its GitHub label (`showstopper`, `critical`, `high`; no label means normal). Add the label and the row together. Only [`/verify-release`](../../.agents/skills/verify-release/SKILL.md) closes an issue and removes its row.

| Priority | Means |
|---|---|
| Showstopper | It loses someone's work, or stops people getting or using Perception |
| Critical | The sound is wrong, or a control does nothing |
| High | It hampers everyday use, or slows all other work |
| Normal | Everything else, and fixes waiting for a check on a release |

🗺️ `make _issue-graph` lists the constellations and draws [the graph](https://perceptionsynth.studio/learn/issues/).

### Showstoppers [PLAN-INDEX-SHOWSTOPPER]

| Issue | Why it is here | Plan |
|---|---|---|
| [#70](https://github.com/Nimblesite/perception/issues/70) Saving overwrites a song changed outside Studio | Silent data loss | [project file](studio/studio.md#project-file-daw-project) |

### Critical [PLAN-INDEX-CRITICAL]

| Issue | Why it is here | Plan |
|---|---|---|
| [#97](https://github.com/Nimblesite/perception/issues/97) Playback jitters and drags at heavy passages | The renderer falls behind at the same bars on every play. Likely cause found, fix in progress | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#95](https://github.com/Nimblesite/perception/issues/95) An unmuted track goes silent again | One click toggled mute several times, and an old copy of the file could undo it. The fix is on the release branch: check it in the release | [project file](studio/studio.md#project-file-daw-project) |
| [#72](https://github.com/Nimblesite/perception/issues/72) Moving a control sends envelopes and the reference track back to their start | Any fader move while playing from mid-song breaks the song. A fix is ticked in the plan: check the reference track part | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#71](https://github.com/Nimblesite/perception/issues/71) Play from exactly on an envelope point starts with NaN | An invalid number goes to the sound engine. A fix is ticked in the plan | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#77](https://github.com/Nimblesite/perception/issues/77) Switching off Audio Output does nothing | A switch that lies about the sound | [routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#78](https://github.com/Nimblesite/perception/issues/78) A reference track ignores its own patch | Its Gain and Enabled do nothing. Close to #77 | [reference](studio/studio.md#reference-mix-checks-daw-reference) |
| [#88](https://github.com/Nimblesite/perception/issues/88) Space doesn't start and stop the song | The most used key in a DAW does nothing | [commands](studio/studio.md#human-centred-ui-daw-human) |
| [#89](https://github.com/Nimblesite/perception/issues/89) Every action needs a shortcut, every element a context menu | The user's top ask. The menu is the fallback and shows the keys | [commands](studio/studio.md#human-centred-ui-daw-human) |
| [#87](https://github.com/Nimblesite/perception/issues/87) The Routing page is unusable on a big song | Cards cover each other and the knobs do nothing. Needs a new design, agreed first. Ends #62 too | [routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#84](https://github.com/Nimblesite/perception/issues/84) The LFO's Retrigger dial can't be turned | Every note restarts the LFO, so on short notes you can't hear it | [modulators](studio/studio.md#modulator-modules-daw-modulators) |
| [#19](https://github.com/Nimblesite/perception/issues/19) The audio worker reports more sound played than time passed | After a stall the playhead runs ahead | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |

### High [PLAN-INDEX-HIGH]

| Issue | Why it is here | Plan |
|---|---|---|
| [#96](https://github.com/Nimblesite/perception/issues/96) There is no Solo button | Hearing one track takes a mute on every other, and as many presses to undo. The user's ask, next after the History page | [commands](studio/studio.md#human-centred-ui-daw-human) |
| [#85](https://github.com/Nimblesite/perception/issues/85) The Timeline has no visible zoom | A long song is too small to read or edit. The user asked for this one early | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#94](https://github.com/Nimblesite/perception/issues/94) Several tracks can't be selected and changed together | Muting or unmuting a whole song takes a click a track. The user asked for all tracks at once | [commands](studio/studio.md#human-centred-ui-daw-human) |
| [#91](https://github.com/Nimblesite/perception/issues/91) The header's Track patch button is redundant | Timeline and Bus routing should be a two-way toggle: pressing a track already opens its patch | [patch windows](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#92](https://github.com/Nimblesite/perception/issues/92) Errors are loose red text | They can't be opened, understood or copied. One list, with details to copy | [patch windows](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#93](https://github.com/Nimblesite/perception/issues/93) "Unknown event kind 13" when typing over a canvas | The app's native package is older than its window host | [patch windows](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#69](https://github.com/Nimblesite/perception/issues/69) Show edits made to the open song outside Studio | The other half of #70 | [project file](studio/studio.md#project-file-daw-project) |
| [#74](https://github.com/Nimblesite/perception/issues/74) Working files are written beside the song | A song should be one file | [project file](studio/studio.md#project-file-daw-project) |
| [#90](https://github.com/Nimblesite/perception/issues/90) The clip buttons are in the wrong place | Needs a new design, agreed with #87's | [clips](studio/studio.md#midi-clips-daw-clips) |
| [#86](https://github.com/Nimblesite/perception/issues/86) Matching an envelope to a recording is a bare list | It needs a source track selector and a value selector, one match for each envelope | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#67](https://github.com/Nimblesite/perception/issues/67) Knobs don't move with the sound | Automation is invisible | [envelopes](studio/studio.md#midi-clip-envelopes-daw-midi-envelopes) |
| [#66](https://github.com/Nimblesite/perception/issues/66) An LFO's modulation is invisible | Shares #67's signals | [modulators](studio/studio.md#modulator-modules-daw-modulators) |
| [#75](https://github.com/Nimblesite/perception/issues/75) OSC input fails with "port 9000 in use" | No OSC control until the next Play | [OSC](studio/studio.md#osc-daw-osc) |
| [#82](https://github.com/Nimblesite/perception/issues/82) "Quit Perception Studio" in the menu does nothing | The fix may belong in osprey-native | [patch windows](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#81](https://github.com/Nimblesite/perception/issues/81) The wheel or trackpad doesn't scroll the arrangement's tracks | Reported twice: hits any song with many tracks. The host's scrolling is merged but not released; needs the same package update as #93 | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#64](https://github.com/Nimblesite/perception/issues/64) Dragging the patch canvas pans wrongly | Every patch, at every zoom | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#65](https://github.com/Nimblesite/perception/issues/65) Zoom smoothly with two fingers | Same canvas code as #64 | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#62](https://github.com/Nimblesite/perception/issues/62) The Routing page can't be read, zoomed or rearranged | Unusable on a real song. After #64 and #65 | [routing](studio/studio.md#patch-windows-and-routing-interactions-daw-pages-patch-window) |
| [#79](https://github.com/Nimblesite/perception/issues/79) The Gain card reads 137.3 dB and runs off the card | A wrong number on a common module | [patch controls](studio/studio.md#patch-controls-and-chrome-daw-controls-dial-daw-pages-strip) |
| [#23](https://github.com/Nimblesite/perception/issues/23) Releasing a Mix fader nears the frame budget | Measure it: moved to the background in 0.9.0 | [controls while playing](studio/studio.md#controls-while-playing-daw-mix-drag) |
| [#44](https://github.com/Nimblesite/perception/issues/44) Play takes 671–1514 ms to start | ⏸️ Latency tuning is deferred until the user asks [DAW-TRANSPORT-LIVE-LATENCY] | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#42](https://github.com/Nimblesite/perception/issues/42) A shipped song's sub track is silent | Needs a listen before the cable goes back | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#76](https://github.com/Nimblesite/perception/issues/76) Builds and tests take many minutes | Slows everything else here | [builds](ci/builds.md) |
| [#26](https://github.com/Nimblesite/perception/issues/26) The guarantees gate passes with unchecked calls | 127 calls were still open in 0.9.0 | [guarantees](synth/guarantees-upstream.md) |

### Normal [PLAN-INDEX-NORMAL]

| Issue | State | Plan |
|---|---|---|
| [#83](https://github.com/Nimblesite/perception/issues/83) Studio always opens Broken Circuitry; reopen last project and add Recent Projects | To do | [project file](studio/studio.md#project-file-daw-project) |
| [#80](https://github.com/Nimblesite/perception/issues/80) No splitter between the patch canvas and the module panel | To do | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#68](https://github.com/Nimblesite/perception/issues/68) No splitter between the arrangement and the piano roll | To do, with #80 | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#73](https://github.com/Nimblesite/perception/issues/73) Tempo labels overlap | To do | [tempo changes](studio/studio.md#tempo-changes-daw-tempo-changes) |
| [#63](https://github.com/Nimblesite/perception/issues/63) The prompt box ignores the design system | To do | [prompting](studio/studio.md#prompting-prompt-box) |
| [#14](https://github.com/Nimblesite/perception/issues/14) Scrolling the song overview doesn't move the play marker | Dragging works; scrolling awaits [osprey-native#40](https://github.com/Nimblesite/osprey-native/issues/40) | [window layout](studio/studio.md#window-layout-daw-layout-fill) |
| [#45](https://github.com/Nimblesite/perception/issues/45) A release's source archive has placeholder files | One GitHub setting. Matters less now releases are installers | [released Osprey](repo-split/released-osprey.md) |
| [#61](https://github.com/Nimblesite/perception/issues/61) The overview and markers can't be dragged while playing | Fixed in `cffe7691`; check it on the release | [real-time play](studio/studio.md#real-time-play-daw-transport-live) |
| [#28](https://github.com/Nimblesite/perception/issues/28) Song patches have no instrument controls | Songs fixed in 0.9.0; test completed in PR #60 | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#29](https://github.com/Nimblesite/perception/issues/29) The instrument panel fills gaps with "Unassigned" | Check on the release | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#30](https://github.com/Nimblesite/perception/issues/30) The instrument panel says STUDIO | Check on the release | [instrument face](studio/studio.md#instrument-face-studio-instrument-face) |
| [#39](https://github.com/Nimblesite/perception/issues/39) Modules can't be added from the patch window | Check on the release | [module browser](studio/studio.md#module-browser-studio-module-browser) |
| [#40](https://github.com/Nimblesite/perception/issues/40) Patch modules are too big, with no pan or zoom | Check it on the release, after #64 | [patch layout](studio/studio.md#patch-layout-studio-patch-layout) |
| [#38](https://github.com/Nimblesite/perception/issues/38) Website films play with no sound | Check live site | None |
| [#34](https://github.com/Nimblesite/perception/issues/34) The front page doesn't show the Instrument view | Check live site | None |
| [#31](https://github.com/Nimblesite/perception/issues/31) Instrument screenshots repeat the same panel | Check live site | None |
| [#35](https://github.com/Nimblesite/perception/issues/35) Module filters scroll sideways on a phone | Check live site | None |
| [#33](https://github.com/Nimblesite/perception/issues/33) The modules page doesn't show formulas | Check live site | None |
| [#36](https://github.com/Nimblesite/perception/issues/36) Learn mixes tutorials with reference | Check live site | None |
| [#37](https://github.com/Nimblesite/perception/issues/37) Website copy reads like an engineering blog | Check live site | None |
| [#32](https://github.com/Nimblesite/perception/issues/32) Blog posts need search optimisation | Check live site | None |

## The graph [PLAN-INDEX-GRAPH]

`make _issue-graph` runs Osprey's [generator](https://github.com/Nimblesite/osprey/blob/main/docs/specs/ecosystem/IssueGraph.md) into `target/issue-graph`, and fails until this page agrees with GitHub. Every release publishes the graph on the website, where a disagreement only warns.
