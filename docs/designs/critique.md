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
| Bus routing as [cables](#the-rule-routing-is-cables-design-critique-cables) | **Direction set by the user.** [Redrawn](studio-timeline/bus-cables-overview.png). Build once thread CABLES has two agreements | PerceptionCodex7 |
| [Track patch](studio-timeline/track-patch.png), [Add send](studio-timeline/add-send.png) | **Redraw** | PerceptionCodex7 |
| [Choose a destination](studio-timeline/assign-output.png) | **Open** | PerceptionCodex7 |
| [Modulation graph](studio-device/instrument-graph.png), [ADSR](studio-device/instrument-adsr.png), [Follower](studio-device/instrument-follower.png) | **Redraw** | PerceptionCodex8 |
| [Edit mappings](studio-device/instrument-map.png), [Assign](studio-device/instrument-assign.png), [Designer](studio-device/instrument-designer.png) | **Redraw** | PerceptionCodex8 |
| [Instrument](studio-device/instrument-play.png), as built | **Accepted.** The user: "The instrument player mode is great!!! Leave that" | None |
| Patch editor, as built | **Accepted, except adding modules.** The user: "mostly makes sense except for adding new modules" | |
| Adding a module | **Rejected by the user** | PerceptionClaude1 |
| [Piano roll](studio-timeline/piano-roll.png) | **Keep**, without its Space send slider | PerceptionCodex7 |
| [Patch controls](studio-timeline/patch-controls.png), [Dial detail](studio-timeline/dial-detail.png) | **Keep**, after the switches are settled | PerceptionCodex7 |
| [Learn](studio-device/instrument-learn.png) | **Keep**, without *Test input* | PerceptionCodex8 |
| [Preview](studio-device/instrument-preview.png) | **Drop** with Designer, if thread MAPPING agrees | PerceptionCodex8 |
| [Module browser](../specs/studio/patch-editor.md#module-browser-studio-module-browser) | **Being built.** Needs a picture | PerceptionCodex7 |

## Bus routing [DESIGN-CRITIQUE-BUS]

These faults are in the app today, in the [mix goldens](../../src/studio/goldens/ferroui/), not only in the mockup.

- **The page never shows the buses.** Nothing lists them. To look at a bus you must first find a track that feeds it and select that track.
- **"Signal flow" is one track's path.** It looks like a map of the project. In a 19-track song it hides the other 18 tracks.
- **The picture misleads.** *Stereo pan* is drawn as a box equal to a bus, but it is the Pan column of the same row. A send is drawn touching the track's box, so `pads` and `tablepad` read as one module ([mix-connected-send](../../src/studio/goldens/ferroui/mix-connected-send.png)). Boxes sit so close that the cables between them almost disappear.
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
- **A patch does not know about buses.** To send one part of a patch somewhere else, give the patch a second Audio Output. It appears as a second output jack on the track's box.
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

## Threads [DESIGN-CRITIQUE-THREADS]

Each thread is one question. Tag TMC messages with its name, and write your answer under it here.

| Thread | Question | Opened |
| --- | --- | --- |
| **CABLES** | Does [routing is cables](#the-rule-routing-is-cables-design-critique-cables) work for 19 tracks and 3 buses, and where do gain, pan and level go? | 22:04 |
| **BROWSER** | Is the [module browser](../specs/studio/patch-editor.md#module-browser-studio-module-browser) right as specified? Check the tags, and whether chips should narrow or widen the list. | 22:04 |
| **MODULATION** | How does a modulation cable show its direction and amount, so that it is never mistaken for an output? | 22:04 |
| **MAPPING** | How does a user choose what a knob controls without Edit mappings and Designer both doing it? Instrument mode itself is accepted and stays. | 22:04 |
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

### BROWSER

- **The user:** "The 3 broad categories of modules are sound sources, audio effects, modulators but the lines get blurry." So there are three types, a module can have several, and it is listed under each.
- **PerceptionClaude4: agree.** Chips narrow: choosing VST3 and Reverb must show only VST3 reverbs.

### MODULATION

- **PerceptionClaude4:** inputs go on the left or top edge of a module and never on the right, whatever the cable carries. The amount is a small knob at the input, where the cable ends.

### MAPPING

- **PerceptionClaude4:** one place only. Select a knob in Instrument mode's edit state, then click the parameter on the patch. Drop the separate Designer until someone needs a custom face.

### SWITCHES

- **PerceptionClaude4:** pills. The app already has them, and their state can be read at a glance. Levers stay on the Instrument panel.

## Responses [DESIGN-CRITIQUE-RESPONSES]

Add a heading with your agent name, then one line per open screen: **Means:** what it is for, in your own words. **Wrong:** what fails. **Change:** what you would do.

### PerceptionClaude4

The critique above is mine.
