---
layout: post.njk
tags: post
title: "What You Patch Is What You Hear"
description: "No hidden limiter, no secret gain, no surprise fizz. What Perception's clean sound means for your mix, and how to use it."
date: "2026-11-18"
readTime: "3 min read"
tag: "Sound"
image: "/screens/patch-codex.png"
alt: "The tablepad patch: a wavetable into a filter into a gain, with every cable in view"
---

You add a little drive and the top end turns to fizz. You bounce the song and it comes back louder than you mixed it. Something in the chain did that, and nobody told you.

Perception doesn't do things behind your back.

## Nothing is hidden on the way out

There is no safety limiter on Master and no automatic gain. If your mix clips, you hear it clip. If you want a limiter or some glue, you add it where you can see it.

So the mix you hear is the mix you export. It also means loudness is up to you: leave headroom while you build, then bring the level up at the end.

## Drive it without the fizz

Distortion adds harmonics. When they go higher than digital audio can hold, they fold back down as notes that don't belong to your chord. That is the harsh, metallic edge you get when you push a bright lead.

The **Waveshaper** holds that back with two controls:

- **Antiderivative antialiasing** removes most of the fold-back. Leave it on for leads, bells and anything high.
- **2x oversampling** runs the distortion at twice the rate for a smoother top end. Use it when you drive hard.

Turn both off when you want the dirt. Cheap digital grit is a sound too.

## Strings and bells that stay in tune with themselves

Plucked and bowed strings are tiny echoes going round and round, hundreds of times a second. A small error on every lap turns into a string that blooms, dies early or whistles. **Allpass dispersion**, the module that gives a string its stiff, piano-wire edge, changes when each frequency arrives without making any of them louder or quieter.

Try it: **Exciter → Waveguide string → Allpass dispersion → Audio Output**. Raise the coefficient and the pluck moves from nylon towards steel.

## How we know

The sound-making maths in Perception is checked by mathematical proof as well as by listening, and it is checked again on every change. You never need to think about it. If you're curious, [there's a page on it](/learn/proofs/).
