"""The line protocol every prompt-driven model speaks with Perception [SYNTH-ADVANCED-NEURAL].

Python, because the model runtimes (MLX, JAX, PyTorch) have no Osprey binding; Studio only sees this protocol.
One JSON event a line on standard input: context, prompt, note, control, lyrics, voice, render, stop. A manifest
declares what its model does with each; `docs/specs/synth/advanced.md` has the fields.
"""
from __future__ import annotations

import json
import math
import sys
from dataclasses import dataclass, field, replace
from typing import Iterator, TextIO

RATE = 48000
UNHEARD = ("control", "lyrics", "voice")  # valid events an instrument has no use for; its manifest says so
STEPS = "C C# D Eb E F F# G Ab A Bb B".split()


@dataclass(frozen=True)
class Note:
    pitch: int
    velocity: float
    start: int  # transport frame
    end: float  # transport frame; math.inf while a live key is held
    ahead: bool = True  # known early enough to be sent to the model ahead of its time

    def sounds(self, first: int, last: int) -> bool:
        return self.start < last and self.end > first


@dataclass
class Session:
    """What the adapter knows now: the prompt, the track's context and every note, from the clip or played live."""

    prompt: str = ""
    seed: int = 0
    context: dict = field(default_factory=dict)
    clip: list[Note] = field(default_factory=list)
    live: list[Note] = field(default_factory=list)
    position: int = 0
    lead: int = 0  # frames between giving the model a note and hearing it
    late: int = 0

    def notes(self) -> list[Note]:
        return self.clip + self.live

    def take(self, event: dict) -> None:
        """Apply one event that is neither render nor stop."""
        kind = event["event"]
        if kind == "context":
            self.context = event
            frames = 60 / event["tempo"] * RATE
            self.clip = [
                Note(n["pitch"], n["velocity"], round(n["start"] * frames), round((n["start"] + n["length"]) * frames))
                for n in event["notes"]
            ]
        elif kind == "prompt":
            self.prompt, self.seed = event["text"], int(event.get("seed", 0))
        elif kind == "note":
            self.play(event)
        elif kind not in UNHEARD:
            raise ValueError(f"unknown event {kind!r}")

    def play(self, event: dict) -> None:
        """A live key. Frame -1 is now; a note-on already past is dropped and counted, never played late."""
        pitch = int(event["pitch"])
        if not 0 <= pitch <= 127:
            raise ValueError(f"pitch {pitch} is not a MIDI note")
        at = self.position if event["frame"] < 0 else int(event["frame"])
        if event["on"]:
            if at < self.position:
                self.late += 1
            else:
                self.live.append(Note(pitch, float(event["velocity"]), at, math.inf, at >= self.position + self.lead))
            return
        self.live = [
            replace(n, end=max(at, n.start + 1)) if n.pitch == pitch and n.end == math.inf else n
            for n in self.live
        ]


def events(source: TextIO) -> Iterator[dict]:
    for line in source:
        if line.strip():
            yield json.loads(line)


def words(context: dict) -> str:
    """The context as prompt text, for a model with no input for it."""
    key = context["key"]
    name = f"{STEPS[key['tonic']]} {key['mode']}, " if key["confidence"] > 0 else ""
    return f"{name}{context['tempo']:g} BPM, {context['meterTop']}/{context['meterBottom']} time"


def tell(**fields: object) -> None:
    """Adapter news goes to standard error: standard output carries only audio."""
    print(json.dumps(fields), file=sys.stderr, flush=True)
