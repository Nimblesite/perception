# Perception Modular: one patch as a VST3 plug-in [STUDIO-VST]

Status: on macOS and Windows `make _modular-vst3` builds the plug-in from one track's patch (`src/studio/plugin`), and CI plays it in a VST3 host. It takes notes, velocity, host tempo (`IProcessContextRequirements`) and fixed-slot parameter automation, saves and loads self-contained patch state with damaged-state refusal, and passes Steinberg's `validator` (47/47 on macOS); it has no window yet, and no DAW has played it. Its installers are `scripts/installers/vst3-macos.sh` (notarized `.pkg`) and `scripts/installers/vst3-windows.sh`. The [delivery plan](../../plans/studio/studio.md#perception-modular-as-a-vst3-plug-in-studio-vst) tracks the work.

**Perception Modular** plays one Studio patch inside another DAW. It is a **self-contained VST3** and nothing else ([DAW-TERMS-PLUGIN](studio.md#-critical-a-track-is-not-a-channel-daw-terms-)): the same patch, the same modules and the same sound as in [Perception Studio](studio.md), with the host DAW doing the recording, arranging and mixing. [VST3 hosting](../synth/vst-hosting.md) is the opposite direction, other plug-ins inside Studio.

```mermaid
flowchart LR
    MIDI["MIDI in"] --> Patch
    Audio["Audio in"] --> Patch
    OSC["OSC in"] --> Patch
    Patch["One patch<br/>modules + instrument controls"] --> Out["Audio Output"]
    Patch -. optional .-> MidiOut["MIDI Output"]
```

## What it has [STUDIO-VST-PORTS]

| Port | Host sees | In the patch |
| --- | --- | --- |
| MIDI in | One event input: notes, velocity, pitch bend, pressure and controllers, each at its sample offset | The patch's MIDI sources ([DAW-MIDI-PLAY]) |
| Audio in | One audio input, stereo or wider, silent when the host connects nothing | The patch's Audio Input |
| OSC in | Nothing. A UDP port the user turns on in the plug-in window, off by default and bound to this computer only | Instrument controls at `/instrument/<control>` ([STUDIO-INSTRUMENT-REMOTE]) |
| Audio Output | One audio output, stereo or wider, named **Audio Output**. Never more than one, and none if the patch makes only MIDI | The patch's Audio Output ([STUDIO-PATCH-OUTPUT]) |
| MIDI out | One event output, only when the patch has a MIDI Output | The patch's MIDI Output ([STUDIO-PATCH-OUTPUT]) |

There are no tracks, timeline, mixer, buses, song file or Master. VST3's own documentation calls each of these ports a "bus"; here a bus is only ever a project channel ([DAW-TERMS-BUS]). The plug-in does not know which channel of the host it is on, so no label names one.

## Behaviour

- **Self-contained ([STUDIO-VST-SELF]).** The plug-in carries everything the patch needs, samples and controls included. It needs no project, no other file and no installed Studio. If the patch itself uses another VST3, that plug-in must be installed too, and one that is missing is named in the window.
- **Same sound ([STUDIO-VST-SOUND]).** A patch, the same notes and the same control moves give the samples Studio renders for that patch, at any host block size from 1 frame to the host's declared maximum: to the last bit in Studio's own blocks, and within rounding, a trillionth of full scale, in any other. So every note is made in whole ticks of 64 frames counted from its onset, and what a tick makes past a block's end waits for the next block. Before this, a control read once a tick was read on other frames when the block size changed, so v0.10.0's renderer fails the block-size journey on a swept wavetable. Patches that read such controls therefore sound slightly different from v0.10.0 (`feral-circuits` by −57 dB RMS over its first eight bars); `elise-unbound`, which has none, kept every bit.
- **Window ([STUDIO-VST-WINDOW]).** The window is the Patch page with its Patch and Instrument toggle ([STUDIO-INSTRUMENT-MODES]) at one fixed scale ([DAW-LAYOUT-FIXED-SCALE]). It opens in Instrument mode.
- **Automation ([STUDIO-VST-AUTOMATION]).** The patch's stored controls ([STUDIO-INSTRUMENT-CONTROLS]), however many there are, are the plug-in's parameters, 0 to 1, with their names, values and step counts. Their parameter IDs are the panel slots, so a host's automation survives a change of patch. A turn on screen is reported to the host as a begin, perform and end edit; the host's automation, MIDI and OSC all go through the same checked edit as that turn.
- **State ([STUDIO-VST-STATE]).** The host's project stores the whole patch as a patch document ([SYNTH-GRAPH]), samples included. A state that does not parse is refused and leaves the current patch playing.
- **Safety ([STUDIO-VST-SAFETY]).** The audio callback allocates nothing, waits on nothing and opens no file or socket. A bad block size, sample rate, event or state from the host is a typed refusal and silence, never a crash of the host.

## What Osprey must provide first [STUDIO-VST-NEEDS]

New code here is Osprey only, so the plug-in waits for these from the compiler and its hosts:

1. A shared library target whose exports and callbacks follow VST3's C interface, with no C++ shim ([osprey#1052](https://github.com/Nimblesite/osprey/issues/1052)). Until then `scripts/installers/vst3.py` links the library from the compiler's own LLVM output. It uses no C, no C++ and no Steinberg SDK: the interface tables are written in Osprey.
2. A FerroUI view that draws into a parent window supplied by the host DAW ([osprey-native#163](https://github.com/Nimblesite/osprey-native/issues/163)).
3. An audio path with a proven bound on allocation and time ([osprey#1052](https://github.com/Nimblesite/osprey/issues/1052)).
4. UDP sockets for OSC ([osprey#461](https://github.com/Nimblesite/osprey/issues/461)). The plug-in can ship without OSC before this; it says so in its window.
