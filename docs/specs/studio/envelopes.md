# MIDI clip envelopes [DAW-MIDI-ENVELOPES]

A MIDI clip envelope is a curve inside a clip that moves the track's level or one of its instrument's controls. This page says how envelopes must work and why. The build order is in the [Studio plan](../../plans/studio/studio.md). Clips themselves are specified under [DAW-CLIPS] in [studio.md](studio.md).

## What other DAWs do

Read on 30 December 2026. "Gap" is a limit stated by the source, or a request made by its users.

| DAW | Best idea | Gap |
|---|---|---|
| Ableton Live 12 | An envelope can loop at its own length. A selected range has stretch and skew handles. Curves simplify to few points ([clip envelopes](https://www.ableton.com/en/live-manual/12/clip-envelopes/), [editing](https://www.ableton.com/en/manual/automation-and-editing-envelopes/)) | Arrangement clips can only modulate, and modulation cannot push a control past its set value. Users asked to [see several envelopes at once](https://forum.ableton.com/viewtopic.php?t=214864) and to [switch one off](https://forum.ableton.com/viewtopic.php?f=3&t=214215) (old threads; not checked in Live 12) |
| Bitwig 6 | Automation has its own clips, points can hold or vary at random with a repeatable seed, and linked clips share edits ([release notes](https://downloads.bitwig.com/6.0/Release-Notes-6.0.html)) | Aliases work on one track only, and the lane visibility switch is all or nothing ([review](https://www.soundonsound.com/reviews/bitwig-studio-6?amp)) |
| FL Studio | A segment can be a wave, pulse or stairs, not only a line ([manual](https://www.image-line.com/fl-studio-learning/fl-studio-online-manual/html/playlist_automationclip.htm)) | Point values run from 0 to 1, and the display ignores the minimum and maximum the clip is scaled to |
| Cubase 14 | Curved controller ramps, and modulators beside automation | A user reports that ramps become [steps too coarse to use](https://forums.steinberg.net/t/ramps-curves-splines-in-midi-controller-automation/96431) |
| Logic Pro | Region automation travels with its region ([guide](https://support.apple.com/guide/logicpro/lgcp967649d0/mac)) | Re-recording a region overwrites it (iPad guide) |

## The bar [DAW-MIDI-ENVELOPES-BAR]

Envelopes ship as better than the others only when every row passes in a journey or a measured comparison. A row that fails stays unticked in the plan, and the website does not claim it.

| Task | The others | Perception passes when |
|---|---|---|
| Wobble that speeds up from quarters to sixteenth triplets over 4 bars | FL: a wave segment, whose speed is one tension setting. Ableton: a loop of fixed length, or many points | One segment, at most 3 drags, no phase jump, still editable after saving |
| Edit one curve against another | Ableton users asked to see several together | All of a clip's curves are in view, and one click moves the edit to another |
| Read a value | FL: 0 to 1 | The lane, the pointer and typed entry use Hz, dB, ms or semitones |
| Push past the knob | Ableton: modulation cannot | Reaches the control's own limits in set, scale and add |
| Copy a movement from a reference | Envelope followers and level recorders exist as plug-ins; one that proposes few editable points was not found | Proposed by the app, with the error stated, in one undo step |
| Smoothness | A Cubase user reports coarse steps | A control moves at least every 64 samples and level every sample. Play from the start gives the same samples as Render |
| Reuse on another track | Bitwig: aliases stay on one track | The same clip plays on any track; a control the patch lacks is marked, never lost. Cannot pass before [DAW-CLIPS-STORE] |

## What Perception does

### Drawing
- **Points ([DAW-MIDI-ENVELOPES-POINTS]).** What a press does is decided by where it lands and whether the pointer then moves. On a point, dragging moves it. On a line, dragging moves the whole segment up or down, and a click without moving adds a point there. On empty space, a click adds a point and a drag draws a new line. Delete, or the Delete button, removes the selected point; the segment before it then reaches to the next point and keeps its own shape. Snap follows the grid; holding Shift moves finely and off the grid. A point can be typed in, and what is typed is kept exactly. No gesture needs a double click or Alt, because the host reports neither.
- **Real units ([DAW-MIDI-ENVELOPES-UNITS]).** The lane's scale, the pointer and the typed value read in the control's own unit: Hz, dB, ms or semitones. Never 0 to 1.
- **Curves ([DAW-MIDI-ENVELOPES-CURVES]).** Every segment is a line, a bend, an S or a hold. A bend has a visible handle at its middle, shown when the segment is wide enough to hold it clear of its points; a narrower one is shaped by its button or by typing. The curve passes through the handle: at `u` of the way across, a bend `k` from -0.98 to 0.98 has gone `u(1 + k) / (1 + k(2u - 1))` of the way. Adding a point never changes the curve: a bend leaves two bends, and an S stores which part of the S each half is.
- **Choose, select, undo ([DAW-MIDI-ENVELOPES-TARGET], [DAW-MIDI-ENVELOPES-SELECT], [DAW-MIDI-ENVELOPES-UNDO]).** A list names every target and marks those with an envelope. Arrow keys nudge the selected point and Delete removes it. Several points can be boxed, moved, copied and pasted together. A drag previews and saves once on release, as one undo step; Escape drops it.
- **Reshape ([DAW-MIDI-ENVELOPES-RESHAPE]).** A selected range stretches, scales and tilts from handles on its edges, over one lane or all lanes together.
- **Every curve visible ([DAW-MIDI-ENVELOPES-OVERLAY]).** The clip's other envelopes and its notes are drawn faintly behind the lane being edited. Click a faint curve to edit it.

### Wobble
- **Wobble segments ([DAW-MIDI-ENVELOPES-WOBBLE]).** A segment can be a wave with a shape, a depth, a start rate and an end rate, in note lengths. The line between its two points is the top of the wave, and at full dip the value is the top multiplied by one minus the depth. In an envelope that adds, the depth is an amount taken off the top instead, so a wobble works around the knob's own position. The rate glides from one to the other without a jump in phase: after `d` beats of a segment `L` beats long it has turned `d(r0 + (r1 - r0)d / 2L)` cycles. A wobble either starts at a stored phase or carries on from the wobble before it. Adding a point inside one leaves two, the second carrying on from the first, both under the original top line, so moving that point later never makes a jump. It does change how many cycles have passed, so carried-on wobbles after it shift against the beat; one that must stay on the beat starts at a stored phase. With no wobble directly before it, a wobble starts at phase 0. So a wobble can speed up from quarters to sixteenth triplets as one object with two handles. It stays editable; it is never turned into hundreds of points.

### Matching
- **Match a reference ([DAW-MIDI-ENVELOPES-MATCH]).** Select a range of a clip and choose a reference track. Perception measures the reference's level or brightness over that range and proposes the envelope with the fewest points and wobbles that follows it, showing the error in dB or Hz. Nothing changes until it is accepted, as one undo step. It measures the whole mix, so other sounds in the same band affect the result, and it says so.

### Stored so it never has to change
- **The format ([DAW-MIDI-ENVELOPES-FORMAT]).** Everything on this page has a place in the project file before any of it ships: an envelope's target, mode, switch and loop length, and a point's beat, amount, shape and note. A field left out means what projects mean today: set, on, no loop, a line, no note. Amounts run from 0 to 1 when they set, from 0 to 4 when they scale and from -1 to 1 when they add. An unknown field or shape is refused, never dropped.
- **Starting midway ([DAW-MIDI-ENVELOPES-SEEK]).** Playing from the middle of a song shifts a curve's points and removes none, so points before the start sit at negative beats. No point is made up at the start, so every shape and wobble carries on exactly. A knob moved while the song plays leaves every curve in its place.

### Playing
- **Set, scale or add ([DAW-MIDI-ENVELOPES-MODE]).** Each envelope says how it meets the knob: it replaces the value, multiplies it or adds to it. The result may go past the knob's position, up to the control's own limits.
- **Its own loop ([DAW-MIDI-ENVELOPES-LOOP]).** An envelope may loop at a length different from its clip's.
- **Anchored to notes ([DAW-MIDI-ENVELOPES-ANCHOR]).** A point can be tied to a note's start or end. Moving, stretching or quantising the note carries the point with it.
- **On and off ([DAW-MIDI-ENVELOPES-BYPASS]).** Each envelope has a switch, usable while the song plays, to compare with and without it.
- **No steps, no clicks ([DAW-MIDI-ENVELOPES-SMOOTH]).** Level moves every sample. A patch control moves every 64 samples, on a grid fixed to the note's start, so block size never changes the sound; a control that still clicks is ramped between those steps, and any jump in an envelope's value is ramped over 1 ms, whatever made it: a falling or rising wobble, a hold, a wobble ending mid-cycle, a change of wave or depth, or a loop starting again. A control moves in finer steps through that ramp. A wobble runs at up to 16 cycles a beat. When its fastest rate would give a cycle fewer than 8 moves, the control moves more often through the whole segment, so block size still changes nothing. Play from the start gives the same samples as Render; Play from a later beat gives the same samples as rendering that part, in which notes begun earlier do not sound.

### Proved, not only tested
In the proof kernel [DAW-MIDI-ENVELOPES-PROOFS], over exact fractions: every segment stays between its limits; a line, bend or S meets both its points and never turns back on itself; a hold keeps its first value until the next point; a wobble's phase never jumps, inside its segment or where the next one carries on; adding a point, or starting at any beat, leaves the curve as it was. The compiled code rounds: it can step back by the last digit of a number, so tests measure its error and hold both ends exactly. A wobble meets its second point only when it ends on a whole cycle.

## Where this goes further
Movable wobble rates and recorded levels are not new. Serum's LFO rate can be automated and driven by another LFO, and plug-ins such as DP Meter Pro [record a level as automation](https://www.kvraudio.com/forum/viewtopic.php?t=590935). What did not appear in any source above is a gliding wobble held as one editable segment, a reference turned into a few editable points with its error stated, and proofs of the curves. That is not evidence that no DAW has them: check each claim before the website makes it.

## Review
Two other agents attacked this design on 30 December 2026. Each finding that held changed the text above.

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
| A wobble in an envelope that adds did nothing around zero | There the depth is an amount |
| "Meets its end points", "never turns back" and "Play equals Render" were too broad | Narrowed |
| A long wobble was drawn with too few pieces | Pieces follow the visible width |

## Today
Level and patch controls have straight-line envelopes, snapped to a grid. One lane shows at a time. A point can be added or moved up and down, but not sideways, and only all visible envelopes can be cleared, not one point. Patch controls already move every 64 samples, and level every sample. Envelopes belong to the track, not to a clip.
