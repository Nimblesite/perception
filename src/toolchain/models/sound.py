"""One recorded sound turned into an instrument: find its steadiest note, hold it for as long as a key is down, and play
it at any pitch from the exact frame a note starts on [SYNTH-ADVANCED-NEURAL-INSTRUMENT].
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

RATE = 48000
WINDOW, HOP = 9600, 4800  # pitch is read over 200 ms, ten times a second
LOWEST, HIGHEST = 50.0, 900.0  # Hz
STEADY = 0.35  # semitones a held note may wander
QUIET = 0.1  # of the loudest window: below it is silence
JOIN = 4800  # 100 ms from the end of the held part back into its start
HELD = 40 * RATE  # longer than any note a track can hold


@dataclass(frozen=True)
class Sound:
    samples: np.ndarray  # stereo; a held sound goes on for HELD frames
    root: float | None  # its pitch as a MIDI note, or None for a hit


def pitch(sound: np.ndarray) -> tuple[float, float]:
    """The MIDI pitch of a mono window by autocorrelation, and how surely it is one low note, 0 to 1."""
    size, taper = 4 * len(sound), np.hanning(len(sound))
    curve, bias = (
        np.fft.irfft(np.abs(np.fft.rfft(x, size)) ** 2)
        for x in ((sound - sound.mean()) * taper, taper)
    )
    first, last = int(RATE / HIGHEST), int(RATE / LOWEST)
    match = curve[first:last] / (curve[0] + 1e-12) / (bias[first:last] / bias[0])
    peaks = np.flatnonzero((match[1:-1] >= match[:-2]) & (match[1:-1] >= match[2:])) + 1
    strong = peaks[match[peaks] > 0.9 * match.max()] if len(peaks) else peaks
    lag = int(strong[0]) if len(strong) else int(match.argmax())
    tone = RATE / (first + lag)
    return 69 + 12 * float(np.log2(tone / 440)), float(match[lag]) * grounded(
        sound * taper, tone
    )


def grounded(sound: np.ndarray, tone: float) -> float:
    """The share of the energy on the tone's first four partials. A chord repeats too, but far below its own notes."""
    power = np.abs(np.fft.rfft(sound)) ** 2
    hertz = np.arange(len(power)) * RATE / len(sound)
    partial = np.round(hertz / tone)
    near = (
        (partial >= 1)
        & (partial <= 4)
        & (np.abs(hertz - partial * tone) < 0.03 * partial * tone + 10)
    )
    return float(power[near].sum() / (power[hertz > 30].sum() + 1e-12))


def steadiest(mono: np.ndarray) -> tuple[int, int, float, float]:
    """The first and last frames and the pitch of the longest, clearest held note, and how clear it is, 0 to 1."""
    windows = [mono[at : at + WINDOW] for at in range(0, len(mono) - WINDOW, HOP)]
    levels = np.array([np.sqrt(np.mean(w**2)) for w in windows])
    heard = [
        (*pitch(w), level > QUIET * levels.max()) for w, level in zip(windows, levels)
    ]
    best, start = (0.0, 0, 1), 0
    for at in range(1, len(heard) + 1):
        run = heard[start:at]
        middle = float(np.median([p for p, _, _ in run]))
        if at == len(heard) or abs(heard[at][0] - middle) > STEADY or not heard[at][2]:
            best = max(best, (sum(clear for _, clear, loud in run if loud), start, at))
            start = at
    total, low, high = best
    middle = float(np.median([p for p, _, _ in heard[low:high]]))
    return low * HOP, (high - 1) * HOP + WINDOW, middle, float(total) / (high - low)


def looped(part: np.ndarray) -> np.ndarray:
    """The held part joined to itself, equal power, until it outlasts any note."""
    join = min(JOIN, len(part) // 3)
    ramp = np.sin(np.linspace(0, np.pi / 2, join, dtype=np.float32))[:, None]
    body = part[join:].copy()
    body[-join:] = body[-join:] * ramp[::-1] + part[:join] * ramp
    return np.concatenate([part[:join], np.tile(body, (HELD // len(body) + 1, 1))])[
        :HELD
    ]


def level(sound: np.ndarray) -> np.ndarray:
    return sound * np.float32(0.5 / (np.abs(sound).max() + 1e-9))


def held(take: np.ndarray) -> Sound:
    """The take's steadiest note, playable at any pitch."""
    low, high, root, _ = steadiest(take.mean(axis=1))
    return Sound(level(looped(take[low:high])), root)


def hit(take: np.ndarray) -> Sound:
    """The take's hardest hit, from just before it to the next one or a second later."""
    mono = np.abs(take).max(axis=1)
    blocks = mono[: len(mono) // 240 * 240].reshape(-1, 240).max(axis=1)
    rise = np.diff(blocks, prepend=0.0)
    first = int(rise.argmax())
    later = np.flatnonzero(rise[first + 20 : first + 200] > 0.6 * rise[first])
    last = first + 20 + int(later[0]) if len(later) else first + 200
    part = take[max(first * 240 - 48, 0) : last * 240].copy()
    part[-480:] *= np.linspace(1, 0, len(part[-480:]), dtype=np.float32)[:, None]
    return Sound(level(part), None)


def read(sound: Sound, key: int, first: int, frames: int) -> np.ndarray:
    """`frames` of the sound at a key's pitch, from `first` frames after it started."""
    speed = 1.0 if sound.root is None else 2 ** ((key - sound.root) / 12)
    at = np.arange(first, first + frames) * speed
    whole = np.arange(len(sound.samples))
    low, high = max(int(at[0]), 0), min(int(at[-1]) + 2, len(whole))
    if low >= high:
        return np.zeros((frames, 2), dtype=np.float32)
    sides = [
        np.interp(at, whole[low:high], sound.samples[low:high, side], left=0, right=0)
        for side in (0, 1)
    ]
    return np.stack(sides, axis=1).astype(np.float32)
