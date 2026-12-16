---
layout: post.njk
tags: post
title: "Clean Distortion Without Aliasing: Waveshaping and Oversampling"
description: "How to use distortion and waveshaping without aliasing. When to use oversampling, why your bounce sounds different, and how to keep a mix clean."
date: "2026-11-18"
readTime: "4 min read"
tag: "Sound"
image: "/screens/patch-codex.png"
alt: "Modular synth patch in Perception Studio: a wavetable into a filter into a gain, with every cable in view"
---

You add a little drive and the top end turns to fizz. You bounce the song and it comes back louder than you mixed it. Something in the chain did that, and nobody told you.

Perception doesn't do things behind your back. Here is how to get **clean distortion**, and a bounce that matches your mix.

## Why your bounce sounds different from your mix

In many setups it is a limiter or an automatic gain stage you forgot about. Perception has no safety limiter on Master and no automatic gain. If your mix clips, you hear it clip. If you want a limiter or some glue, you add it where you can see it.

So the mix you hear is the mix you export. It also means loudness is up to you: leave headroom while you build, then bring the level up at the end.

## What is aliasing in distortion?

Distortion adds harmonics. When they go higher than digital audio can hold, they fold back down as notes that don't belong to your chord. That is **aliasing**: the harsh, metallic edge you get when you push a bright lead.

## How to stop aliasing: antialiasing and oversampling

The **Waveshaper** holds aliasing back with two controls:

- **Antiderivative antialiasing** removes most of the fold-back. Leave it on for leads, bells and anything high.
- **2x oversampling** runs the distortion at twice the rate for a smoother top end. Use it when you drive hard.

Turn both off when you want the dirt. Cheap digital grit is a sound too.

| Sound | Antialiasing | Oversampling |
| --- | --- | --- |
| Bright lead or bell | On | On when driven hard |
| Saturated bass | On | Off is often enough |
| Lo-fi drums | Off | Off |

To hear the difference, play a high note, push the drive and slide the pitch up. With both controls off you hear faint notes sliding *down*. That is the aliasing.

## Physical modelling strings that stay in tune

**Physical modelling** builds plucked and bowed strings from tiny echoes going round and round, hundreds of times a second. A small error on every lap turns into a string that blooms, dies early or whistles. **Allpass dispersion**, the module that gives a string its stiff, piano-wire edge, changes when each frequency arrives without making any of them louder or quieter.

Try it: **Exciter → Waveguide string → Allpass dispersion → Audio Output**. Raise the coefficient and the pluck moves from nylon towards steel.

## Audio DSP you can trust

The sound-making maths in Perception is checked by mathematical proof as well as by listening, and it is checked again on every change. You never need to think about it. If you're curious, [there's a page on it](/learn/proofs/).

Next, give that clean bass some movement with [sidechain compression](/blog/unlimited-routing/), or look up every control in the [module reference](/learn/modules/).
