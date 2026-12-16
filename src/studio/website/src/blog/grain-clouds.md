---
layout: post.njk
tags: [post, tutorial]
title: "Turn One Short Recording Into an Evolving Pad"
description: "Four modules and one WAV file make a pad that keeps shifting. The recipe comes from Ghost reel in Phosphor Drift."
date: "2026-12-16"
readTime: "4 min read"
tag: "Sound design"
image: "/screens/phosphor-drift-patch.png"
alt: "A grain cloud patch from Phosphor Drift: the WAV's waveform on the Grain cloud module, cabled through a filter moved by an LFO"
---

A grain cloud plays tiny slices of a recording, many at once, each from a slightly different place. A door creak turns into a choir. A cymbal tail turns into weather.

This recipe is *Ghost reel*, a pad from the song Phosphor Drift.

## Build the patch

1. Open a track's patch and choose **Add module → Grain cloud**.
2. Stop playback, open **Patch controls** and choose **Load WAV sample**. Pick something with movement in it: a swell, a vocal, a bowed cymbal. A few seconds is plenty.
3. Add **Modulated stereo gain** and **Audio Output (stereo)**, then cable the cloud through the gain to the output.
4. Add an **LFO modulator** and cable it to the gain, so the pad slowly rises and falls.

## Dial it in

Grain times are shown in samples. At 48 kHz, 48 samples is 1 ms.

| Control | Ghost reel | What it does |
| --- | --- | --- |
| Grain length | 9,600 (200 ms) | Long grains keep the character of the recording |
| Onset interval | 1,400 (29 ms) | About seven grains overlap, so you hear a wash, not a stutter |
| Timing jitter | 800 (17 ms) | Stops the grains turning into a buzz |
| Source position | 20,000 (0.4 s in) | Skips the attack and starts in the body of the sound |
| LFO rate | 0.09 Hz | One slow rise and fall every 11 seconds |

The patch fades in over 0.6 seconds and out over 1.8, so chords melt into each other.

## Push it somewhere else

- **Freeze it.** Set the playback rate to zero and each grain holds one spot.
- **Reverse it.** Use a negative rate. Reversed grains sound like they are being inhaled.
- **Make it rhythmic.** Drop the grain length to 2,400 (50 ms), set the interval to 6,000 (125 ms, a sixteenth at 120 BPM) and turn jitter down to zero.
- **Make it dark.** Phosphor Drift's other pad, *Tail ghosts*, swaps the gain for a low-pass filter at 1.8 kHz and moves the cutoff with an LFO that takes 20 seconds per cycle.

Want it to sit behind the drums? Put it on a bus and [let the kick duck it](/blog/unlimited-routing/).
