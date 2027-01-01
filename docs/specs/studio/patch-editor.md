# Patch editor and instrument builder

## Patch editor [STUDIO-ROUTING-EDITOR]

The Track patch page is Perception Studio's modular instrument editor for `@osprey/synth`: node cards, cables, an inspector and meters on one canvas. Its module browser, port controls and parameter fields share one typed graph with the canvas. A new patch starts with an oscillator, filter, gain and output.

- **Modules.** **Add module** opens the [module browser](#module-browser-studio-module-browser), the only way to choose a built-in module or VST3 plug-in. Selecting a module on the canvas edits its parameters, checked against its descriptor. Right-click a module and choose **Delete node** to remove it and its cables.
- **Validation.** The graph library checks port rates, units, signal layouts and feedback cycles. A rejected edit leaves the previous graph unchanged.
- **Undo.** Undo and Redo restore every edit, including a deleted node with its cables ([DAW-HUMAN]).
- **Ends in Audio Output ([STUDIO-PATCH-OUTPUT]).** A patch's audio leaves through one module called **Audio Output**, in stereo or whatever wider layout the channel has ([DAW-MODULAR-LAYOUT]). A patch never has more than one, and adding a second is refused with that reason. A patch does not know which channel, bus or device it will be heard on, so no module, card, control or accessible name in a patch says Master or Scope. Master is the project's last channel and appears only on the Timeline and Routing pages. A level control before the output is called **Gain**. A patch can also have one **MIDI Output** for the notes and controllers it generates. It is optional, most patches leave it out, and it is not built yet.
- **Heard only through Master ([DAW-GRAPH-OUTPUT]).** A patch is heard only as part of the project graph, through Master, when the song plays. There is no Play patch, no Audition and no on-screen keyboard that sounds a patch by itself.

### Module browser [STUDIO-MODULE-BROWSER]

One searchable list of everything that can go in a patch. It replaces the two menus, *Add component* and *Module*. To select a module already in the patch, click it on the canvas. Delivery: [plan](../../plans/studio/studio.md#module-browser-studio-module-browser).

- **One way in ([STUDIO-MODULE-BROWSER-OPEN]).** **Add module** is on the Patch page, in every track's patch window and in the command list ([DAW-COMMANDS]). The browser opens beside the canvas. It stays open while modules are added, and closes with Escape or **Add module**.
- **Everything is listed ([STUDIO-MODULE-BROWSER-ALL]).** All built-in modules and every discovered VST3 plug-in share the list, the filter, the tags, the groups and the sorting. While plug-ins are being scanned the browser says so and is usable. A plug-in that fails to scan is named with its reason.
- **Name filter ([STUDIO-MODULE-BROWSER-FILTER]).** The filter has focus when the browser opens. Each typed letter narrows the list to entries whose name, maker or tags contain every typed word, in any order and any case.
- **Tag chips ([STUDIO-MODULE-BROWSER-TAGS]).** Tags are chips above the list: origin and type on the first row, the finer tags on the second. Click chips to turn them on and off. An entry is shown when it has every chosen tag and matches the filter. Each chip shows how many entries it would leave, and a chip that would leave none is disabled. **Clear** removes every chip and the filter text.
- **Grouping ([STUDIO-MODULE-BROWSER-GROUP]).** Group by **Type** (the default), **Maker** or **None**. Each heading shows its count and can be collapsed. Typing in the filter opens every group, so no match is hidden. Empty groups are hidden. Grouped by type, an entry with several types is listed under each; otherwise it is listed once.
- **Sorting ([STUDIO-MODULE-BROWSER-SORT]).** Sort by **Name** (the default) or **Recently used**, inside each group.
- **Rows.** A row shows the name, its tags and, for a plug-in, its maker and a VST3 mark. A focused row shows one line on what it does.
- **Adding ([STUDIO-MODULE-BROWSER-ADD]).** Click a row, or press Return on it, to add the module in view beside the selected one. It never lands on another module. Drag the row to the canvas to choose the place. The new module is selected, and one Undo removes it.
- **Nothing found.** The list says what was searched for and offers **Clear**.
- **Remembered.** Grouping, sorting, collapsed groups and recent modules are kept between sessions. The filter text and chips start empty.
- **Keyboard and accessibility.** Up and Down move through the list from the filter. Every chip, heading and row takes focus and reports its name and state ([DAW-ACCESS]).

#### Tags [STUDIO-MODULE-BROWSER-TAGSET]

There are three broad types: **Sound source**, **Audio effect** and **Modulator**. The lines between them blur, so a module can have more than one type. It is then listed under each and found by either chip. *Output* and *Plug-in* hold only what is none of the three.

| Type | Modules (extra tags) |
| --- | --- |
| Sound source | Sine oscillator; Wavetable oscillator; Additive partials; Sample; Grain cloud (Grains, Stereo); Exciter (Physical); Bowed string (Physical) |
| Sound source and Modulator | Phase operator |
| Sound source and Audio effect | Waveguide string (Physical); Resonator (Physical); Modal bank (Physical) |
| Audio effect | Low-pass filter (Filter); Strike position comb, Loss filter, Allpass dispersion (Filter, Physical); Delay, Fractional delay (Delay); FDN reverb (Reverb); Waveshaper (Distortion); Frequency shifter (Pitch Shift); FFT pitch shifter (Pitch Shift, Spectral); Spectral processor (Spectral); Gain, Mixer (Mixing); Panner, Mono to stereo, Modulated stereo gain, Channel split, Channel join, Channel route (Mixing, Stereo) |
| Modulator | LFO modulator; ADSR envelope; Smoother; MIDI note generator, Formula melody (Notes) |
| Output | Audio Output; MIDI Output (Notes), not built yet. Today there are separate mono and stereo Audio Output modules ([DAW-TERMS-GAPS]) |

Built-in tags use VST3's own words where it has one, so one **Reverb** chip finds both a built-in reverb and a plug-in's.

#### VST3 plug-ins in the browser [STUDIO-MODULE-BROWSER-VST]

Every plug-in has the **VST3** tag, and every built-in module has **Built-in**. A plug-in's type, extra tags and maker come from the plug-in itself: its VST3 sub-categories, such as `Instrument|Synth` or `Fx|Reverb`, and its vendor. `Instrument` becomes Sound source, `Fx` becomes Audio effect, and the remaining words become tags. Studio never guesses from the name. A plug-in that declares nothing has the type **Plug-in** and the maker **Unknown maker**.

Today the scan keeps only a plug-in's class, name and bundle (`PluginClass` in [daw.td](../../../src/studio/daw.td)), so its maker and sub-categories must be added before plug-ins can be tagged or grouped by maker. That work is Osprey only: the C++ worker does not grow.

### Cables [STUDIO-ROUTING-CABLES]

Drag from an output socket to a compatible input socket to draw a cable, or click the output and then the input. LFOs route to compatible effect parameters. Click an exposed cable to highlight it, then click **Delete cable ×** or press **Backspace** or **Delete**. **Escape** cancels a pending connection. A rejected connection keeps the existing cables. The Filter's purple **CUTOFF** input takes normalised modulation; unplugged, the Cutoff value applies. Its cyan monitor socket routes the same audio output to the Audio Output's display.

### VST3 plug-ins [STUDIO-ROUTING-VST]

**File → Settings…** sets the VST3 folder. Perception Studio discovers plug-ins in the background at startup and whenever a new folder is saved. For now, each bundle runs in its own Perception Modular worker process. This is a **temporary workaround** until Studio hosts VST3 directly ([SYNTH-HOST-VST-TEMPORARY], [SYNTH-HOST-VST-INPROCESS]). Its instruments and effects appear in the [module browser](#module-browser-studio-module-browser) as independent instances. A failed scan or descriptor is reported, never replaced with a fake success.

When a plug-in is missing or replaced by a newer version, the [plug-in data editor](plugin-data.md) points its module at another plug-in and matches the parameters that changed [STUDIO-PLUGIN-DATA].

### Grain cloud [SYNTH-ADVANCED-GRAINS-INTEGRATION]

**Add module → Grain cloud** adds an independent granular instrument whose card shows its real source waveform. It starts with a built-in 1,024-frame harmonic sample. With playback stopped, select the cloud, open **Patch controls** and choose **Load WAV sample**; **Use built-in harmonic sample** restores the original. The import accepts what `WaveImport.decode` accepts ([SYNTH-ADVANCED-GRAINS-PLAYBACK]), takes middle C (MIDI 60) as the root, and averages stereo to mono. A cancelled choice or failed import keeps the current source. Undo and Redo keep samples in patch history.

Connect its stereo output to **Audio Output (stereo)**, or through **Modulated stereo gain** and compatible stereo effects. A patch never has more than one Audio Output, so the old mono output is removed when replacing the initial patch. **Patch controls** edits source position, playback rate, grain duration, per-grain gain, pan, onset interval and timing jitter. Timing fields are whole 48 kHz frame counts, and jitter must be less than the onset interval. Zero rate holds a position and a negative rate reverses. The default pool allows 16 overlapping grains and reports exhaustion explicitly.

## Instrument builder [STUDIO-INSTRUMENT]

Status: Play mode is built, with a panel made from the controls each patch stores ([STUDIO-INSTRUMENT-CONTROLS]), or from its own parameters when it stores none ([STUDIO-INSTRUMENT-DEFAULT]). Edit mode, MIDI learn and other faces are specified, not built. The [instrument builder plan](../../plans/studio/studio.md#instrument-face-studio-instrument-face) tracks delivery. The [desktop designs](../../designs/studio-device/README.md) show Play, Designer, Edit mappings and MIDI learn.

This contract belongs to [Perception Studio](studio.md): an instrument is stored in the project file and played through the project graph ([DAW-GRAPH-OUTPUT]).

An instrument is a patch with a performer's face on it. The patch keeps its modules and cables; the instrument hides them and shows only the controls the user chose. A knob, slider, toggle or pad binds to a **macro**. A macro sets the base values of one or more module parameters. For example, Brightness opens a filter and reduces room damping. Changing the control’s label or removing it leaves its macro, MIDI and OSC bindings, and target parameters intact. The instrument is stored with its patch in the project file ([DAW-PROJECT-PATCH]), so reopening the project restores the same face.

- **Two modes ([STUDIO-INSTRUMENT-MODES]).** A patch has a Patch view (the canvas) and an Instrument view. The Instrument view is in Play mode or Edit mode, switched by a command with a shortcut in every keymap ([DAW-KEYS]). Switching views or modes never changes a value or the sound. The **Patch | Instrument** toggle sits above the patch on the Patch page and in every detached Patch window, and **View → Instrument Mode** (Cmd+E) does the same.
- **Play mode ([STUDIO-INSTRUMENT-PLAY]).** The panel is headed by the track's name and holds only the instrument's own controls, however many there are: one knob for a one-knob patch, every one of 40 for a big one. No empty place, module, cable or socket is drawn. Knobs come first, then toggles, then footswitches, in centred rows. The panel is as large as its controls need, and a control is one size at every window size ([DAW-LAYOUT-FIXED-SCALE]). A name too long for its place is drawn smaller, so it never runs into the one beside it. When four across is too tall for the window, the panel takes more columns, then the kinds share rows, and what still doesn't fit scrolls a row at a time by the cues at the top and foot, which count the controls out of view. Turning a control moves its macro as one undoable edit ([DAW-CONTROLS], [DAW-HUMAN]), and the patch is heard through Master as always ([DAW-GRAPH-OUTPUT]). Notes from the MIDI keyboard play the instrument as they play the track ([DAW-MIDI-PLAY]).
- **Stored controls ([STUDIO-INSTRUMENT-CONTROLS]).** Every patch carries its own control configuration in the project file, described under [Stored controls](#stored-controls-studio-instrument-controls). How many controls there are, what they are called and what they turn is the patch's decision, never the panel's.
- **Default controls ([STUDIO-INSTRUMENT-DEFAULT]).** A patch with no stored instrument is playable at once. Each of its own automatable parameters gets a control, with no limit on how many: a knob for a continuous one, what a player reaches for first (cutoff, resonance, drive, decay) ahead of the rest; a two-way toggle or a footswitch for an on/off one; a three-way toggle for a three-way choice. Slots 0 to 13 are the reference device's, and more controls carry on from 14. Each default control binds to a macro with one target over its full range, and a wide positive range such as a cutoff is curved. Pitch, seeds and frame counts stay on their modules. The position of a default control is read back from its target, so it always agrees with the module's dial and nothing extra is stored.
- **Edit mode ([STUDIO-INSTRUMENT-EDIT]).** The user adds a control from the list of control kinds, then moves it by dragging, resizes it by its handles and places it anywhere on the instrument's face, snapping to the Perception spacing grid. They rename its label, choose its kind and delete it. Controls keep their size when the window resizes ([DAW-LAYOUT-FIXED-SCALE]). Each change is one undo step.
- **Macro mappings ([STUDIO-INSTRUMENT-MACRO]).** Edit mappings lists each target of the selected macro and its range and curve. A reversed range is valid. Each parameter has at most one macro setting its base value. It can also receive multiple control signals. A target whose module is deleted from the patch is removed from the macro with a notice naming it; a macro left without targets is shown as unmapped, never silently dropped. Mappings use the synth package's `Macros` (declared ranges, curves, smoothing), so a macro moves exactly the values a dial on the module would.
- **Modulator modules ([STUDIO-INSTRUMENT-MODULATION]).** In [Patch](../../designs/studio-device/instrument-graph.png), modules of class Modulator emit control signals. An LFO generates a waveform, an ADSR responds to a note gate and an envelope follower converts audio to a control signal. A user connects the module’s control outlet to a parameter and sets the cable’s signed depth. The parameter inspector shows the base, each contribution and the result. Sum the contributions with the base and clamp once to the parameter’s declared range under [SYNTH-GRAPH-MODULATION](../synth/graph.md#routed-modulation-synth-graph-modulation). Removing a control cable leaves the macro mapping intact.
- **MIDI and OSC control ([STUDIO-INSTRUMENT-REMOTE]).** Each control can be bound to a MIDI controller by moving it while the control is in learn ([DAW-MIDI-LEARN]), and has an OSC address `/track/<n>/instrument/<control>` ([DAW-OSC-ADDRESS]) so a phone surface such as TouchOSC drives it. Bindings are stored with the instrument. A remote change goes through the same checked edit as a turn on screen ([DAW-OSC-CHECK]), and the control on screen follows it; changed values are sent back to subscribed OSC peers ([DAW-OSC-FEEDBACK]). Both take a control from 0 to 1: OSC as one float, MIDI as a controller value over 127. Until learn is built, the knobs answer controllers 74, 71, 73, 72, 12, 1, 13 and 91, the toggles 20 to 23 and the footswitches 64 and 66; controls past those wait for learn. The routing and its refusals are built and tested; no message arrives from outside yet, because Osprey has no UDP sockets ([osprey#461](https://github.com/Nimblesite/osprey/issues/461)) and the host delivers no MIDI input.
- **Accessible ([DAW-ACCESS]).** Every instrument control reports its user-given name, value, range and kind, takes keyboard focus in its layout order and steps by arrow keys.

### Stored controls [STUDIO-INSTRUMENT-CONTROLS]

Each patch has its own JSON configuration: which control drives which macro, and which module parameters that macro moves. It is the `controls` list of the patch's `routing` in the project file ([DAW-PROJECT-PATCH]), declared as `PatchControl` and `ControlTarget` in `src/studio/daw.td`. This is one knob and one toggle of *Subduction* in `feral-circuits.json`:

```json
"routing": {
  "nodes": [], "cables": [], "modulations": [],
  "controls": [
    {"slot": 1, "label": "Growl", "steps": 0, "targets": [
      {"identity": 2, "key": "depth", "low": 0.0, "high": 1.0, "curve": 1.4},
      {"identity": 2, "key": "feedback", "low": 0.05, "high": 0.5, "curve": 1.0}
    ]},
    {"slot": 8, "label": "Smooth", "steps": 2, "targets": [
      {"identity": 3, "key": "antialias", "low": 0.0, "high": 1.0, "curve": 1.0}
    ]}
  ]
}
```

| Field | Meaning |
| --- | --- |
| `slot` | The control's place, 0 to 255, used once in a patch. 0–7 are knobs, 8–9 two-way toggles, 10–11 three-way toggles and 12–13 footswitches, matching the reference device. 14 and up hold any kind |
| `label` | The macro's name, shown on the panel and used in its OSC address. Used once in a patch |
| `steps` | 0 for a free turn, or the number of places the control has, 2 to 128 |
| `targets` | The 1 to 32 parameters the macro moves together |
| `identity`, `key` | The module in this patch and its parameter |
| `low`, `high` | The parameter's value with the control fully down and fully up. `low` above `high` reverses it |
| `curve` | 0.25 to 4. Above 1 gives the low end more of the turn |

- A configuration that breaks these rules refuses the project with the reason.
- **Every patch in a song that ships stores its own controls**, named for what they do to that sound, and no two patches in a song share a panel. A test loads every song, turns every control from end to end and checks each target.
- Storing controls never changes the sound. Only turning one does.

### Macros in the patch [STUDIO-INSTRUMENT-PATCH]

A macro belongs to the patch, not to the screen. The synth package's `PatchDocument` already holds `macros` beside its nodes and cables ([SYNTH-GRAPH]), so a patch saved, copied to another track or deployed to a device carries its macros with it. The face (control kinds, positions, sizes and labels) is stored beside the patch in the project file, because it is presentation. A macro's current amount, from 0 to 1, is saved with the patch, so reopening the project or loading the patch on a device starts from the same sound.

- **Amount is the only state ([STUDIO-INSTRUMENT-AMOUNT]).** A macro stores its amount; each target value is computed from it by `Macros.apply` and never stored twice. Turning a module dial that a macro drives detaches that target from the macro with a notice naming both, so the two never disagree.
- **Smoothing ([STUDIO-INSTRUMENT-SMOOTH]).** Amount changes reach the audio as ramps through the synth package's `Smoothers` with a declared time (default 20 ms), never as steps, in Perception and on a device alike ([SYNTH-RENDER]).
- **Curves ([STUDIO-INSTRUMENT-CURVE]).** A target's curve is its `exponent`, from 0.25 to 4, as `Macros` checks today. Reversed ranges are allowed. The mapping from amount to value is monotone and stays inside the target's range; that is a proof obligation ([STUDIO-INSTRUMENT-PROOF]).

### Device faces [STUDIO-INSTRUMENT-DEVICE]

A screen face can be any shape; a hardware face cannot. A **device profile** ([DEVICE-PROFILE]) lists a device's physical controls: their kinds, positions and labels. Choosing a profile for a patch's instrument switches Edit mode to a **device face**: the controls are the device's own, drawn where they sit on the box, and cannot be added, moved, resized or deleted. The user assigns a macro to each physical control instead.

- **Assigning ([STUDIO-INSTRUMENT-DEVICE-ASSIGN]).** Each physical control takes at most one macro; each macro sits on at most one physical control. A macro with no physical control can still be set from Perception and by MIDI. A physical control with no macro is shown as unassigned on screen and does nothing on the device.
- **Kinds must fit ([STUDIO-INSTRUMENT-DEVICE-KIND]).** A knob takes a continuous macro. A two-way switch takes a macro played at 0 or 1, and a three-way switch at 0, 0.5 or 1. A footswitch takes a macro it toggles or holds, chosen per assignment. A macro whose control kind does not match is refused with the reason, never converted silently.
- **One patch, many faces ([STUDIO-INSTRUMENT-DEVICE-FACES]).** A patch keeps its screen face and one device face per profile it has been assigned to. Switching between them never changes a value or the sound ([STUDIO-INSTRUMENT-MODES]).
- **Panel labels ([STUDIO-INSTRUMENT-DEVICE-LABELS]).** From a device face, Perception exports a printable panel overlay: an SVG at the profile's panel size with each control's macro name under it. The overlay is generated when asked and never committed ([REPO-NO-ARTIFACTS]).

### Proof obligations [STUDIO-INSTRUMENT-PROOF]

Per [MATH-CODE], the mapping formulas are written in Osprey and proved in Lean against the shipped source:

- `FitMath.macroValue` is monotone in the amount for every curve from 0.25 to 4, stays within the target's range for every amount from 0 to 1, and returns the range's ends at 0 and 1.
- A switch position maps to exactly one of its declared amounts.
- Each proof fails on a relevant mutation of the source, and runs in CI with the other synth proofs ([SYNTH-DSP-PROOFS-PRODUCTION]).
