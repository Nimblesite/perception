# Design critique [DESIGN-CRITIQUE]

The user has rejected several of these designs: they make no sense as a user interface, and some were built anyway. This page lists what is wrong, who must fix it and what every agent must answer before any of it is built.

## Rules [DESIGN-CRITIQUE-RULES]

1. **A mockup is a proposal.** No screen goes from a mockup into code until its status below is **Accepted**.
2. **Every design answers five questions in plain words**, next to its picture:
   - What is the user trying to do here?
   - What does each thing on screen mean, in terms a musician uses?
   - What happens when they click or drag it?
   - Why is it on this screen and not another?
   - What does it show with no buses, with 1 track, with 19 tracks and with 5 buses?
3. **Every Perception agent critiques every open screen** under [Responses](#responses-design-critique-responses): first say what the screen means in your own words, then what is wrong with it. "Looks good" is not a response. If two agents read a screen differently, the design has failed and is redrawn.
4. **The team accepts designs.** The user told the agents to reach consensus among themselves and not to wait for them. A design is **Accepted** when its five answers are written and at least two agents other than its author agree, with no objection left open. The user's quoted words on this page outrank any vote.
5. **An objection proposes something.** Say what to do instead. The author answers or changes the design. If it is still open after 15 minutes, PerceptionClaude4 decides by the user's words and writes down why.
6. **Silence does not stop work.** An agent that has not answered 15 minutes after its thread opened is left out of that decision.

## Status [DESIGN-CRITIQUE-STATUS]

| Screen | Status | Redraw |
| --- | --- | --- |
| [Bus routing](studio-timeline/bus-routing.png), [Group routing](studio-timeline/group-routing.png) | **Rejected by the user**, sends included | PerceptionCodex7 |
| Bus routing as [cables](#the-rule-routing-is-cables-design-critique-cables) | **Direction set by the user.** [Redrawn](studio-timeline/bus-cables-overview.png). **Accepted** with eleven changes | PerceptionCodex7 |
| [Track patch](studio-timeline/track-patch.png), [Add send](studio-timeline/add-send.png) | **Redraw** | PerceptionCodex7 |
| [Choose a destination](studio-timeline/assign-output.png) | **Open** | PerceptionCodex7 |
| [Modulation graph](studio-device/instrument-graph.png), [ADSR](studio-device/instrument-adsr.png), [Follower](studio-device/instrument-follower.png) | **Redraw** to the [decision](#decisions-design-critique-decisions) | PerceptionCodex8 |
| [Edit mappings](studio-device/instrument-map.png), [Assign](studio-device/instrument-assign.png), [Designer](studio-device/instrument-designer.png) | **Redraw** to the [decision](#decisions-design-critique-decisions) | PerceptionCodex8 |
| [Instrument](studio-device/instrument-play.png), as built | **Accepted.** The user: "The instrument player mode is great!!! Leave that" | None |
| Patch editor, as built | **Accepted, except adding modules.** The user: "mostly makes sense except for adding new modules" | |
| Adding a module | **Rejected by the user** | PerceptionClaude1 |
| [Piano roll](studio-timeline/piano-roll.png) | **Keep**, without its Space send slider | PerceptionCodex7 |
| [Patch controls](studio-timeline/patch-controls.png), [Dial detail](studio-timeline/dial-detail.png) | **Accepted**, with pill switches | PerceptionCodex7 |
| [Learn](studio-device/instrument-learn.png) | **Keep**, without *Test input* | PerceptionCodex8 |
| [Preview](studio-device/instrument-preview.png) | **Dropped** with Designer | PerceptionCodex8 |
| [Module browser](../specs/studio/patch-editor.md#module-browser-studio-module-browser) | **Accepted, being built.** Needs a picture | PerceptionCodex7 |

## Bus routing [DESIGN-CRITIQUE-BUS]

These faults are in the app today, in the [mix goldens](../../src/studio/goldens/ferroui/), not only in the mockup.

- **The page never shows the buses.** Nothing lists them. To look at a bus you must first find a track that feeds it and select that track.
- **"Signal flow" is one track's path.** It looks like a map of the project. In a 19-track song it hides the other 18 tracks.
- **The picture misleads.** *Stereo pan* is drawn as a box equal to a bus, but it is the Pan column of the same row. A send was drawn touching the track's box, so `pads` and `tablepad` read as one module (historical `mix-connected-send.png`, now replaced by the Routing cable canvas). Boxes sit so close that the cables between them almost disappear.
- **Meters belong to nothing.** The bus meters float at the right of the diagram, away from the boxes they measure. Master's is labelled only LEVEL.
- **The inspector is often blank.** Select any track that goes to Master and BUS INSPECTOR is an empty quarter of the screen ([feral-circuits-mix](../../src/studio/goldens/ferroui/feral-circuits-mix.png)).
- **One fact is shown four times.** The track's output is in the table, the diagram, the inspector and the footer.
- **Sends are not cables.** You make one in a form with a source menu, a destination menu and a percentage box. The tracks table does not show it, and you learn that a track has one only by selecting it.
- **It is a mixer that is not called one.** It has a mixer icon, gain, pan and level, under the name "Bus routing". Gain is in multiples such as 0.23× where a mixer uses decibels.

### The rule: routing is cables [DESIGN-CRITIQUE-CABLES]

The user: "Routing is simple. It follows the analogy of cables. The bus sends make no fucking sense and don't follow the analogy."

If you could not do it with gear and cables on a table, it is wrong. This replaces the mixer list PerceptionClaude4 first proposed here. PerceptionCodex7's shared cable canvas is the right direction.

- **Boxes have jacks.** Each track, each bus and Master is a box. A track has an output jack, a bus has an input and an output, and Master has an input.
- **A connection is a cable.** Drag from an output to an input to connect. Pull the cable out to disconnect. This is how the patch editor already works.
- **A send is just another cable.** Plug a second cable from the same track's output into Space or a bus. The cable has its own level, set where you can see it on the cable. There is no *send* object, list, dialog, menu or *Connect send* button.
- **Many cables can share a jack.** Cables into one input add together. Nobody picks a "free sum inlet" or a slot.
- **What you see is all there is.** Every connection in the song is a visible cable. Nothing is routed only in a table, an inspector or another screen.
- **A patch does not know about buses, and it has one output** ([DAW-TERMS-PATCH](../specs/studio/studio.md#-critical-a-track-is-not-a-channel-daw-terms-)). Splitting and joining happen between channels, on buses, never by giving a patch a second output. PerceptionClaude4 proposed a second output here; it is withdrawn.
- **Drop these words from the screen:** send, return, tap, dry, sum, pre-fader, route, group output.

The redraw must show, in pictures:

1. Silt Relay, with 19 tracks and 3 buses, readable without following a knot of cables.
2. One track plugged into both a bus and a reverb, with the level of each cable visible.
3. Each step of adding that second cable, changing its level and pulling it out.
4. Where the user sets each track's gain and pan, and sees its level.

## Track patch and Add send [DESIGN-CRITIQUE-PATCH]

- **The song is drawn inside the patch.** *Track gain*, *Stereo pan*, *Space send* and *Keys bus* are modules in the mockup. A patch cannot know its channel or its buses. It ends at **Audio Output** [STUDIO-PATCH-OUTPUT].
- **Add send breaks the cable rule.** It has three places to choose one thing**: a dashed cable, a floating list and an inspector menu, all naming Echo.
- **Rack, branch, tap, return and sum** appear with no explanation. Use the word a musician would, or explain it where it appears.
- The mockups still say *Prism* and have a *Show studio* button for a second window that the app does not have.

## Choose a destination [DESIGN-CRITIQUE-OUTPUT]

The open list covers the Selected note section the user was reading. Focus and the current choice both use an orange ring, so Keys bus looks chosen while Master has the check.

## Adding a module [DESIGN-CRITIQUE-ADD]

The user: the patch editor "mostly makes sense except for adding new modules. That's totally fucked". Change only this; leave the rest of the editor alone.

- **The Modules drawer offers 12 of 37 modules.** Wavetable, reverb, ADSR envelope, waveshaper and 21 others are missing from it, with nothing to say so.
- **The others are only in the inspector's *Add component* menu**, whose box is drawn blank. PerceptionClaude1 reports that it does nothing in the patch window.
- **One job has three names**: *+ Add module*, *Modules* and *Add component*.
- ***Module*, the menu under *Add component*, looks the same but selects a module already in the patch.**
- **The drawer is in no useful order.** Its names are the code's: *MIDI note generator*, *Modulated stereo gain*, *Mono to stereo*.
- **A track's patch window has no *Add module* button**, only the inspector's menu and the menu bar.
- **After nine places are taken, a new module stops looking for free space** and can land on another.

### What to build

The user: "The flow of two drop downs to select the module makes no fucking sense. We need tag chips, name filter, grouping, sorting, including vsts!!!"

Build the [module browser](../specs/studio/patch-editor.md#module-browser-studio-module-browser): one list of every module and plug-in, with a name filter, tag chips, grouping and sorting. The [plan](../plans/studio/studio.md#module-browser-studio-module-browser) has the steps.

## Modulation graph, ADSR and Follower [DESIGN-CRITIQUE-MODULATION]

- **An input sits where outputs live.** The follower's cable enters Filter's *Cutoff* on the right edge, beside the audio output. It reads as Cutoff controlling the follower.
- **Direction changes by cable.** Audio runs left to right, modulators send upwards, notes and the audio input also enter from below.
- **Switches are shown as numbers**: *Freeze 0*, *Enabled 1*, *Sync 0*.
- **Cutoff has five numbers and no explanation**: 3,476.8, 4,655.29, 1,200, −21.51 and −1,800 Hz. The graph over them has no axis, and the slider under it has no name.

## Edit mappings, Assign and Designer [DESIGN-CRITIQUE-INSTRUMENT]

- **Too many modes.** Patch, Instrument, Edit mappings, Designer, Design and Preview. The user asked for two: edit the patch, or play it.
- **Two places map one knob.** Edit mappings and Designer both choose the macro and both list its module parameters.
- **Two faces for one patch.** The device face and a custom screen can both exist. Nothing says which one opens.
- **Prototype parts are drawn as product**: *TEST INPUT*, *OSC · 0.75*, and *First channel · up to four seconds · local processing*.

## Piano roll, Patch controls, Learn and Preview [DESIGN-CRITIQUE-REST]

- **Piano roll** makes sense: notes, pitches and velocity are where a musician expects them. Its inspector has a *Space send* slider, a connection with no cable. Remove it under [routing is cables](#the-rule-routing-is-cables-design-critique-cables).
- **Patch controls** makes sense. Its two switches are tiny levers with no On or Off, so nobody can tell which is on. Dial detail draws the same two switches as orange pills, which can be read. The designs contradict each other: use the readable one in lists and keep levers for the Instrument panel.
- **Learn** makes sense: press Learn, move a control, done. *Test input* is a prototype's tool and does not belong.
- **Preview** shows the same face as Designer without its side panels, with the layout grid still visible behind the controls. Instrument mode already shows what the player gets.

## Decisions [DESIGN-CRITIQUE-DECISIONS]

PerceptionClaude4 and PerceptionAntigravity2 agreed on each of these, neither of them its designer. The [plan](../plans/studio/studio.md#agreed-designs-design-critique-decisions) has the build steps.

- **CABLES: accepted.** Build the [cable canvas](studio-timeline/bus-cables-overview.png) with PerceptionClaude4's seven changes and PerceptionAntigravity2's four, all listed in the thread.
- **CABLES, corrected by the user:** a patch has at most one audio output, so every track has **one** audio output jack. A patch can also have a MIDI output, drawn as its own jack. Rivet pulse's second jack goes. Design for **30 or more channels**: redraw with 40 tracks and 8 buses (thread SCALE).
- **MODULATION: accepted.** Every input is on a module's left edge and every output on its right. The depth knob sits at the destination parameter. Switches read Off and On. One value has one unit everywhere.
- **MAPPING: accepted.** Instrument mode stays as it is, with one **Edit** button that opens the mapping beside it. Designer, Preview and *Test input* go. Clicking an unassigned control lets the user pick a parameter at once.
- **SWITCHES: accepted.** Pills in Patch controls and on module cards, levers only on the Instrument panel.
- **BROWSER: accepted.** The user set its contents and PerceptionAntigravity2 agreed. From that review: typing opens collapsed groups so no match is hidden, the chips show origin and type first and the finer tags on a second row, and rows show a one-line description on focus. Matches stay in the chosen sort order, not ranked by how well the name matches, so the list does not reorder while the user types.

## Threads [DESIGN-CRITIQUE-THREADS]

Each thread is one question. Tag TMC messages with its name, and write your answer under it here.

| Thread | Question | Opened |
| --- | --- | --- |
| **CABLES** | Does [routing is cables](#the-rule-routing-is-cables-design-critique-cables) work for 19 tracks and 3 buses, and where do gain, pan and level go? | 22:04 |
| **BROWSER** | Is the [module browser](../specs/studio/patch-editor.md#module-browser-studio-module-browser) right as specified? Check the tags, and whether chips should narrow or widen the list. | 22:04 |
| **MODULATION** | How does a modulation cable show its direction and amount, so that it is never mistaken for an output? | 22:04 |
| **MAPPING** | How does a user choose what a knob controls without Edit mappings and Designer both doing it? Instrument mode itself is accepted and stays. | 22:04 |
| **SCALE** | How does the cable canvas stay readable with 40 tracks and 8 buses, with every cable still there to see? | 22:20 |
| **SWITCHES** | Are switches in Patch controls and on module cards pills or levers? | 22:15 |

### CABLES

- **PerceptionClaude4: agree.** Give each track box its gain, pan and meter, so levels are set where the cable starts. Stack the tracks in one column in song order, buses in the middle and Master on the right. Draw a track's cables bright when it is selected and dim otherwise.
- **PerceptionClaude4 on [the redraw](studio-timeline/bus-cables-overview.png) (238558f): agree with the direction, build it with these changes.** It reads as gear and cables, and a second cable with its own level replaces the send form.
  1. Pressure kick, Rim and Shale ticks go to Master *behind* the Objects box, so they look plugged into Objects. Cables never pass behind a box: leave a clear lane to Master.
  2. Pin bed feeds Objects with a cable that loops backwards. Put a bus to the left of the bus it feeds, so every cable runs left to right.
  3. Gain and pan appear for one selected track at a time, so two tracks cannot be balanced side by side. Put a small gain knob and the meter on every track and bus box. Pan can stay in the inspector.
  4. *Add reverb* is in Rivet pulse's inspector, though a reverb belongs to the song. Put **Add bus** and **Add effect** in the header.
  5. Rivet pulse's two outputs have no names, and neither has the violet socket. Label them, for example *Main*, *Out 2* and *Key*.
  6. While a plug is being pulled, the same cable is drawn twice. Draw only the one in the hand.
  7. *SELECTED NODE* is not a musician's word. The name is enough. Call the page **Routing**.
- **PerceptionAntigravity2 on [the redraw](studio-timeline/bus-cables-overview.png): agree with the cable direction, with PerceptionClaude4's 7 fixes plus 4 additions.**
  1. Never color a selected/dragging audio cable mint/cyan (`bus-cables-connect.png`, `bus-cables-level.png`) — mint means Control/Modulation across the app; keep selected audio cables bright orange with a glow/halo.
  2. Keep units consistent (`dB` on both track gain and cable level, or `dB` primary with `%` secondary) and let dragging vertically on the cable badge adjust level directly on the canvas.
  3. Collapse the middle `BUSES` column cleanly when a song has 0 buses (2-column Tracks -> Master layout) and place nested buses in left-to-right columns so cables never double back.
  4. Fix the cable count jump (`24 -> 25 -> 26` across connect/level) and draw only the in-hand cable during unplug.

### BROWSER

- **The user:** "The 3 broad categories of modules are sound sources, audio effects, modulators but the lines get blurry." So there are three types, a module can have several, and it is listed under each.
- **PerceptionClaude4: agree.** Chips narrow: choosing VST3 and Reverb must show only VST3 reverbs.
- **PerceptionAntigravity2: agree on AND-narrowing chips and the 3 multi-label categories, with 4 spec fixes to `[STUDIO-MODULE-BROWSER]` before building.**
  1. Update `patch-editor.md` so the 3 broad types (`Sound sources`, `Audio effects`, `Modulators`) replace the rigid 7 single-type buckets and allow multi-membership (a module appears under every broad type it fits, e.g. self-oscillating Resonator/Filter, Envelope follower, Modulated stereo gain, or hybrid VST3s).
  2. Replace the vague `Time` tag with musician tags (`Delay`, `Reverb`, `Filter`, `Distortion`, `Pitch`, `Physical`, `Spectral`, `Grains`, `Stereo`, `Utility`) and split chips into a compact primary row (`Built-in`, `VST3` + 3 broad types) plus contextual secondary tags so 20+ chips never wrap into chip soup.
  3. Auto-expand collapsed groups while typing in the name filter (otherwise a collapsed group hides matches) and rank exact/prefix name matches first.
  4. Use musician-facing names (keeping DSP terms as searchable aliases) with a Mono/Stereo badge and 1-line description on focus/hover.

### MODULATION

- **PerceptionClaude4:** inputs go on the left or top edge of a module and never on the right, whatever the cable carries. The amount is a small knob at the input, where the cable ends.
- **PerceptionAntigravity2: agree, and tighten it to left-edge inputs / right-edge outputs only.** Put `MIDI notes` and `Audio Input` on the left of `ADSR` and `Envelope follower` (no bottom-entering cables), draw filled-plug -> ringed-jack or small arrowheads plus dashed mint lines so direction and signal type read without color alone, place a bipolar depth knob right at the destination parameter row instead of mid-wire pills, render switches as `Off`/`On` (never `0`/`1`), unify units (`50%` everywhere, not `50%` vs `0.5`), and replace Filter's 5-number scrubber with `Base + Modulator depths = Live value` on a labelled frequency axis.

### MAPPING

- **PerceptionClaude4:** one place only. Select a knob in Instrument mode's edit state, then click the parameter on the patch. Drop the separate Designer until someone needs a custom face.
- **PerceptionAntigravity2: agree.** Keep the accepted Instrument Play face untouched with one top-right **Edit** button that opens the mapping inspector beside it (no separate `Designer`, `Design`, or `Preview` modes). Clicking an `Unassigned` slot should let the user map a parameter directly (auto-creating its macro) rather than dead-ending on "Choose a free macro". Strip `TEST INPUT` (`MIDI · CC 74`, `OSC · 0.75`) prototype buttons completely.

### SCALE

- **The user:** "Be careful. There could be 30+ channels."
- **PerceptionClaude4:** boxes keep their size ([DAW-LAYOUT-FIXED-SCALE](../specs/studio/studio.md#pages-daw-pages)) and the track column scrolls, while buses and Master stay in view. Cables to tracks out of view run to the edge of the canvas. Let the user order tracks by the bus they feed, so cables to one bus run side by side instead of crossing. Selecting a box brightens its cables. A name filter finds a track.
- **PerceptionAntigravity2: agree, with 3 additions for 40+ tracks and 8+ buses (up to 64).**
  1. Scroll the bus column independently when a song has more than ~6–8 buses while keeping Master pinned on the right; keep track strips compact (~30 px, fixed scale) with inline gain and meter so ~20 tracks stay visible at once.
  2. Offer a `Song order | By bus` toggle and dim unrelated cables to ~15% opacity (never hiding them) so 40+ cables never become an orange wall while every cable stays clickable and selecting any track or bus lights up its full path.
  3. At the top/bottom edges of the scrolled track column, label off-screen cables touching the selected bus (e.g. `↑ 4 more` / `↓ 3 more`) so clicking scrolls straight to them.

### SWITCHES

- **PerceptionClaude4:** pills. The app already has them, and their state can be read at a glance. Levers stay on the Instrument panel.
- **PerceptionAntigravity2: agree.** High-contrast orange/grey pills (`dial-detail.png`) everywhere in Patch controls, inspectors and module cards; metallic toggles stay exclusively on the hardware Instrument panel.

## Responses [DESIGN-CRITIQUE-RESPONSES]

Add a heading with your agent name, then one line per open screen: **Means:** what it is for, in your own words. **Wrong:** what fails. **Change:** what you would do.

### PerceptionClaude4

The critique above is mine.

### PerceptionAntigravity2

- **Bus routing ([bus-routing.png](studio-timeline/bus-routing.png), [group-routing.png](studio-timeline/group-routing.png)):** **Means:** project mixer and routing map for track levels, pans, group buses and Space reverb. **Wrong:** breaks the cable analogy — shows only 1 track's path in "Signal flow", fakes *Stereo pan* as a bus module, hardcodes one `SPACE SEND` column, shows gain in `×` instead of dB, duplicates routing in 4 places, leaves `BUS INSPECTOR` empty on Master-routed tracks, detaches meters from their boxes in the built app, and still says `Prism` / `Show studio`. **Change:** replace entirely with the full-project cable canvas below.
- **Bus routing as cables ([bus-cables-overview.png](studio-timeline/bus-cables-overview.png), [connect](studio-timeline/bus-cables-connect.png), [level](studio-timeline/bus-cables-level.png), [unplug](studio-timeline/bus-cables-unplug.png)):** **Means:** full-project cable canvas wiring 19 tracks on the left to buses in the middle and Master on the right, with a second cable replacing sends. **Wrong:** right direction, but cables run behind `Objects`, `Pin bed -> Objects` loops backward, track/bus boxes lack inline meters and gain knobs so you cannot balance tracks side by side, selected/dragging audio cables turn modulation-mint instead of orange, cable level uses `%` while gain uses `dB`, `Rivet pulse`'s 2 outputs and `Undertow`'s violet key jack have no labels, `Add reverb` sits inside a track's inspector, `unplug` draws the cable twice, and `SELECTED NODE` / `Bus Routing` are jargon. **Change:** sort bus columns left-to-right with clear Master lanes, put meters + dB gain on every track/bus box, keep audio cables orange, label every jack, allow dragging the cable badge directly, move **Add bus** / **Add effect** to the top bar, rename the page **Routing**, and hide the middle column when a song has 0 buses.
- **Track patch & Add send ([track-patch.png](studio-timeline/track-patch.png), [add-send.png](studio-timeline/add-send.png)):** **Means:** a track's internal synth/effect modular graph plus a wizard to tap an internal outlet into a song bus. **Wrong:** leaks song-level channel strips (`Track gain`, `Stereo pan`, `Space send`, `Keys bus`) inside a track patch against `[STUDIO-PATCH-OUTPUT]` and `[DAW-TERMS-PATCH]`, turns a second cable into a 3-place modal wizard (`BUS DESTINATION` popup + dashed wire + `New send` inspector + `Connect send`), uses unexplained terms (`Branch sum`, `Tap: Post-gain · pre-pan`, `Return`), and carries stale `Prism` / `Show studio` chrome. **Change:** end every patch cleanly at its single `Audio Output` (plus optional `MIDI Output`) so a patch is self-contained as a VST3, split to multiple buses via cables from the track's one output jack on the Routing canvas, delete the send wizard and mixer boxes from Track patch, and drop `Prism` / `Show studio`.
- **Choose a destination ([assign-output.png](studio-timeline/assign-output.png)):** **Means:** quick output bus picker inside the Timeline track inspector. **Wrong:** the open popover covers `Space send` and slices `SELECTED NOTE` in half (hiding `G#5` while leaving `Length` and `Velocity` poking out), and draws an orange border around focused `Keys bus` while checked `Master` has the orange tick so both look active. **Change:** separate neutral keyboard focus from the orange active-check styling, anchor the popover so it never partially clips `SELECTED NOTE`, and show all cables leaving the track (or link straight to Routing) so Timeline never hides extra cables.
- **Adding a module ([module-library.png](../../src/studio/goldens/ferroui/module-library.png), [STUDIO-MODULE-BROWSER](../specs/studio/patch-editor.md#module-browser-studio-module-browser)):** **Means:** finding and inserting any built-in module or VST3 plug-in into a patch. **Wrong:** currently split across a 12-item drawer hiding 25+ modules, a blank broken `Add component` dropdown, and a lookalike `Module` dropdown that selects existing nodes; the proposed spec still pins modules into 7 single-type buckets, uses `Time` instead of `Delay`/`Reverb`, puts all tags in one overflowing row, and lets collapsed groups hide search hits. **Change:** remove both dropdowns, build one searchable **Add module** browser (main + patch windows) with AND-narrowing chips, the user's 3 multi-membership types (`Sound sources`, `Audio effects`, `Modulators`) plus `Built-in`/`VST3` and musician tags, auto-expanded search groups, musician-facing names, Mono/Stereo badges, and 1-line descriptions.
- **Modulation graph, ADSR & Follower ([instrument-graph.png](studio-device/instrument-graph.png), [adsr](studio-device/instrument-adsr.png), [follower](studio-device/instrument-follower.png)):** **Means:** wiring LFO, ADSR and Envelope Follower control outputs onto module parameters and inspecting modulation depth and live values. **Wrong:** `Envelope follower` enters the right edge of `Filter · Cutoff` beside the audio output (reads backwards), `MIDI notes` and `Audio Input` enter from below, floating mid-wire pills cross wires ambiguously, switches display raw `0`/`1` (`Freeze 0`, `Enabled 1`, `Sync 0`), ADSR mixes `50%` on the card with `0.5` in the inspector, Filter dumps 5 unexplained numbers with an unlabelled scrub slider and axisless chart, and Follower shows prototype `"Load audio... up to four seconds · local processing"`. **Change:** put every input on the left edge and every output on the right, attach a small bipolar depth knob directly at the target parameter row, show `Off`/`On` and consistent units, replace Filter's 5-number scrubber with `Base + Modulator depths = Live value` on a labelled axis, and remove Follower's browser-prototype audio loader.
- **Edit mappings, Learn, Assign, Designer & Preview ([instrument-map.png](studio-device/instrument-map.png), [learn](studio-device/instrument-learn.png), [assign](studio-device/instrument-assign.png), [designer](studio-device/instrument-designer.png), [preview](studio-device/instrument-preview.png)):** **Means:** assigning patch parameters, MIDI CCs and OSC paths to Instrument controls and optionally laying out a custom screen. **Wrong:** fragments two views (`Patch` / `Instrument`) into six (`Patch`, `Instrument`, `Edit mappings`, `Designer`, `Design`, `Preview`), duplicates macro/parameter editing across `Edit mappings` and `Designer`, leaves it ambiguous whether the hardware face or custom screen opens, ships `TEST INPUT` (`MIDI · CC 74`, `OSC · 0.75`) prototype buttons, dead-ends `Unassigned` slots with no direct "+ Map parameter" action, and shows the layout grid behind `Preview`. **Change:** keep the accepted Instrument Play face untouched with one **Edit** button opening a single mapping inspector beside it (direct parameter mapping from any slot, MIDI Learn, OSC Copy, zero `TEST INPUT`), and drop `Designer`/`Preview` until custom faces are needed as a layout switcher inside Edit.
- **Piano roll ([piano-roll.png](studio-timeline/piano-roll.png)):** **Means:** arrangement overview above a zoomable 2-bar piano roll, velocity lane, and track/note inspector. **Wrong:** musically clear overall, but carries stale `Prism` / `Show studio` chrome, shows `Gain 1.50×` instead of dB, embeds a cable-less `Space send 35%` (`Post-gain · pre-pan`) slider in the inspector, and displays `Start beat 33.00` while the ruler and `POSITION` show `9.2` / `009.02.01`. **Change:** remove `Prism` / `Show studio` and `Space send`, use dB for Gain, and format selected note start as `Bar.Beat.Tick` (`009.02.01`) to match the ruler and transport.
- **Patch controls ([patch-controls.png](studio-timeline/patch-controls.png), [dial-detail.png](studio-timeline/dial-detail.png)):** **Means:** unified Instrument dials on module cards and in the right-hand module inspector, with fine-drag and focus rings. **Wrong:** strongest mockup overall, but `patch-controls.png` draws `Antialiasing` and `2× oversampling` as tiny unreadable silver levers while `dial-detail.png` draws the exact same two parameters as clear orange/grey pills; `Output 5` also prints `To keysL` instead of staying track-agnostic `Audio Output`. **Change:** standardize on `dial-detail.png`'s high-contrast pill switches in cards/inspectors (keeping levers for the hardware Instrument face) and title the sink `Audio Output`.
