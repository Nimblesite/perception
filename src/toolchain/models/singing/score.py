"""Words onto notes: which syllable is sung when, at what pitch, and the pitch curve a voice makes of it.

Times are seconds from the start of the clip. A sung syllable's vowel lands on its note; its consonants come before it.
"""

from __future__ import annotations

import functools
import itertools
import math
import os
import re
from dataclasses import dataclass, replace
from pathlib import Path

import numpy as np

HOME = Path(
    os.environ.get("PERCEPTION_MODELS", Path.home() / ".cache/perception/models")
)
CURVE = 50  # pitch values a second
ROOM = 0.5  # silence before the first note, for its consonants
TAIL = 0.6
JOIN = 0.12  # a shorter gap between two notes is sung through
SHORTEST = 0.12  # seconds; a note is never split below this
# English syllable openings, in ARPABET. A cluster of these between two vowels opens the second syllable.
OPENINGS = (
    "B,CH,D,DH,F,G,HH,JH,K,L,M,N,P,R,S,SH,T,TH,V,W,Y,Z,B L,B R,B Y,D R,D W,F L,F R,F Y,G L,G R,HH Y,K L,K R,K W,K Y,"
    "M Y,P L,P R,P Y,S K,S L,S M,S N,S P,S T,S W,SH R,T R,T W,TH R,V Y,S K R,S K W,S P L,S P R,S T R"
)
ONSETS = frozenset(tuple(group.split()) for group in OPENINGS.split(","))
# Seconds a singer gives each consonant before the beat; any other takes PLAIN.
LEAD = {
    "S": 0.09,
    "SH": 0.09,
    "CH": 0.07,
    "F": 0.07,
    "TH": 0.06,
    "Z": 0.06,
    "HH": 0.05,
    "JH": 0.05,
}
PLAIN = 0.03


@dataclass(frozen=True)
class Tone:
    pitch: int
    start: float
    end: float


@dataclass(frozen=True)
class Sung:
    """One syllable. `opens` is where its consonants begin; `tones` are its notes, more than one when it is slurred."""

    phones: tuple[str, ...]
    word: int
    opens: float
    tones: tuple[Tone, ...]

    @property
    def end(self) -> float:
        return self.tones[-1].end


def words_of(text: str) -> list[str]:
    return re.findall(r"[A-Za-z]+(?:'[A-Za-z]+)*", text)


@functools.cache
def _dictionary() -> dict[str, list[str]]:
    """The CMU Pronouncing Dictionary, each word's first reading."""
    file = HOME / "singing/nltk/corpora/cmudict/cmudict"
    said: dict[str, list[str]] = {}
    for entry in file.read_text(encoding="latin-1").splitlines():
        word, _, *phones = entry.split()
        said.setdefault(word.lower(), phones)
    return said


@functools.cache
def _guesser():
    os.environ["NLTK_DATA"] = str(HOME / "singing/nltk")
    from g2p_en import (
        G2p,
    )  # five seconds to load, so only a word the dictionary lacks pays for it

    return G2p()


def spell(word: str) -> list[str]:
    known = _dictionary().get(word.lower())
    return known or [
        p for p in _guesser()(word.lower()) if re.fullmatch(r"[A-Z]+\d?", p)
    ]


def vowel(phone: str) -> bool:
    return phone[-1].isdigit()


def split(phones: list[str]) -> list[tuple[str, ...]]:
    """A word's phones as syllables, giving each vowel the longest opening English allows."""
    vowels = [i for i, p in enumerate(phones) if vowel(p)]
    if not vowels:
        return [tuple(phones)]
    cuts = [0]
    for before, after in itertools.pairwise(vowels):
        cut = after
        while cut - 1 > before and tuple(phones[cut - 1 : after]) in ONSETS:
            cut -= 1
        cuts.append(cut)
    return [tuple(phones[a:b]) for a, b in zip(cuts, cuts[1:] + [len(phones)])]


def syllables(text: str) -> list[tuple[int, tuple[str, ...]]]:
    """Every syllable of `text` with the index of its word."""
    said = [spell(w) for w in words_of(text)]
    return [(i, s) for i, phones in enumerate(said) if phones for s in split(phones)]


def lead(phones: tuple[str, ...]) -> float:
    total = 0.0
    for phone in phones:
        if vowel(phone):
            break
        total += LEAD.get(phone, PLAIN)
    return total


def line(tones: list[Tone]) -> list[Tone]:
    """One note at a time: of notes struck together the highest sings, and each ends where the next begins."""
    top: list[Tone] = []
    for tone in sorted(tones, key=lambda t: (t.start, -t.pitch)):
        if top and tone.start - top[-1].start < 0.03:
            continue
        if top and top[-1].end > tone.start:
            top[-1] = replace(top[-1], end=tone.start)
        top.append(tone)
    return top


def shared(tones: list[Tone], count: int) -> list[tuple[Tone, ...]]:
    """`count` groups of notes, one a syllable: spare notes slur onto the one before, missing ones split the longest."""
    groups = [[tone] for tone in tones]
    while len(groups) < count:
        at = max(
            range(len(groups)), key=lambda i: groups[i][0].end - groups[i][0].start
        )
        tone = groups[at][0]
        middle = (tone.start + tone.end) / 2
        if middle - tone.start < SHORTEST:
            raise ValueError(
                f"{count} syllables do not fit the melody's {len(tones)} notes"
            )
        groups[at : at + 1] = [
            [replace(tone, end=middle)],
            [replace(tone, start=middle)],
        ]
    while len(groups) > count:
        # The pair closest together and shortest is the least noticed as one syllable.
        at = min(
            range(1, len(groups)),
            key=lambda i: (
                round(groups[i][0].start - groups[i - 1][-1].end, 2),
                groups[i][-1].end - groups[i][0].start,
            ),
        )
        groups[at - 1 : at + 1] = [groups[at - 1] + groups[at]]
    return [tuple(g) for g in groups]


def place(text: str, tones: list[Tone]) -> list[Sung]:
    """`text` sung on `tones`. Raises ValueError when there is nothing to sing or no way to fit it."""
    said, melody = syllables(text), line(tones)
    if not said:
        raise ValueError("there are no words to sing")
    if not melody:
        raise ValueError("there is no melody to sing")
    sung: list[Sung] = []
    for (word, phones), notes in zip(said, shared(melody, len(said))):
        opens = notes[0].start - lead(phones)
        if sung:
            last = sung[-1]
            opens = max(opens, last.tones[-1].start + SHORTEST / 2)
            end = opens if opens - last.end < JOIN else last.end
            sung[-1] = replace(
                last, tones=(*last.tones[:-1], replace(last.tones[-1], end=end))
            )
        sung.append(Sung(phones, word, opens, notes))
    return sung


def hertz(pitch: float) -> float:
    return 440.0 * 2 ** ((pitch - 69) / 12)


def curve(sung: list[Sung], seconds: float) -> np.ndarray:
    """The pitch in hertz, CURVE times a second, 0 at rest: quick glides between notes and vibrato on held ones."""
    at = np.arange(int(seconds * CURVE)) / CURVE
    out = np.zeros(len(at))
    before, until = 0.0, -math.inf
    for syllable in sung:
        for index, tone in enumerate(syllable.tones):
            opens = syllable.opens if index == 0 else tone.start
            here = (at >= opens) & (at < tone.end)
            since = at[here] - tone.start
            source = before if opens - until < 0.03 else tone.pitch - 1.0
            pitch = source + (tone.pitch - source) / (
                1 + np.exp(-(since + 0.01) / 0.018)
            )
            if tone.end - tone.start > 0.7:
                pitch = pitch + 0.35 * np.clip((since - 0.35) / 0.35, 0, 1) * np.sin(
                    2 * np.pi * 5.6 * np.clip(since - 0.35, 0, None)
                )
            out[here] = hertz(0) * 2 ** (pitch / 12)
            before, until = tone.pitch, tone.end
    return out


def octave(tones: list[Tone], centre: float) -> int:
    """Semitones, a whole number of octaves, that bring the melody's middle nearest `centre`, a voice's comfortable note."""
    middle = sorted(t.pitch for t in tones)[len(tones) // 2]
    return 12 * round((centre - middle) / 12)
