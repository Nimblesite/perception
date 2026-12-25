"""Sings the user's own recording: each spoken syllable is stretched to its note and moved to its pitch.

No neural singer: WORLD (modified BSD) takes the recording apart and puts it back together, so the speaker keeps their own
voice and accent. The time goes on finding the sounds, not on singing them.
"""

from __future__ import annotations

import numpy as np
import score
import voices

RATE = 24000
HOP = 0.005
GLIDE = 0.05  # a vowel moves away from the sound before it, and towards the one after, at the pace of speech
Piece = tuple[float, float, float, float, bool]


def held(pitch: np.ndarray, rises: float, falls: float) -> tuple[float, float]:
    """The part of a vowel worth holding: its longest voiced run, leaving a breathy start or end to the consonants."""
    a, b = (
        round(rises / HOP),
        max(round(falls / HOP), round(rises / HOP) + 1),
    )
    edges = np.flatnonzero(
        np.diff(np.concatenate([[0], pitch[a:b] > 0, [0]]).astype(int))
    )
    runs = list(zip(edges[::2], edges[1::2]))
    if not runs:
        return rises, falls
    first, last = max(runs, key=lambda r: r[1] - r[0])
    return (
        ((a + first) * HOP, (a + last) * HOP)
        if (last - first) * HOP >= 0.03
        else (rises, falls)
    )


def fill(opens: float, closes: float, rises: float, falls: float) -> list[Piece]:
    """The vowel's middle fills the note, so the mouth's movements at its ends are never drawn out."""
    move = min(GLIDE, (falls - rises) / 4, (closes - opens) / 4)
    return [
        (opens, opens + move, rises, rises + move, True),
        (opens + move, closes - move, rises + move, falls - move, True),
        (closes - move, closes, falls - move, falls, True),
    ]


def warp(
    sung: list[score.Sung], spoken: list[tuple[float, float, float, float]]
) -> list[Piece]:
    """(sung from, sung to, spoken from, spoken to, is the vowel): consonants keep their pace, the vowel fills the note."""
    pieces: list[Piece] = []
    floor = 0.0
    for syllable, (first, rises, falls, last) in zip(sung, spoken):
        beat, ends = syllable.tones[0].start, syllable.end
        opens = max(beat - (rises - first), floor)
        closes = max(ends - (last - falls), beat + 0.5 * (ends - beat))
        pieces += [
            (opens, beat, rises - (beat - opens), rises, False),
            *fill(beat, closes, rises, falls),
            (closes, ends, max(falls, last - (ends - closes)), last, False),
        ]
        floor = ends
    return [p for p in pieces if p[1] - p[0] > HOP]


def sing(
    sung: list[score.Sung], seconds: float, voice: voices.Voice
) -> tuple[np.ndarray, int]:
    import pyworld

    samples = voice.samples(RATE).astype(np.float64)
    spoken = voices.syllables(samples, RATE, [(s.word, s.phones) for s in sung])
    pitch, at = pyworld.harvest(
        samples, RATE, frame_period=HOP * 1000, f0_floor=60, f0_ceil=700
    )
    shape = pyworld.cheaptrick(samples, pitch, at, RATE)
    breath = pyworld.d4c(samples, pitch, at, RATE)
    spoken = [
        (first, *held(pitch, rises, falls), last)
        for first, rises, falls, last in spoken
    ]
    size = int(seconds / HOP)
    source, on, vowel = np.zeros(size), np.zeros(size), np.zeros(size, dtype=bool)
    for begin, end, first, last, is_vowel in warp(sung, spoken):
        here = slice(round(begin / HOP), min(round(end / HOP), size))
        source[here] = (
            np.linspace(first, last, here.stop - here.start, endpoint=False) / HOP
        )
        on[here], vowel[here] = 1.0, is_vowel
    low = np.clip(source.astype(int), 0, len(pitch) - 2)
    mix = (source - low).clip(0, 1)[:, None]
    # Blending log spectra keeps a stretched vowel moving, not stepping.
    envelope = np.exp((1 - mix) * np.log(shape[low]) + mix * np.log(shape[low + 1]))
    noise = (1 - mix) * breath[low] + mix * breath[low + 1]
    # A vowel is always sung, even one that was half whispered.
    voiced = (pitch[low] > 0) & (on > 0)
    melody = score.curve(sung, seconds)
    tuned = np.interp(
        np.arange(size) * HOP * score.CURVE, np.arange(len(melody)), melody
    )
    tuned = np.where(voiced | vowel, tuned, 0.0)
    noise = np.where((vowel & ~voiced)[:, None], np.minimum(noise, 0.5), noise)
    # Speech swings in level more than a sung line does: bring each vowel half way to the middle.
    level = 10 * np.log10(shape.mean(axis=1) + 1e-12)[low]
    gain = 10 ** (
        np.where(vowel, 0.5 * (np.median(level[vowel]) - level).clip(-12, 12), 0.0) / 10
    )
    fade = np.convolve(on, np.hanning(9) / np.hanning(9).sum(), "same") * on
    out = pyworld.synthesize(
        tuned,
        np.ascontiguousarray(envelope * (gain * fade**2 + 1e-9)[:, None]),
        np.ascontiguousarray(noise.clip(0, 1)),
        RATE,
        HOP * 1000,
    )
    return out[: int(seconds * RATE)].astype(np.float32), RATE
