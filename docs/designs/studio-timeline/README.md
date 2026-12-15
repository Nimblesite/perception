# Perception Studio Timeline and routing [STUDIO-TIMELINE]

These are proposals. Several have been rejected or are being redrawn: check the [design critique](../critique.md) before building from any of them.

## 🚨 Rules every design here must obey [DAW-TERMS]

From the user. The [specification](../../specs/studio/studio.md#-critical-a-track-is-not-a-channel-daw-terms-) is the authority. A picture that breaks one is wrong and gets redrawn.

1. **One track, one patch.** A track is a row on the Timeline. Tracks run top to bottom, and their rolls run left to right.
2. **A patch has at most one audio output**, and optionally one MIDI output. A track box never has two audio output jacks.
3. **A patch also works alone as a self-contained VST3.** Never draw a track, bus, send or Master inside a patch.
4. **A channel is an audio stream**, with left and right or more inside it. Stereo is one channel.
5. **A bus is a channel with no track.** Never draw one on the Timeline or give it notes or a patch. Buses split and join signal across tracks.
6. **Routing is cables.** A send is a second cable with its own level. No send forms, lists or dialogs.
7. **Expect 30 or more channels.** Draw every mixing or routing screen with 40 tracks and 8 buses as well as a small song.
8. **Instrument mode is accepted.** Leave it alone.

The Timeline is a second window of the combined Perception Studio DAW. Select a track to inspect its notes, open its patch, or trace it all the way to the speakers. The three views share the same track and playhead. The current FerroUI host can present the same workspace in its main window until it supports detaching it.

## Running FerroUI window

**This section describes the app as it is today, which is not the agreed design.** The single-destination chooser, the separate Space send, buses called groups, and sends from inside a patch are all to be replaced by cables ([DAW-TERMS-GAPS](../../specs/studio/studio.md), [DAW-MIX-CABLES](../../specs/studio/studio.md#routing-between-channels-is-cables-daw-mix-cables)).

Follow Silt Relay through the piano roll, patch studio, keyboard and bus mixer in the [native screen review](native-review/README.md).

The native Timeline shows keysL in bars 9–10 of *Broken Circuitry: Reassembly*, with G♯5 selected at beat 33 and velocity 75%. The Mix capture follows glow’s dry path through the pads bus, keyed by kick, and its separate 60% Space send. The patch capture shows a saved Delay 6 between the waveshaper and Output 5 in a previously edited copy of the same song. [Piano roll](https://perceptionsynth.studio/screens/timeline.png) · [Bus routing](https://perceptionsynth.studio/screens/mix.png) · [Reopened track patch](https://perceptionsynth.studio/screens/track-patch.png)

In the running Timeline, the destination chooser shows Master checked and Keys bus focused while G♯5 stays selected. After routing keysL and keysR to the new group, the Mix inspector lists both tracks as inputs. Each retains its 35% Space send. Selecting the Space card reveals the shared reverb’s 6.50-second decay. [Output chooser](https://perceptionsynth.studio/screens/assign-output.png) · [Keys bus inputs and signal flow](https://perceptionsynth.studio/screens/group-routing.png) · [Space return](https://perceptionsynth.studio/screens/space-return.png)

The native send inspector opens over the canvas at its current zoom. On keysL, the loss filter still feeds the waveshaper while its audio outlet also sends 25% to pads. The inspector shows both destinations. [Add a send in Track patch](https://perceptionsynth.studio/screens/add-send.png) · [Edit the parallel send in Bus routing](https://perceptionsynth.studio/screens/edit-send.png)

Dragging the keysL velocity stem down changed G♯5 to 25%. Moving the note half a beat right and two semitones up kept its 0.30-beat length. The reopened project shows A♯5 at beat 33.50. [Edited piano roll in the native window](https://perceptionsynth.studio/screens/dragged-note.png)

In Bus routing, keysL feeds Keys bus, which feeds pads. Selecting the group’s output opens its full path through both groups to Master. [Group outputs in the running app](https://perceptionsynth.studio/screens/bus-outputs.png)

On keysL, the Patch sends inspector shows four sends from the loss filter. Three are active and the 75% send to Keys bus is muted. Each entry opens its own saved route. The paging controls reach the fourth send while the track graph stays in view. [Patch sends in the native window](https://perceptionsynth.studio/screens/patch-sends.png)

**Edit → Undo** and **Redo** follow the open project across all three pages. For example, move a note, open another track’s patch, then undo. The saved note returns to its previous pitch and time. A second Undo can restore its independently edited velocity. A refused save keeps the same edit available to retry.

## Patch controls [DAW-CONTROLS-DIAL]

Use the Instrument dial across Perception Studio. Its recessed violet face sits inside a 270° track with a warm orange fill and a pale radial indicator. Compact module cards, Patch Controls and the Instrument face keep the same proportions at their control sizes. The focus ring sits outside the track, so the fill and indicator stay visible when the dial takes focus. [Instrument reference](../studio-device/approved-device.png)

The panel and module card share the same Drive value on keysL’s Waveshaper 4. The example opens at 1.40×, with zero bias and an output level of 0.60. Curve selects a named shape. Antialiasing and oversampling are switches. The ports show the actual connection from Loss filter 3 through Waveshaper 4 to Output 5. [Design screenshot](patch-controls.png) · [Fine adjustment in the inspector](dial-detail.png) · [Interactive dial prototype](patch-controls.html)

Press the dial or its number and drag vertically. A 180-pixel upward drag traverses the range, and Shift reduces sensitivity tenfold. Sideways movement leaves the value in place. The orange arc starts at the minimum. Drive and decay use a logarithmic scale to give small values usable travel. On the keyboard, arrows step the value and Enter opens the numeric field. Double-press restores the module default, Escape cancels a drag, and one completed drag is one undo step. The prototype keeps edits in memory. The native implementation shares each parameter value with the project.

## Instrument builder [STUDIO-INSTRUMENT]

The [device designs](../studio-device/README.md) cover the hardware face, the [custom screen Designer](../studio-device/instrument-designer.png), [macro targets](../studio-device/instrument-map.png) and [MIDI learn](../studio-device/instrument-learn.png). The [Patch view](../studio-device/instrument-graph.png) shows the modulator modules and their control cables. See the [Instrument builder specification](../../specs/studio/patch-editor.md#instrument-builder-studio-instrument).

## Window commands [STUDIO-TIMELINE-MENU]

The agreed menu layout applies to Patch, Timeline and Mix. File holds Open Song, Save and Render Song. Edit holds Undo and Redo. View switches pages and toggles Modules, Patch Controls and Keyboard. Transport holds song playback and patch audition. The three page tabs and Play and Stop stay within reach on the canvas. The current page, project title and playback state remain visible when the menus close.

Today, until the cable canvas lands: click **Output** in the Timeline inspector or the output name in a Mix row to choose a destination in place. The chooser marks the current route and pages through every bus in the open project. Arrow keys move focus, Enter assigns the focused output, and Escape dismisses the chooser. **New stereo bus…** creates a named stereo group and assigns the selected track in one project save. The Routing menu offers the same destinations. In the bundled project, both glow and tablepad feed pads, kick keys its compressor, and the tracks’ independent Space sends return directly to Master.

Verify the change through the native menu and its keyboard shortcuts, including after opening another project. Run the video journey through the same menus, check that clicks on former toolbar positions have no effect, and capture the menu and the resulting Mix view. The Perception Studio lead owns the native menu exporter and Patch page. Timeline and Mix use the same command layout.

## Module browser [STUDIO-MODULE-BROWSER]

The [interactive proposal](module-browser.html) keeps the patch visible when adding modules. [The full list](module-browser.png) contains 37 built-ins and 20 illustrative VST3 entries. [The filtered state](module-browser-filtered.png) shows VST3, Reverb and a typed name working together. Group by Type, Maker or None. Sort by Name or Recently used. Each chip narrows the same list.

Click an entry or press Return to add it. Drag the entry to place it. The browser stays open, and Undo removes the last addition. The project’s track and bus count does not change this patch-level workflow. The browser prototype models placement and filtering. It does not scan plug-ins or generate audio.

## Screens

| Design screenshot | What to inspect |
| --- | --- |
| [Piano roll](piano-roll.png) | The song overview holds the two-bar viewport. The selected G♯5 starts at beat 33 on keysL. The note and its velocity stem share a selection. |
| [Choose a destination](assign-output.png) | Change keysL’s main output while viewing its notes. Master is checked. Keys bus has focus. New stereo bus creates a group and assigns it in one edit. |
| [Group routing](group-routing.png) | After assigning both keys tracks, the group lists both inputs. Their independent Space sends still reach the reverb return. |

The captures use the real **Broken Circuitry: Reassembly** arrangement at 97.5 BPM, Perception Studio's skin assets and palette, and 1-based bar and beat labels. The 4/4 ruler is a display convention for this song. The named Keys group, parallel filter branch and Echo destination show proposed edits. [Song data](https://perceptionsynth.studio/)

## One track, one patch [STUDIO-TIMELINE-GRAPH]

The design model has **no fixed slot count** for modules, cables, buses or nesting depth. A track owns one patch. A patch can be one instrument or a network of nested racks, parallel chains, sidechains, event paths and at most one Audio Output. Signal is split between buses with cables from that output, never from inside the patch. A bus has no patch, but it can hold effects and feed other buses. Grouping moves selected modules behind named boundary pins while preserving their cables. Opening a rack restores the view of its internals. [Routing model](routing.td)

| Concept | Contract |
| --- | --- |
| Project and track | The session root instantiates tracks, shared buses and the output device. The project declares its speaker layout once. Track, bus and Master audio sockets inherit the same ordered speakers. A lane addresses its track instance and note inlet by stable ID. Renaming or reordering a track, bus or pin preserves routes. |
| Voice and track processing | A Voices node creates a voice instance per struck note. Pitch and velocity drive the declared parameter bindings. Note-off releases the envelope. The voice Output sums like channels across voices before entering the persistent track graph. Track effects and return tails continue between notes. A built-in DAW instrument can occupy a voice without expanding its internal DSP. |
| Instances and racks | A definition declares typed public pins. Each public pin maps to a boundary node of the opposite internal direction. An instance exposes that interface to its parent. Two rack instances own independent processor state. A reverb on a bus has one instance, which every track cabled to that bus shares. |
| Patch cables | Every wire joins a fixed, typed outlet to a compatible inlet. Drag again from an occupied outlet to fan out the same signal at unity gain. Use the distinct inlets of a Sum or Mixer to combine sources. A full mixer can feed another mixer. Inside a voice, sockets retain the synth port’s rate, channels and unit. |
| Between tracks | The destination chooser lists compatible project audio, MIDI and OSC inputs on tracks and buses. The chosen row names its owner, socket and signal type. A MIDI output can drive another track’s note inlet while the first track’s audio continues to its bus. Master is the project’s final audio output. |
| Outputs and cables | A track's one audio output can be cabled to any number of buses, to Master or to another track's input. Each cable has its own level. A send is only a second cable. |
| Patch boundary | A patch stays self-contained. No cable runs from inside a patch to a project bus. Only its Audio Output, its optional MIDI Output and its inputs reach the project. A compressor's key is a labelled input on the bus. |
| Feedback | Definition references form an acyclic containment hierarchy. Expand instance boundaries and validate the combined signal graph, including bus-to-bus returns. A feedback cycle needs a positive explicit Delay accepted by the synth scheduler. A delayed effect's name is insufficient. Recursive rack references are rejected. |
| Edit and recovery | Rewire, create-and-assign, duplicate and group are single revision-checked transactions. Validate the candidate before publication. Show the offending socket, incompatible channels, occupied inlet, cycle path or capacity failure. The previous patch stays audible. Deleting a bus lists affected connections and requires an explicit replacement or disconnect. Undo restores identities, connections and levels. |

The typeDiagram describes how these connections belong in the single project JSON. The current native chooser connects audio to buses. Track-to-track MIDI and OSC destinations are specified for implementation. [Project graph](../../specs/studio/studio.md#the-project-is-a-graph-daw-graph)

The graph document composes the existing synth node and port types with the DAW instrument and note types. The editor can address nested objects using their instance path and local node/pin IDs. Pan, zoom, selection and node positions belong to the editor. They do not affect routing or scheduling. [Synth graph](../../../src/synth/graph.td) · [DAW arrangement](https://perceptionsynth.studio/)

## Reading and editing a large patch [STUDIO-TIMELINE-NAVIGATION]

- **Timeline.** Click the note area of a lane to inspect its piano roll. Tap the track header or choose **Track patch** to open that track’s Perception Studio patch. Selecting a different track releases the old note selection. Reopening the window restores its last viewport.
- **Track patch.** Drag from a socket or select its outlet and choose a compatible inlet in the inspector. Click a cable to reveal both endpoints. **Find** searches node names, port names and bus names across nested instances. Selecting a match reveals the rack path and fits that node. The overview and **Fit** command work across the full graph.
- **Routing.** Open the same editable wiring canvas as Track Patch at project scope. Track outputs, buses and Master have named sockets. Drag an outlet to an inlet, select a cable to see its endpoints, and use the inspector for the selected node or cable. Use the same pan, zoom, focus, keyboard and cable gestures as Patch. Follow the [Patch Controls visual design](patch-controls.png).
- **Space to work.** Use a resizable split between arrangement and piano roll, independent track and pitch scrolling, and a collapsible inspector. The piano roll follows the highlighted time range. At narrow widths the routing inspector opens as a drawer. Keyboard selection, visible focus, socket names and line styles carry the same information as color.

### Bus wiring [DAW-MIX-BUS-OUTPUT]

Open [the cable prototype](bus-cables.html) in a desktop browser. This is a design proposal using Silt Relay’s track names and connections. Gain, pan, levels and wiring are interactive in the browser. The prototype produces no audio.

| View | What to try |
| --- | --- |
| [Project overview](bus-cables-overview.png) | Select a track or bus to highlight all of its cables. Other connections stay visible. Rivet pulse’s two audio cables share one output jack. The violet cable keys Undertow’s compressor. |
| [Connect another cable](bus-cables-connect.png) | Add Reverb and drag an existing track outlet to its input. The earlier connection remains in place. Several cables can share a jack. |
| [Adjust a cable](bus-cables-level.png) | Select the new cable and change its level. The graph shows the level alongside other cables from that track. |
| [Pull the plug](bus-cables-unplug.png) | Drag the selected cable’s highlighted input plug into open space to unplug. Drop it on another input to move it. Undo restores the previous connection. |

**What the musician is doing.** Follow the whole song’s wiring, branch one output to several destinations and balance those branches. Track gain and pan stay on the track and its output meter stays beside its name. Cable level belongs to a single wire.

**Why it belongs here.** This is the same canvas interaction as Patch, at the level of the whole project. A patch has at most one Audio Output jack on its track, and a MIDI Output jack if it makes MIDI. The project canvas joins those jacks to other equipment. Master and each bus expose one shared audio input. A compressor key has its own socket because its signal controls the compressor.

**At different sizes.** Choose one track directly connected to Master, 19 tracks with no buses, Silt Relay with three or five buses, or the [40-track, eight-bus fixture](bus-cables-scale.png). Scroll over the track column, order by bus or find a track by name. Buses and Master stay in view, and offscreen track cables reach the track list’s edge. Gain and meters appear on each box. The optional purple MIDI output has its own jack.

The project graph owns these connections. Timeline’s output chooser edits the same project as the canvas. Reuse Patch rendering, hit testing and drag handling. Unplugging affects only the held cable. A refused connection leaves the graph and audio intact. The earlier [split-table mockup](bus-routing.png), [track patch mockup](track-patch.png) and [send mockup](add-send.png) are superseded. The patch ends at its one Audio Output. Project-level branching joins tracks and buses on the Routing canvas.

## Integration in the combined app [STUDIO-TIMELINE-INTEGRATION]

1. The unified DAW owns one arrangement and graph revision. **Timeline** in the studio opens or focuses the companion window. **Show studio** returns to the selected track's patch. For the single-window host, these are view switches with the same selection and history.
2. Materialize the current song faithfully. Map each routed instrument’s nodes, cables, note bindings, attack and release into its voice graph. Its output, in the project's channel layout, feeds the track gain. One branch pans to the stereo mix and another branches before pan into Space at the saved send level. Preserve zero sends and reverb settings. Nothing is added to Master. Import built-in voices with their original parameters. The session master sums stereo dry and wet, then limits the mix. [Mix renderer](https://perceptionsynth.studio/)
3. The synth and FerroUI owners agreed on tap-to-patch, a common FerroUI surface across desktops, and the current Master/Space mapping as the first integration milestone. Named group buses, their EQ and sidechain compression, and assigning a track to a group now work in Mix. Individual internal mono or stereo outlets now send to named groups with independent levels, including multiple taps on the same track. Named groups can feed other groups and the Bus outputs inspector shows the route to Master. Nested patch racks remain design work.
4. The Timeline, patch canvas and bus table dispatch edits to that same graph. Dragging a wire or editing a table cell updates both views. The host presents the shared Perception Studio surface and routes input. The graph engine owns validation, preparation and activation.
5. Project patches accept variable-length node and cable lists. The scheduler validates occupied inputs, typed ports and feedback, then orders every reachable dependency and disconnected component. A 2,052-node fan-out passes the package tests, and a saved 258-node chain of unity gains renders the same stereo samples as its direct connection. The offline clip engine sizes its memory budget by block length and channel count. MIDI, control and multichannel audio run at 48 kHz through that engine. A stereo track sink is averaged before the track panner. [Graph scheduler](../../../src/synth/src/graph.ospml) · [Clip storage](../../../src/synth/src/clip_layouts.ospml) · [DAW renderer](https://perceptionsynth.studio/)

**Integration walkthrough.** Open keysL at bar 9, inspect G♯5, then enter its patch. Split the voice, add a modulated parallel branch and mix it back before the Audio Output. On Routing, cable keysL and keysR to Keys bus, then draw a second cable from keysL to the Echo bus and set its level. Trace every cable to Master. Switch back to the roll and verify the note and playhead. Undo the Echo cable and confirm the patch and the other cables survive. Exercise nested buses, a refused zero-delay loop, and reopening the detached window against the same session revision.
