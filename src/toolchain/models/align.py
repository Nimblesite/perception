"""Put each note a model plays on the exact transport frame its MIDI note names [SYNTH-ADVANCED-NEURAL-INSTRUMENT].

A model answers a note late, by a delay that differs from note to note, and hears it on a coarse step. The instrument
runs the model ahead of the transport, finds where each attack really came out, and reads the model's audio from the
offset that lands that attack on its frame, crossfading between offsets just before it.
"""

from __future__ import annotations

import numpy as np

WINDOW, HOP = 2048, 120  # 43 ms analysed every 2.5 ms
SPAN = 16  # an attack is the largest rise between the 40 ms before a moment and the 40 ms after it
BEFORE, AFTER = (
    1440,
    5760,
)  # how far round the usual delay an attack is looked for: 30 ms sooner, 120 ms later
MARGIN = (
    SPAN * HOP + WINDOW // 2
)  # sound the first and last moments looked at still need on either side
FADE, GUARD = 384, 96  # an 8 ms crossfade that ends 2 ms before the attack
CLEAR = 0.35  # a rise of this share of the loudest moment is an attack; below it the usual delay is trusted
RATE = 48000


def partials(pitches: list[int]) -> np.ndarray:
    """Which spectrum bins hold the notes' first eight partials; every bin when a hit has no pitch."""
    if not pitches:
        return np.ones(WINDOW // 2 + 1, dtype=bool)
    chosen = np.zeros(WINDOW // 2 + 1, dtype=bool)
    for pitch in pitches:
        for partial in range(1, 9):
            middle = round(440 * 2 ** ((pitch - 69) / 12) * partial * WINDOW / RATE)
            if 0 < middle < WINDOW // 2:
                chosen[middle - 1 : middle + 2] = True
    return chosen


def attack(sound: np.ndarray, pitches: list[int]) -> int | None:
    """The frame of a mono window where the notes' own partials rise most, or None when nothing stands out."""
    if len(sound) < 2 * MARGIN + HOP:
        return None
    frames = np.lib.stride_tricks.sliding_window_view(sound, WINDOW)[
        ::HOP
    ] * np.hanning(WINDOW)
    power = np.abs(np.fft.rfft(frames, axis=1))[:, partials(pitches)] ** 2
    level = power.sum(axis=1) ** 0.25
    total = np.concatenate([[0.0], np.cumsum(level / (level.max() + 1e-9))])
    moments = np.arange(SPAN, len(level) - SPAN)
    rise = (total[moments + SPAN] - 2 * total[moments] + total[moments - SPAN]) / SPAN
    best = int(rise.argmax())
    return int(moments[best]) * HOP + WINDOW // 2 if rise[best] >= CLEAR else None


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
            start = turn[0] - GUARD - FADE - first if turn else frames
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
