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

## What Perception does

### Drawing
- **Points ([DAW-MIDI-ENVELOPES-POINTS]).** Click to add, drag any way to move, double-click to delete. Drag a line to move it. Snap follows the grid; Alt turns it off and Shift moves finely. A point can be typed in.
- **Real units ([DAW-MIDI-ENVELOPES-UNITS]).** The lane's scale, the pointer and the typed value read in the control's own unit: Hz, dB, ms or semitones. Never 0 to 1.
- **Curves ([DAW-MIDI-ENVELOPES-CURVES]).** Every segment is a line, a bend, an S or a hold. Drag the middle of a segment to bend it.
- **Reshape ([DAW-MIDI-ENVELOPES-RESHAPE]).** A selected range stretches, scales and tilts from handles on its edges, over one lane or all lanes together.
- **Every curve visible ([DAW-MIDI-ENVELOPES-OVERLAY]).** The clip's other envelopes and its notes are drawn faintly behind the lane being edited. Click a faint curve to edit it.

### Wobble
- **Wobble segments ([DAW-MIDI-ENVELOPES-WOBBLE]).** A segment can be a wave with a shape, a depth, a start rate and an end rate, in note lengths. The rate glides from one to the other without a jump in phase, so a wobble can speed up from quarters to sixteenth triplets as one object with two handles. It stays editable; it is never turned into hundreds of points.

### Matching
- **Match a reference ([DAW-MIDI-ENVELOPES-MATCH]).** Select a range of a clip and choose a reference track. Perception measures the reference's level or brightness over that range and proposes the envelope with the fewest points and wobbles that follows it, showing the error in dB or Hz. Nothing changes until it is accepted, as one undo step. It measures the whole mix, so other sounds in the same band affect the result, and it says so.

### Playing
- **Set, scale or add ([DAW-MIDI-ENVELOPES-MODE]).** Each envelope says how it meets the knob: it replaces the value, multiplies it or adds to it. The result may go past the knob's position, up to the control's own limits.
- **Its own loop ([DAW-MIDI-ENVELOPES-LOOP]).** An envelope may loop at a length different from its clip's.
- **Anchored to notes ([DAW-MIDI-ENVELOPES-ANCHOR]).** A point can be tied to a note's start or end. Moving, stretching or quantising the note carries the point with it.
- **On and off ([DAW-MIDI-ENVELOPES-BYPASS]).** Each envelope has a switch, usable while the song plays, to compare with and without it.
- **No steps, no clicks ([DAW-MIDI-ENVELOPES-SMOOTH]).** A moving control is worked out for every sample or ramped between block edges, never stepped once per block. Play and Render give the same samples.

### Proved, not only tested
In the proof kernel [DAW-MIDI-ENVELOPES-PROOFS]: every segment stays between its limits, meets its end points exactly, and a line, bend or S never turns back on itself; a wobble's phase never jumps; cutting a clip at any beat leaves the rest of the curve unchanged.

## Where this goes further
Gliding wobble rates as one editable segment, matching a reference, and proofs of the curves did not appear in any source above. That is not evidence that no DAW has them: check each claim before the website makes it.

## Today
Level and patch controls have straight-line envelopes, snapped to a grid. One lane shows at a time. A point can be added or moved up and down, but not sideways, and only all visible envelopes can be cleared, not one point. Patch controls are worked out once per block. Envelopes belong to the track, not to a clip.
