# MIDI clip envelopes [DAW-MIDI-ENVELOPES]

A MIDI clip envelope is a curve inside a clip that moves the track's level or one of its instrument's controls. This page says how envelopes must work and why. The build order is in the [Studio plan](../../plans/studio/studio.md). Clips themselves are specified under [DAW-CLIPS] in [studio.md](studio.md).

## What other DAWs do

Read on 30 December 2026. "Gap" is a limit stated by the source, or a request made by its users.

| DAW | Best idea | Gap |
|---|---|---|
| Ableton Live 12 | An envelope can loop at its own length. A selected range has stretch and skew handles. Curves simplify to few points ([clip envelopes](https://www.ableton.com/en/live-manual/12/clip-envelopes/), [editing](https://www.ableton.com/en/manual/automation-and-editing-envelopes/)) | Arrangement clips can only modulate, and modulation cannot push a control past its set value. Users asked to [see several envelopes at once](https://forum.ableton.com/viewtopic.php?t=214864) and to [switch one off](https://forum.ableton.com/viewtopic.php?f=3&t=214215) (old threads; not checked in Live 12) |
| Bitwig 6 | A pencil turns a drawn shape into a simple curve. The Automation Editor shows a track's automation clips and lanes together. Clips can be saved to a library, and points can hold or vary at random with a repeatable seed ([release notes](https://downloads.bitwig.com/6.0/Release-Notes-6.0.html)). Knob moves are recorded, and values read in dB and kHz ([guide](https://bitwig.com/userguide/latest/automation)) | Aliases work on one track only ([review](https://www.soundonsound.com/reviews/bitwig-studio-6?amp)) |
| FL Studio | A segment can be a wave, pulse or stairs, and a whole clip can carry an LFO that multiplies or adds ([manual](https://www.image-line.com/fl-studio-learning/fl-studio-online-manual/html/playlist_automationclip.htm)). Fruity Envelope Controller copies the volume envelope of an audio file and can cut its number of points ([manual](https://www.image-line.com/fl-studio-learning-content/fl-studio-online-manual/html/plugins/Fruity%20Envelope%20Controller.htm)) | Point values run from 0 to 1. A wave segment and the LFO each have one speed setting, and no change of speed along them is described. The copy is of volume only, and no error is stated |
| Cubase | Curved controller ramps, and modulators beside automation | One user's report of coarse steps in MIDI controller ramps ([post](https://forums.steinberg.net/t/ramps-curves-splines-in-midi-controller-automation/96431)); not measured |
| Logic Pro | Region automation travels with its region ([guide](https://support.apple.com/guide/logicpro/lgcp967649d0/mac)) | Re-recording a region overwrites it (iPad guide) |

## The bar [DAW-MIDI-ENVELOPES-BAR]

Two lists, because most of a good envelope editor already exists somewhere. Every row must pass in a journey or a measured comparison before envelopes count as done. The website may call Perception better only on a passed row of the first list.

**Must beat**

| Task | The best found | Perception passes when |
|---|---|---|
| Wobble that speeds up from quarters to sixteenth triplets over 4 bars | FL: a wave segment or an LFO with one speed | One segment with a first and a last rate in note lengths, at most 3 drags, no phase jump, still editable after saving |
| Copy a movement from a reference | FL: a volume envelope from an audio file, with a tool to cut its points | Level or brightness, wobbles found as wobble segments, the error stated, in one undo step |
| Reuse on another track | Bitwig: aliases stay on one track | The same clip plays on any track; a control the patch lacks is marked, never lost. Cannot pass before [DAW-CLIPS-STORE] |

**Must match**

| Task | Already done by | Perception passes when |
|---|---|---|
| Record a knob | Bitwig | Turning a control while the song plays leaves a few editable points, in one undo step |
| Draw freehand | Bitwig 6 | A drawn shape becomes a few points and curves |
| See curves together | Bitwig 6 | All of a clip's curves are in view, and one click moves the edit to another |
| Read a value | Bitwig | The lane, the pointer and typed entry use Hz, dB, ms or semitones |
| Set, scale or add | FL, multiply and add | All three reach the control's own limits |
| Smoothness | Not measured in any DAW | A control moves at least every 64 samples and level every sample. Play from the start gives the same samples as Render |

## What Perception does

### The editor
Having envelopes is not enough. At a glance the editor must answer four questions: which clip is this, what does it move, what value is it at now, and what else will my edit change? ([DAW-MIDI-ENVELOPES-EDITOR])

- **Which clip.** The clip bar ([DAW-CLIPS-BAR]) names the clip and says whether an edit changes this clip alone or every shared instance. The lane shades the beats outside the clip, where nothing can be drawn.
- **What it moves.** Every envelope in the clip has a tab in its own colour, with its control's name. The open tab is lit, one switched off is dimmed and says "off", and one whose control is missing says so. **+ Envelope** lists the controls that have none yet. No envelope is hidden in a menu. The colour is the same on the tab, the curve, the faint curve behind other lanes and the clip on the Timeline.
- **What value.** The lane's scale reads in real units ([DAW-MIDI-ENVELOPES-UNITS]). The point under the pointer or in the hand says its beat and value. While the song plays, a dot rides the curve with the value being heard, each tab shows its own, and every knob on the patch turns with it ([DAW-MIDI-ENVELOPES-LIVE]).
- **What to do.** An empty lane says how to draw in it. Each tool names what it does to the selected segment, and tools that would do nothing are not shown.
- **Knobs follow ([DAW-MIDI-ENVELOPES-LIVE]).** While the song is heard, every knob and dial on the open patch moves to the value its envelope is playing, each display frame, from the same calculation the sound uses. Past an envelope's end the knob rests at its own value. A knob in the hand shows the hand's value until it is let go. Only the view moves: the stored patch, the undo history and the project file do not change.

### Drawing
- **Points ([DAW-MIDI-ENVELOPES-POINTS]).** What a press does is decided by where it lands and whether the pointer then moves. On a point, dragging moves it. On a line, dragging moves the whole segment up or down, and a click without moving adds a point there. On empty space, a click adds a point and a drag draws a new line. Delete, or the Delete button, removes the selected point; the segment before it then reaches to the next point and keeps its own shape. Snap follows the grid; holding Shift moves finely and off the grid. A point can be typed in, and what is typed is kept exactly. No gesture needs a double click or Alt, because the host reports neither.
- **Real units ([DAW-MIDI-ENVELOPES-UNITS]).** The lane's scale, the pointer and the typed value read in the control's own unit: Hz, dB, ms or semitones. Never 0 to 1.
- **Curves ([DAW-MIDI-ENVELOPES-CURVES]).** Every segment is a line, a bend, an S or a hold. A bend has a visible handle at its middle, shown when the segment is wide enough to hold it clear of its points; a narrower one is shaped by its button or by typing. The curve passes through the handle: at `u` of the way across, a bend `k` from -0.98 to 0.98 has gone `u(1 + k) / (1 + k(2u - 1))` of the way. Adding a point never changes the curve: a bend leaves two bends, and an S stores which part of the S each half is.
- **Choose, select, undo ([DAW-MIDI-ENVELOPES-TARGET], [DAW-MIDI-ENVELOPES-SELECT], [DAW-MIDI-ENVELOPES-UNDO]).** A list names every target and marks those with an envelope. Arrow keys nudge the selected point and Delete removes it. Several points can be boxed, moved, copied and pasted together. A drag previews and saves once on release, as one undo step; Escape drops it.
- **Record ([DAW-MIDI-ENVELOPES-RECORD]).** With recording on, turning a control while the song plays writes its movement into the envelope. It replaces only the beats played while the control was held.
- **Freehand ([DAW-MIDI-ENVELOPES-FREEHAND]).** With the pencil on, a drag draws any shape.
- **One fitter ([DAW-MIDI-ENVELOPES-FIT]).** Recording, freehand and matching all pass through the same step, which finds the fewest points and curves within a stated error of what was played, drawn or measured.
- **Reshape ([DAW-MIDI-ENVELOPES-RESHAPE]).** A selected range stretches and scales from handles on its edges.
- **Every curve visible ([DAW-MIDI-ENVELOPES-OVERLAY]).** The clip's other envelopes and its notes are drawn faintly behind the lane being edited. Click a faint curve to edit it.

### Wobble
- **Wobble segments ([DAW-MIDI-ENVELOPES-WOBBLE]).** A segment can be a wave with a shape, a depth, a start rate and an end rate, in note lengths. The line between its two points is the top of the wave, and the depth is an amount in the lane's own unit, stopping at the control's limits. So a wobble is as deep on a high line as on a low one, and works around the middle of a pan or pitch. The rate glides from one to the other without a jump in phase: after `d` beats of a segment `L` beats long it has turned `d(r0 + (r1 - r0)d / 2L)` cycles. A wobble either starts at a stored phase or carries on from the wobble before it. Adding a point inside one leaves two, the second carrying on from the first, both under the original top line, so moving that point later never makes a jump. It does change how many cycles have passed, so carried-on wobbles after it shift against the beat; one that must stay on the beat starts at a stored phase. With no wobble directly before it, a wobble starts at phase 0. So a wobble can speed up from quarters to sixteenth triplets as one object with two handles. It stays editable; it is never turned into hundreds of points.

### Matching
- **Match a reference ([DAW-MIDI-ENVELOPES-MATCH]).** Each envelope has one match, set with two selectors: the **source track** and the **value** to follow, loudness or brightness. One sentence says what will happen, to which control and over which bars. Perception measures that value over the part of the clip in view and proposes the envelope with the fewest points and wobbles that follows it, showing the error in dB or Hz. The proposal is dashed over the lane, and nothing changes until it is accepted, as one undo step. It replaces what the control did in those beats and leaves the rest. What is accepted is ordinary stored points: nothing in a song ever follows a recording live, so the recording can be deleted and the song sounds the same. A finished mix carries every other sound in the same band, and brightness also rises with pitch, so the result says what it measured. Still to come: hearing the proposal before it is accepted, and a range chosen by hand.

### Stored so it never has to change
- **The format ([DAW-MIDI-ENVELOPES-FORMAT]).** Everything on this page has a place in the project file before any of it ships: an envelope's target, mode, switch and loop length, a point's beat, amount, shape and note, and a note's own curves for pitch, pressure and brightness. A field left out means what projects mean today: set, on, no loop, a line, no note. Amounts run from 0 to 1 when they set, from 0 to 4 when they scale and from -1 to 1 when they add. An unknown field or shape is refused, never dropped. Curves on single notes are planned after clip envelopes; until then a file that has them is refused.
- **Its control ([DAW-MIDI-ENVELOPES-CONTROL]).** An envelope names its control, and renaming the control renames it there too. Adding or removing modules never moves a curve to another knob. If the patch has no control of that name, the envelope is marked, stays in the file and plays nothing; the song still plays.
- **Starting midway ([DAW-MIDI-ENVELOPES-SEEK]).** Playing from the middle of a song shifts a curve's points and removes none, so points before the start sit at negative beats. No point is made up at the start, so every shape and wobble carries on exactly. A knob moved while the song plays leaves every curve in its place.

### Playing
- **Set, scale or add ([DAW-MIDI-ENVELOPES-MODE]).** Each envelope says how it meets the knob: it replaces the value, multiplies it or adds to it. The result may go past the knob's position, up to the control's own limits.
- **Its own loop ([DAW-MIDI-ENVELOPES-LOOP]).** An envelope may loop at a length different from its clip's.
- **Anchored to notes ([DAW-MIDI-ENVELOPES-ANCHOR]).** A point can be tied to a note's start or end. Moving, stretching or quantising the note carries the point with it.
- **On and off ([DAW-MIDI-ENVELOPES-BYPASS]).** Each envelope has a switch, usable while the song plays, to compare with and without it.
- **No steps, no clicks ([DAW-MIDI-ENVELOPES-SMOOTH]).** Level moves every sample. A patch control moves every 64 samples, on a grid fixed to the note's start, so block size never changes the sound; a control that still clicks is ramped between those steps, and any jump in an envelope's value is ramped over 1 ms, whatever made it: a falling or rising wobble, a hold, a wobble ending mid-cycle, a change of wave or depth, a loop starting again, or the control going back to its knob where the envelope ends or is switched off. A control with a fixed number of positions is never ramped. A control moves in finer steps through that ramp. A wobble runs at up to 16 cycles a beat. When its fastest rate would give a cycle fewer than 8 moves, the control moves more often through the whole segment, so block size still changes nothing. Play from the start gives the same samples as Render; Play from a later beat gives the same samples as rendering that part, in which notes begun earlier do not sound.

### Proved, not only tested
In the proof kernel [DAW-MIDI-ENVELOPES-PROOFS], over exact fractions: every segment stays between its limits; a line, bend or S meets both its points and never turns back on itself; a hold keeps its first value until the next point; a wobble's phase never jumps, inside its segment or where the next one carries on; adding a point, or starting at any beat, leaves the curve as it was. The compiled code rounds: it can step back by the last digit of a number, so tests measure its error and hold both ends exactly. A wobble meets its second point only when it ends on a whole cycle.

## Where this goes further
Movable wobble rates, recorded levels and envelopes copied from audio are not new. Serum's LFO rate can be automated and driven by another LFO, and plug-ins such as DP Meter Pro [record a level as automation](https://www.kvraudio.com/forum/viewtopic.php?t=590935). What did not appear in any source above is a gliding wobble held as one editable segment, a reference's brightness and wobbles turned into a few editable segments with the error stated, and proofs of the curves. That is not evidence that no DAW has them: check each claim before the website makes it.

## Review
Three other agents and one other model attacked this design on 30 December 2026. Each finding that held changed the text above.

| Finding | Answer |
|---|---|
| Mode, loop, switch and note had no place in the file, so the format would change again | [DAW-MIDI-ENVELOPES-FORMAT] |
| Cutting mid-wobble silenced the rest, and cutting an S or bend lost its shape | [DAW-MIDI-ENVELOPES-SEEK] |
| Bug in the shipped code: starting exactly on a point divides zero by zero | [DAW-MIDI-ENVELOPES-SEEK] |
| Bug in the shipped code: a knob moved after starting midway slides the curves to the start | [DAW-MIDI-ENVELOPES-SEEK] |
| A stored phase goes stale when the point beside it moves | A wobble carries on from the one before |
| Splitting an S eased each half again | Each half stores its part of the S |
| Adding, bending and dragging a line were the same press; the host has no double click or Alt | [DAW-MIDI-ENVELOPES-POINTS] |
| Fast wobbles gave a control about 3 moves a cycle; saw shapes click | [DAW-MIDI-ENVELOPES-SMOOTH] |
| Holds, loops and changes of wave or depth also jump in one sample, and 1 ms is shorter than a control's 64-sample step | Every jump is ramped, in finer steps |
| A wobble did nothing around zero, was lopsided on a pan, and changed depth with the height of its line | The depth is an amount |
| "Meets its end points", "never turns back" and "Play equals Render" were too broad | Narrowed |
| "Copy from a reference" and "set, scale or add" were claimed as new; FL has a form of both. Real units and curves shown together were claimed as better; Bitwig has them | The bar is split into must beat and must match |
| No recording of knobs and no freehand drawing | [DAW-MIDI-ENVELOPES-RECORD], [DAW-MIDI-ENVELOPES-FREEHAND], sharing [DAW-MIDI-ENVELOPES-FIT] |
| An envelope found its control by a number that can be its place in a list, and playback failed when that control was gone (fixed) | [DAW-MIDI-ENVELOPES-CONTROL] |
| Curves on single notes were neither in nor out | Planned later, with a place in the format |
| Two notes tied to one beat leave a segment of no length, which divides zero by zero | Points on one beat play as a jump to the later one |
| Notes of a chord step their controls on separate grids, so a fast wobble differs between them | Open: measure it against one grid for the whole track |
| Nothing leaves as MIDI controller messages for hardware | Not planned here; a patch's MIDI output is its own work |
| Tilt handles over all lanes earn too little | Cut |
| A long wobble was drawn with too few pieces | Pieces follow the visible width |

## Today
Envelopes belong to a clip: moving, splitting, duplicating or sharing the clip takes them with it, and a drag in the lane stops at the clip's ends. Segments are lines, bends, S curves, holds or wobbles with a gliding rate. Points move both ways, the lane reads in the control's own unit, faint curves can be picked, and an envelope can be switched off. An envelope finds its control by name on whatever track its clip is on, and one whose control is missing is listed as missing, kept and silent; the app has no way to rename a control yet. Patch controls move every 64 samples and level every sample, with level jumps ramped over 1 ms. Not built: recording, freehand, matching, boxing several points, scale and add, an envelope's own loop, and points tied to notes.
