# Perception Studio device designs [DEVICE]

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

Designs for the reference Perception Studio device and its face in Perception Studio. See [Perception Studio device hardware](../../specs/device/hardware.md#perception-device-hardware-device-hw), the [Instrument builder](../../specs/studio/patch-editor.md#instrument-builder-studio-instrument) and the [typed device model](device.td).

## Desktop Instrument Mode [STUDIO-INSTRUMENT-DEVICE]

Open the [interactive design](instrument.html) in a desktop browser. [Instrument](instrument-play.png) puts the patch’s macros at the physical centres in the enclosure drawing. Drag a knob vertically, use the arrow keys or click a switch. [Patch](instrument-graph.png) shows the same sound as connected modules. Switching views preserves the current amounts.

Choose [Edit mappings](instrument-map.png) and select Brightness. [Learn](instrument-learn.png) waits for the next MIDI controller. Click the MIDI test input to simulate that movement, then send OSC 0.75. At 75% the squared cutoff rises to 4700 Hz while linear damping falls to 30%. Switch to Patch to check both values. The example uses simulated inputs and produces no audio.

Open the [unassigned example](instrument.html#unassigned). In Edit mappings, select [K4](instrument-assign.png) and assign Motion. The slot gains the macro’s pointer, arc, label and value. Unassigning preserves the macro and its controller bindings. Empty slots retain the full hardware detail, a neutral lever or dark lamp and a muted label. They ignore input in Play.

## Instrument Designer [STUDIO-INSTRUMENT-EDIT]

Open [Designer](instrument.html#designer) to edit a custom screen for the same patch. The [layout editor](instrument-designer.png) puts control kinds and the selection list on the left, the playable surface in the centre and the selected control’s settings on the right.

- **Place a control.** Click Knob, Slider, Toggle or Pad. Drag the new control onto the 16 px grid and resize it with the lower-right handle. Overlapping moves stop at the last valid position. Undo and Redo cover layout edits.
- **Assign a macro.** Pick a compatible macro from the list. A disabled entry is already in use. Choosing Unassigned keeps the control visible and silent. Removing a control frees its macro and keeps the MIDI, OSC and parameter mappings intact.
- **Label the face.** Rename Brightness to Spark. The caption changes while the OSC address and filter and room targets stay the same. Edit mappings opens the selected macro. Back to Designer returns to the draft.
- **Try the instrument.** In [Preview](instrument-preview.png), Spark has been reassigned to Motion. Drag it to change modulation depth. Save layout opens the custom face in Instrument Mode. Device face returns to the fixed physical layout. Both use the same live amounts.

The prototype saves the layout in browser storage for this example. Cancel discards layout edits. Playing the instrument changes the shared amounts immediately. The product stores faces with the patch under [STUDIO-INSTRUMENT-PATCH](../../specs/studio/patch-editor.md#macros-in-the-patch-studio-instrument-patch).

## Modulators in Patch [DAW-MODULATORS]

Open the [Patch prototype](instrument.html#patch). The [graph](instrument-graph.png) shows three modules in the **Modulator** class. Their mint output sockets emit control signals. Click an output, then click a parameter row. Choose the parameter to change a cable’s signed depth, invert it, disconnect it or inspect the sound at a point in the example.

| Module | Input | Control signal |
| --- | --- | --- |
| LFO | Internal phase | A repeating bipolar waveform with rate and shape |
| [ADSR](instrument-adsr.png) | Violet note gate | Attack, decay, sustain and release for each note |
| [Envelope follower](instrument-follower.png) | Orange audio cable | Peak or RMS amplitude with attack, release and sensitivity |

The follower is the audio-to-control converter. Select its module and load a local recording to trace its first channel for up to four seconds. The audio input stays an audio signal all the way to the converter. Only its control output can connect to a parameter.

In the Filter inspector, scrub across Cutoff. The dashed line is the base set by Brightness. The white trace adds every incoming control signal times its cable depth, then clips once to the parameter range. At 1.5 seconds the example’s LFO contributes +1200 Hz, while the follower subtracts about 21.51 Hz. The 3476.8 Hz base therefore becomes 4655.29 Hz. Removing a control cable leaves the base and its macro binding intact. See [SYNTH-GRAPH-MODULATION](../../specs/synth/graph.md#routed-modulation-synth-graph-modulation).

## Shared controls [DAW-CONTROLS-DIAL]

[Patch Controls](../studio-timeline/patch-controls.html), the device, the module inspector and Designer use [one control stylesheet](../controls.css) and [one value renderer](../controls.js). Size and state belong to each use. The [approved reference](approved-device.png) fixes the desktop panel at 812 × 678 px inside the 998 × 792 px canvas at (0, 68) in the 1350 × 900 capture. Match the selected K1 state separately from Play.

## Top panel [DEVICE-HW-CONTROLS]

The front edge faces the player, with the footswitches closest and the knobs above them.

| Row | Controls |
| --- | --- |
| Top | Four knobs, K1–K4 |
| Second | Four knobs, K5–K8 |
| Third | Two two-way toggles (S1, S2) and two three-way toggles (S3, S4), with the RGB status LED between them |
| Bottom | Left and right footswitches with their LEDs |

The printed overlay ([STUDIO-INSTRUMENT-DEVICE-LABELS]) puts each macro's name under its control. Use a charcoal shell, the STUDIO wordmark and high-contrast control and connector legends. Leave the area between the footswitches plain.

## Enclosure [DEVICE-HW-ENCLOSURE]

The first build uses a charcoal 3D-printed case with the STUDIO wordmark and the control layout shown here. Size the printed case around the Raspberry Pi 5, audio HAT, plug bodies and controls at dry fit. The three website renders are views of one starter-case concept with a provisional 53 mm exterior height.

### Eventual road case

![Top, rear and both sides of the Perception Studio enclosure](enclosure.svg)

The gasketed Hammond 1590WXX sets the eventual die-cast case envelope at 145.2 × 121.2 × 39.3 mm with the bottom lid and about 35.05 mm nominal internal height. Use the silicone gasket and O-ring cover screws. Check the complete CM5 carrier and controls against the casting taper, corner bosses and lid lip. The deeper 1590X gives about 52.4 mm internal height on the same footprint if the selected parts need clearance. Confirm the wall thickness against [DEVICE-HW-RUGGED] before selecting a production casting. The [panel layout](enclosure.svg) gives nominal centres and 61.2 mm footswitch spacing. Footswitch centres sit 20 mm from the player edge, and their row is 28 mm from the toggle row. Apertures depend on the selected parts. [1590WXX model downloads](https://www.hammfg.com/part/1590WXX) · [1590X mechanical drawing](https://www.hammfg.com/files/parts/pdf/1590X.pdf)

| Face (player's orientation) | Hardware and access |
| --- | --- |
| Top | Two rows of four low-profile 10 kΩ linear pots with metal shafts and knobs up to 16 mm in diameter, four short panel toggles, central RGB status light, and two soft-touch momentary footswitches with indicator LEDs. The shell takes the footswitch load through washers and locknuts. |
| Left | ¼-inch L/R line outputs and the amplified 3.5 mm stereo headphones. |
| Right | ¼-inch L/R inputs and separate recessed L/R line/instrument switches. Check switch access with both inputs already plugged in. |
| Rear, looking at the connectors | One dual-role USB-C, insulated 2.1 mm centre-negative DC barrel, then 3.5 mm Type A TRS MIDI in and out. Check access with all four cables connected, including right-angle plugs. |
| Bottom | Removable lid, non-slip feet and serial label. The factory jig reaches the knob wiper header and eMMC provisioning strap with the lid open. |

### Connecting a MIDI keyboard

A keyboard can play Perception Studio directly in sound-source mode. Use the cable that matches the keyboard's MIDI output.

| Keyboard connection | Cable to Perception Studio |
| --- | --- |
| Class-compliant USB MIDI | A USB-C data cable to the keyboard's USB device port, often USB-B or USB-C. Power Perception Studio from the barrel jack. The USB-C port supplies up to 500 mA to the keyboard. A keyboard with higher current draw uses its own power supply. |
| 5-pin DIN MIDI OUT | A 5-pin MIDI cable and a **3.5 mm TRS MIDI Type A** adapter into Perception Studio's **MIDI IN**. |
| 3.5 mm TRS MIDI Type A OUT | A straight-through 3.5 mm TRS cable into Perception Studio's **MIDI IN**. A Type B keyboard uses an A-to-B adapter or cable. |

When a computer plays Perception Studio, the same USB-C port carries MIDI and the Perception Studio link. Plug a USB keyboard into the computer if you want to play while editing a patch. Perception Studio forwards its notes to the pedal. [MIDI Association USB MIDI guide](https://midi.org/basic-of-usb) · [TRS MIDI specification](https://midi.org/specification-for-trs-adapters-adopted-and-released)

Mount the conformally coated CM5 carrier on a removable internal bracket. Clamp the module facing the shell and keep the footswitch volumes at the player end clear. Use restrained, latched harnesses and leave space for harness bends, fasteners and tool access. Secure every jack to the casting. Use one through-hole USB-C receptacle at the rear board edge and tie its panel mount to the wall so cable loads bypass the solder joints. Seal the panel openings and lid. The Pi 5 and HiFiBerry DAC2 ADC Pro are the bench prototype. [CM5 mechanical and thermal data](https://pip-assets.raspberrypi.com/categories/944-raspberry-pi-compute-module-5/documents/RP-008180-DS-8-cm5-datasheet.pdf) · [HiFiBerry prototype board](https://www.hifiberry.com/docs/data-sheets/datasheet-dac2-adc-pro/)

Use a supported, electrically isolated heat spreader between the CM5 and aluminium. Set its height and compression without loading the module's connectors or fouling the controls. Keep the enclosure fanless and verify cooling and touch temperature on an insulated pedalboard as well as on the bench.

Keep the PCM3060 codec and its clocks, instrument buffers, bypass relay and headphone amp away from the power converter and USB wiring. Insulated audio jacks let the electrical design establish the codec ground join and chassis bonds deliberately. The normally closed relay gives each input a direct path to its corresponding line output during bypass, reset and loss of power. The headphone jack has its own amplified path. Verify power margins with startup transients, headphone load and a bus-powered keyboard attached. Keep the barrel and USB-C supplies isolated. Verify USB-C-only operation against the source's advertised current. [USB Type-C current advertisement](https://www.usb.org/sites/default/files/USB%20Type-C%20Spec%20R2.0%20-%20August%202019.pdf)

### Enclosure release checks

- [x] Draw the control and connector layout against the manufacturer's envelope.
- [ ] Freeze the actual parts and verify the 3D stack at tolerance, including full switch travel, all plugged connectors, bosses, ground hardware, cable tails and bottom lid removal.
- [ ] Dry-fit the parts in a mockup. Check boot clearance for both footswitches, hand access to all controls, glare and LED visibility, and readable labels with cables fitted.
- [ ] Check the eventual die-cast case against [DEVICE-HW-RUGGED-VERIFY], including the IEC 60068 drop, shock and vibration tests, 100 kg standing load at either footswitch and 50 N cable pulls. Recheck audio and unpowered bypass after each test.
- [ ] Verify shell grounding and audio noise with USB, barrel power and two grounded audio devices connected. Check channel-by-channel unpowered bypass, watchdog/restart bypass and separate headphone behaviour.
- [ ] Verify USB-C device mode with the Perception Studio link, adequate input power and TRS MIDI active. Verify host mode with barrel power, a keyboard at the 500 mA limit and overcurrent injected. Exercise role changes, brownout bypass and VBUS isolation.
- [ ] Play a source patch without a computer from USB, 5-pin DIN and native Type A keyboards, and a Type B keyboard with the correct adapter. Check note-on, note-off, sustain and controller messages, and startup with a bus-powered keyboard attached.
- [ ] Verify USB-C MIDI playback from a computer, phone and tablet. Exercise simultaneous USB-C and TRS inputs in both USB-C roles and check merged event timing. Check MIDI OUT loopback for control changes from the panel.
- [ ] Run [DEVICE-VERIFY] in the assembled case. Record thermal throttling, touch temperature, MIDI note-to-sound latency and audio dropouts on the 24-hour run.

```mermaid
flowchart TB
  CM[Compute Module 5] <-- I2S --> Codec[PCM3060]
  CM -- SPI --> KADC[MCP3208: eight knobs]
  CM -- GPIO --> SW[Toggles, footswitches, LEDs]
  CM -- UART --> TRS[TRS MIDI in and out]
  CM -- USB --> UC[Dual-role USB-C: host MIDI or device MIDI + link]
  CM -- GPIO --> RL[Bypass relay]
  IN[Input jacks] --> BUF[Instrument buffer] --> Codec
  Codec --> OUT[Output jacks]
  Codec --> HP[Headphone amp and jack]
  IN -. bypass .-> RL -. bypass .-> OUT
```

## Device face in Perception Studio [STUDIO-INSTRUMENT-DEVICE]

Choosing a profile in the Instrument view's Edit mode draws the panel above at its real proportions with the same Instrument dial used across Perception Studio ([STUDIO-INSTRUMENT](../studio-timeline/README.md#instrument-builder-studio-instrument)). Controls cannot be moved or resized. Selecting a control lists the patch's macros that fit its kind; choosing one assigns it, and a macro already on another control moves with a notice. Unassigned controls are drawn dimmed with "Unassigned". A connected device's knob moves turn the on-screen dials live ([DEVICE-LINK-LIVE]).

The Devices panel lists each connected device with its name, firmware, role, active slot and the patch it is playing, with **Open patch**, **Deploy to device…** and **Update firmware…**. Deploy shows the profile check first: every refusal by node and reason, and the patch's cost against the budget as one bar.

Design screenshots to produce, in the style of the [Perception Studio timeline designs](../studio-timeline/README.md): the device face with four assigned knobs and a footswitch, assigning a macro to a three-way switch, the Devices panel with a device playing an unknown patch, and a deploy refused for budget.
