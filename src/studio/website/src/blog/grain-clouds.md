---
layout: post.njk
tags: [post, tutorial]
title: "Turn One Short Recording Into an Evolving Pad"
description: "Four modules and one WAV make a pad that keeps shifting."
date: "2026-12-16"
readTime: "2 min read"
tag: "Sound design"
image: "/screens/phosphor-drift-patch.png"
alt: "A grain cloud patch from Phosphor Drift: the WAV's waveform on the Grain cloud module, cabled through a filter moved by an LFO"
---

A grain cloud plays many tiny slices of a recording at once. This is *Ghost reel*, a pad from Phosphor Drift.

## Build the patch

1. Open a track's patch and choose **Add module → Grain cloud**.
2. Stop playback, open **Patch controls** and choose **Load WAV sample**. Use a few seconds with movement: a swell, a vocal, a bowed cymbal.
3. Add **Modulated stereo gain** and **Audio Output (stereo)**, then cable the cloud through the gain to the output.
4. Add an **LFO modulator** and cable it to the gain.

## Dial it in

Grain times are in samples: 48 is 1 ms at 48 kHz.

| Control | Ghost reel | Why |
| --- | --- | --- |
| Grain length | 9,600 (200 ms) | Keeps the recording's character |
| Onset interval | 1,400 (29 ms) | Seven grains overlap: a wash, not a stutter |
| Timing jitter | 800 (17 ms) | Stops the buzz |
| Source position | 20,000 (0.4 s) | Skips the attack |
| LFO rate | 0.09 Hz | One swell every 11 seconds |

The patch fades in over 0.6 seconds and out over 1.8.

## Variations

- **Freeze:** playback rate zero.
- **Reverse:** a negative rate.
- **Rhythmic:** length 2,400, interval 6,000 (a sixteenth at 120 BPM), jitter zero.
- **Dark:** swap the gain for a low-pass at 1.8 kHz and put the LFO on its cutoff, as *Tail ghosts* does.

Next: [duck it under the kick](/blog/unlimited-routing/).
