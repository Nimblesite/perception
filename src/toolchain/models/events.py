"""The line protocol every prompt-driven model speaks with Perception [SYNTH-ADVANCED-NEURAL].

Python, because the model runtimes (MLX, JAX, PyTorch) have no Osprey binding; Studio only sees this protocol.
One JSON event a line on standard input: context, prompt, note, control, lyrics, voice, render, stop. A manifest
declares what its model does with each; `docs/specs/synth/advanced.md` has the fields.
"""

from __future__ import annotations

import json
import math
import sys
from collections.abc import Iterator
from dataclasses import dataclass, field, replace
from pathlib import Path
from typing import TextIO

RATE = 48000
UNHEARD = (
    "lyrics",
    "voice",
)  # valid events an instrument has no use for; its manifest says so
STEPS = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]


@dataclass(frozen=True)
class Note:
    pitch: int
    velocity: float
    start: int  # transport frame
    end: float  # transport frame; math.inf while a live key is held

    def sounds(self, first: int, last: int) -> bool:
        return self.start < last and self.end > first


def manifest(maker: str) -> dict:
    """What a model says about itself, from the file beside its adapter that Studio reads too."""
    return json.loads(
        (Path(__file__).parent / f"{maker}.json").read_text(encoding="utf-8")
    )


def frame(context: dict, beat: float) -> int:
    """The transport frame of a beat, through every tempo the song has had by then."""
    seconds, spans = (
        0.0,
        context.get("timing") or [{"beat": 0.0, "tempo": context["tempo"]}],
    )
    for span, following in zip(spans, [*spans[1:], {"beat": math.inf}]):
        seconds += (
            max(min(beat, following["beat"]) - span["beat"], 0) * 60 / span["tempo"]
        )
    return round(seconds * RATE)


@dataclass
class Session:
    """What the adapter knows now: the prompt, the track's context and every note, from the clip or played live."""

    prompt: str = ""
    seed: int = 0
    settings: list[dict] = field(
        default_factory=list
    )  # the manifest's, each with its range and first value
    turns: list[tuple[int, str, float]] = field(
        default_factory=list
    )  # each change to a setting, and its frame
    drums: bool = False  # every note is a hit
    played: bool = False  # notes are known only as they are played, so the model cannot run ahead of them
    context: dict = field(default_factory=dict)
    clip: list[Note] = field(default_factory=list)
    live: list[Note] = field(default_factory=list)
    position: int = 0  # the next transport frame heard
    given: int = 0  # the next transport frame the model hears, at or past `position`
    late: int = 0

    def notes(self) -> list[Note]:
        return self.clip + self.live

    def take(self, event: dict) -> None:
        """Apply one event that is neither render nor stop."""
        kind = event["event"]
        if kind == "context":
            self.context = event
            self.clip = [
                Note(
                    n["pitch"],
                    n["velocity"],
                    frame(event, n["start"]),
                    frame(event, n["start"] + n["length"]),
                )
                for n in event["notes"]
            ]
        elif kind == "prompt":
            self.prompt, self.seed = event["text"], int(event.get("seed", 0))
            self.drums, self.played = (
                event.get("drums", self.drums),
                event.get("live", self.played),
            )
            for key, value in event.get("settings", {}).items():
                self.turn(key, value, 0)
        elif kind == "note":
            self.play(event)
        elif kind == "control":
            self.turn(
                event["address"],
                event["value"],
                self.position if event["frame"] < 0 else int(event["frame"]),
            )
        elif kind not in UNHEARD:
            raise ValueError(f"unknown event {kind!r}")

    def turn(self, key: str, value: float, at: int) -> None:
        """A setting changes at a frame. One the model does not have, or a value past its range, is refused."""
        known = next((s for s in self.settings if s["key"] == key), None)
        if known is None:
            raise ValueError(f"this model has no setting {key!r}")
        if not known["minimum"] <= value <= known["maximum"]:
            raise ValueError(
                f"{known['label']} goes from {known['minimum']} to {known['maximum']}, not {value}"
            )
        self.turns.append((at, key, float(value)))

    def value(self, key: str, at: int) -> float:
        """What a setting is at a frame: its latest change by then, or where the model starts it."""
        turned = [
            (when, order, value)
            for order, (when, name, value) in enumerate(self.turns)
            if name == key and when <= at
        ]
        return (
            max(turned)[2]
            if turned
            else next(s["initial"] for s in self.settings if s["key"] == key)
        )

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
                self.live.append(
                    Note(pitch, float(event["velocity"]), max(at, self.given), math.inf)
                )
            return
        self.live = [
            replace(n, end=max(at, n.start + 1))
            if n.pitch == pitch and n.end == math.inf
            else n
            for n in self.live
        ]


def events(source: TextIO) -> Iterator[dict]:
    for line in source:
        if line.strip():
            yield json.loads(line)


def chord(context: dict, at: int) -> set[int]:
    """The pitch classes of the chord the song is on at a transport frame; none where its notes spell no chord."""
    bar = 0
    while (
        frame(context, (bar + 1) * 4 * context["meterTop"] / context["meterBottom"])
        <= at
    ):
        bar += 1
    shapes = {"major": (0, 4, 7), "minor": (0, 3, 7)}
    here = next(
        (c for c in context["chords"] if c["bar"] == bar),
        {"root": 0, "quality": "none"},
    )
    return {(here["root"] + step) % 12 for step in shapes.get(here["quality"], ())}


def words(context: dict) -> str:
    """The context as prompt text, for a model with no input for it."""
    key = context["key"]
    name = f"{STEPS[key['tonic']]} {key['mode']}, " if key["confidence"] > 0 else ""
    return f"{name}{context['tempo']:g} BPM, {context['meterTop']}/{context['meterBottom']} time"


def tell(**fields: object) -> None:
    """Adapter news goes to standard error: standard output carries only audio."""
    print(json.dumps(fields), file=sys.stderr, flush=True)
