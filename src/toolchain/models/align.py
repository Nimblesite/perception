"""Put each note a model plays on the exact transport frame its MIDI note names [SYNTH-ADVANCED-NEURAL-INSTRUMENT].

A model answers a note late, by a delay that differs from note to note, and hears it on a coarse step. The instrument
runs the model ahead of the transport, finds where each attack really came out, and reads the model's audio from the
offset that lands that attack on its frame, crossfading between offsets just before it.
"""

from __future__ import annotations

import numpy as np

MARGIN = 2880  # 60 ms of sound on either side of where an attack is looked for, so its loudness is known there
BEFORE, AFTER = (
    1440,
    5760,
)  # looked for from 30 ms before the usual delay to 120 ms after it
SMOOTH = 961  # frames, 20 ms: how fast a loudness may change
FADE, GUARD = 384, 96  # an 8 ms crossfade that ends 2 ms before the attack
CLEAR = 1.6  # a note that grows by less than this is not an attack; the usual delay is trusted
RATE = 48000


def partials(pitches: list[int], hertz: np.ndarray) -> np.ndarray:
    """Which spectrum bins hold the notes' first six partials; every bin when a hit has no pitch."""
    if not pitches:
        return np.ones(len(hertz), dtype=bool)
    tones = [
        440 * 2 ** ((pitch - 69) / 12) * partial
        for pitch in pitches
        for partial in range(1, 7)
    ]
    near = [
        (hertz > tone / 1.025) & (hertz < tone * 1.025) for tone in tones if tone < 9000
    ]
    return np.any(near, axis=0)


def loudness(sound: np.ndarray, pitches: list[int]) -> np.ndarray:
    """The level of the notes' own partials on every frame, with no delay."""
    spectrum = np.fft.rfft(sound)
    kept = partials(pitches, np.fft.rfftfreq(len(sound), 1 / RATE))
    taper = np.hanning(SMOOTH)
    return np.sqrt(
        np.convolve(
            np.fft.irfft(spectrum * kept, len(sound)) ** 2, taper / taper.sum(), "same"
        )
    )


def attack(sound: np.ndarray, pitches: list[int]) -> int | None:
    """The frame of a mono window where the notes are half way up to their loudest, or None when nothing grows."""
    if len(sound) <= 2 * MARGIN:
        return None
    level = loudness(sound, pitches)
    top = MARGIN + int(level[MARGIN:-MARGIN].argmax())
    floor = level[MARGIN - MARGIN // 3 : top + 1].min()
    if level[top] < CLEAR * floor + 1e-9:
        return None
    below = np.flatnonzero(level[MARGIN:top] < (floor + level[top]) / 2)
    return MARGIN + int(below[-1]) if len(below) else MARGIN


class Aligner:
    """Reads a growing recording of the model at the offsets that put its attacks on time."""

    def __init__(self, delay: int) -> None:
        self.raw = np.zeros((0, 2), dtype=np.float32)
        self.base = 0  # transport frame of raw[0]
        self.delay = delay  # the usual frames between sending a note and hearing it
        self.offset = delay
        self.turns: list[
            tuple[int, int]
        ] = []  # (transport frame of the attack, offset from there on)
        self.measured: list[int] = []

    def feed(self, sound: np.ndarray) -> None:
        self.raw = np.concatenate([self.raw, sound])

    def note(self, sent: int, due: int, pitches: list[int]) -> None:
        """Notes given to the model on the step at `sent` are to be heard at `due`; call it once the attack is fed."""
        usual = sent + self.delay
        first = usual - BEFORE - MARGIN
        found = attack(
            self.taken(first, BEFORE + AFTER + 2 * MARGIN).mean(axis=1), pitches
        )
        heard = first + found if found is not None else usual
        if found is not None:
            self.measured.append(heard - sent)
        self.turns.append((due, heard - due))

    def read(self, first: int, frames: int) -> np.ndarray:
        """The aligned sound of `frames` transport frames from `first`."""
        out, at = np.zeros((frames, 2), dtype=np.float32), 0
        while at < frames:
            turn = self.turns[0] if self.turns else None
            start = self.crossing(turn) - first if turn else frames
            until = min(max(start, at), frames)
            out[at:until] = self.taken(first + at + self.offset, until - at)
            at = until
            if turn and at < frames:
                fade = min(FADE, frames - at)
                mix = (np.arange(fade, dtype=np.float32) / FADE)[:, None]
                old, new = (
                    self.taken(first + at + off, fade) for off in (self.offset, turn[1])
                )
                out[at : at + fade] = old * np.cos(mix * np.pi / 2) + new * np.sin(
                    mix * np.pi / 2
                )
                at, self.offset = at + fade, turn[1]
                self.turns.pop(0)
        self.forget(first + frames)
        return out

    def crossing(self, turn: tuple[int, int]) -> int:
        """Where to start changing to a new offset. An attack that came sooner than the last one is already in what the
        old offset plays before its frame, so the change comes that much earlier, inside the note before."""
        return turn[0] - GUARD - FADE - max(self.offset - turn[1], 0)

    def taken(self, first: int, frames: int) -> np.ndarray:
        """`frames` of the recording from transport frame `first`; silence outside it."""
        sound = np.zeros((frames, 2), dtype=np.float32)
        low, high = (
            max(first - self.base, 0),
            min(first - self.base + frames, len(self.raw)),
        )
        if high > low:
            sound[low - (first - self.base) : high - (first - self.base)] = self.raw[
                low:high
            ]
        return sound

    def forget(self, played: int) -> None:
        """Drop sound no later read can reach."""
        spare = played - 48000 - self.base
        if spare > 0:
            self.raw, self.base = self.raw[spare:], self.base + spare
