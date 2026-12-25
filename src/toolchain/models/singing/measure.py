"""How well a clip was sung: the words a recogniser hears, each note's pitch error, and each vowel's distance from its beat."""

from __future__ import annotations

import functools
import re

import numpy as np

import score
import voices

HEARD_RATE = 16000


@functools.cache
def _recogniser():
    from faster_whisper import WhisperModel

    return WhisperModel("small.en", device="cpu", compute_type="int8")


def heard(samples: np.ndarray, rate: int) -> str:
    import librosa

    wave = librosa.resample(
        np.asarray(samples, dtype=np.float32), orig_sr=rate, target_sr=HEARD_RATE
    )
    return " ".join(
        part.text.strip()
        for part in _recogniser().transcribe(wave, condition_on_previous_text=False)[0]
    )


def missed(wanted: str, got: str) -> float:
    """Word error rate."""
    a, b = ([w.lower() for w in re.findall(r"[A-Za-z']+", t)] for t in (wanted, got))
    row = list(range(len(b) + 1))
    for i, word in enumerate(a, 1):
        before, row[0] = row[0], i
        for j, other in enumerate(b, 1):
            before, row[j] = (
                row[j],
                min(row[j] + 1, row[j - 1] + 1, before + (word != other)),
            )
    return row[-1] / max(1, len(a))


def cents(samples: np.ndarray, rate: int, sung: list[score.Sung]) -> list[float]:
    """Each note's middle pitch against the melody, leaving out its glide in; nan where no voice is heard."""
    pitch = voices.pitch(samples, rate, 0.01)
    out = []
    for tone in (t for s in sung for t in s.tones):
        part = pitch[int((tone.start + 0.08) * 100) : int((tone.end - 0.03) * 100)]
        part = part[part > 0]
        out.append(
            1200 * float(np.log2(np.median(part) / score.hertz(tone.pitch)))
            if len(part) > 4
            else float("nan")
        )
    return out


def timing(samples: np.ndarray, rate: int, sung: list[score.Sung]) -> list[float]:
    """Milliseconds from each syllable's beat to its vowel; negative is early."""
    near = [(s.opens - 0.25, s.end + 0.25) for s in sung]
    found = voices.syllables(samples, rate, [(s.word, s.phones) for s in sung], near)
    return [
        1000 * (rises - s.tones[0].start) for s, (_, rises, _, _) in zip(sung, found)
    ]


def report(samples: np.ndarray, rate: int, sung: list[score.Sung], words: str) -> dict:
    got = heard(samples, rate)
    pitch, late = (
        np.array(cents(samples, rate, sung)),
        np.array(timing(samples, rate, sung)),
    )
    return {
        "heard": got,
        "wordErrorRate": round(missed(words, got), 3),
        "notes": len(pitch),
        "unheardNotes": int(np.isnan(pitch).sum()),
        "medianCents": round(float(np.nanmedian(np.abs(pitch))), 1),
        "worstCents": round(float(np.nanmax(np.abs(pitch))), 1),
        "medianMs": round(float(np.median(np.abs(late))), 1),
        "worstMs": round(float(np.max(np.abs(late))), 1),
    }
