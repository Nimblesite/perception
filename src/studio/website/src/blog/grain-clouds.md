---
layout: post.njk
tags: [post, tutorial]
title: "Granular Synthesis Tutorial: Turn One Sample Into an Evolving Pad"
description: "A granular synthesis tutorial for sound designers: turn one WAV sample into an evolving ambient pad, with the grain size, density and jitter settings."
date: "2026-12-16"
readTime: "5 min read"
tag: "Sound design"
image: "/screens/phosphor-drift-patch.png"
alt: "Granular synthesis patch in Perception Studio, from Phosphor Drift: the WAV sample's waveform on the Grain cloud module, cabled through a filter moved by an LFO"
---

**Granular synthesis** plays tiny slices of a recording, many at once, each from a slightly different place. A door creak turns into a choir. A cymbal tail turns into weather.

This granular synth recipe is *Ghost reel*, an ambient pad from the song [Phosphor Drift](/learn/tracks/). It takes four modules and one WAV file.

## Build the granular synth patch

1. Open a track's patch and choose **Add module → Grain cloud**.
2. Stop playback, open **Patch controls** and choose **Load WAV sample**. Pick something with movement in it: a swell, a vocal, a bowed cymbal. A few seconds is plenty.
3. Add **Modulated stereo gain** and **Audio Output (stereo)**, then cable the cloud through the gain to the output.
4. Add an **LFO modulator** and cable it to the gain, so the pad slowly rises and falls.

## Granular synthesis settings: grain size, density and jitter

Grain times are shown in samples. At 48 kHz, 48 samples is 1 ms.

| Control | Ghost reel | What it does |
| --- | --- | --- |
| Grain length (grain size) | 9,600 (200 ms) | Long grains keep the character of the recording |
| Onset interval (grain density) | 1,400 (29 ms) | About seven grains overlap, so you hear a wash, not a stutter |
| Timing jitter | 800 (17 ms) | Stops the grains turning into a buzz |
| Source position | 20,000 (0.4 s in) | Skips the attack and starts in the body of the sound |
| LFO rate | 0.09 Hz | One slow rise and fall every 11 seconds |

The patch fades in over 0.6 seconds and out over 1.8, so chords melt into each other.

## Four more granular sound design ideas

- **Freeze the sample.** Set the playback rate to zero and each grain holds one spot.
- **Reverse it.** Use a negative rate. Reversed grains sound like they are being inhaled.
- **Make it rhythmic.** Drop the grain length to 2,400 (50 ms), set the interval to 6,000 (125 ms, a sixteenth at 120 BPM) and turn jitter down to zero.
- **Make it dark.** Phosphor Drift's other pad, *Tail ghosts*, swaps the gain for a low-pass filter at 1.8 kHz and moves the cutoff with an LFO that takes 20 seconds per cycle.

Want the pad to sit behind the drums? Put it on a bus and [let the kick duck it with sidechain compression](/blog/unlimited-routing/).

## Play the granular pad live

Switch the patch to **Instrument** and the cables give way to the pad's own knobs: Speed, Grain, Jitter, Place, Swell, Swell depth, Width and Level. Turn **Speed** down to zero to freeze the pad, then sweep **Place** to search the recording by hand. There is more on that in [playing a modular patch like an instrument](/blog/hardware-synth-factory/).

## Granular synthesis questions

### What is granular synthesis good for?

Ambient pads, drones, textures, glitch percussion and sound effects. Anything where you want to keep the colour of a recording and lose its timing.

### What grain size should I use?

Start at 200 ms for pads. From 50 to 100 ms the sound starts to flutter. Below about 20 ms you stop hearing the recording and start hearing a tone.

### Which samples work best?

Sounds that change as they go: voices, bowed metal, room noise, a chord with a long tail. A steady tone gives a steady cloud.

Every module in this patch is in the [module reference](/learn/modules/).
