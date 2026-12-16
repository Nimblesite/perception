---
layout: post.njk
tags: [post, tutorial]
title: "Sidechain Compression: Make Your Bass Duck Under the Kick"
description: "A sidechain compression tutorial for kick and bass: the threshold, ratio, attack and release to use, plus bus routing that keeps the rest of the mix still."
date: "2026-11-24"
readTime: "4 min read"
tag: "Mixing"
image: "/screens/silt-relay-mix.png"
alt: "Sidechain compression routing in Perception Studio, from Silt Relay: 19 tracks cabled into the Undertow, Pin bed and Objects buses, with a purple cable from Pressure kick to Undertow's key"
---

Kick and bass want the same space. Turn the bass down and the track goes thin. Leave it up and the kick disappears. **Sidechain compression**, or ducking, fixes both: the bass stays loud and steps aside only while the kick hits.

[Silt Relay](/learn/tracks/), one of the songs that comes with Perception, is built around that move. It runs at 138 BPM.

## Route the bass to one bus

Four tracks feed a bus called **Undertow**: *Sub current*, *Reed teeth*, *Vapour chord* and *Foldback*. They move together, so the low end pumps as one thing instead of four.

On the Routing page, choose **Add bus**, then drag a cable from each track's output to the bus. The kick stays out: *Pressure kick* goes straight to Master.

## Sidechain compression settings for kick and bass

The purple cable in the picture runs from the kick to Undertow's **Key**. The kick's level now decides how far the bus is turned down. These are the compressor settings in the song:

| Setting | Value | What you hear |
| --- | --- | --- |
| Threshold | −17 dB | Soft kicks barely move the bus |
| Ratio | 2.7:1 | A clear dip, not a hole |
| Attack | 4 ms | The bass is out of the way almost at once |
| Release | 130 ms | It swells back just over a sixteenth note later (109 ms at 138 BPM) |

Start with the release. Shorter sounds tight and nervous. Longer gives you the slow house pump. Match it to the gaps in your own kick pattern.

The key and compressor settings are saved with the song. Studio draws the key cable, but it has no knobs for the bus compressor yet, so open Silt Relay to start from a bus that already ducks.

## Keep the bright sounds out of the sidechain

The plucks, bells and scrapes go to a second bus, **Objects**, that ignores the kick. Glassy sounds meet on **Pin bed** first, which then feeds Objects. The low end pumps while the detail on top stays still, and that contrast is what makes the movement easy to hear.

## More DAW routing ideas

- **Use two cables.** One track can feed several buses. Send a pluck to Objects, add a second cable to Undertow, and pull that one down until only a ghost of the pluck pumps.
- **Set the level on the cable.** Every cable has its own dB badge. Drag it.
- **Unplug to compare.** Pull the plug out, listen, then undo.

## Sidechain compression questions

### What attack and release should I use?

Start with a 4 ms attack. For the release, divide 15,000 by your tempo to get a sixteenth note in milliseconds: 117 ms at 128 BPM. Go longer for a house pump, shorter for techno and drum and bass.

### Should I sidechain the whole mix?

Usually just the sounds that share space with the kick: sub, bass and low pads. Leave hats, vocals and bells alone, unless the pump is the point.

### Can I sidechain without a compressor?

Yes. Any level that dips on the beat does the job, so an LFO on a [gain module](/learn/modules/) works too. A kick in the key follows your pattern when you change it. An LFO doesn't.

A [granular pad](/blog/grain-clouds/) is a great thing to duck next.
