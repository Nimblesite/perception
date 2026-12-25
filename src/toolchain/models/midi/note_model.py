"""The line protocol every note model speaks [LIVE-NOTES-MODELS]: one JSON event per line, in and out.

A model turns the track's context and a prompt into notes, one window of transport time after another. It answers each
`render` with `note` and `control` events on absolute 48 kHz frames inside that window, then one `done`.
"""

import json
import os
import sys
import time
from dataclasses import dataclass, field

RATE = 48000
SCALES = {"major": (0, 2, 4, 5, 7, 9, 11), "minor": (0, 2, 3, 5, 7, 8, 10)}
NAMES = (
    "C",
    "C sharp",
    "D",
    "E flat",
    "E",
    "F",
    "F sharp",
    "G",
    "A flat",
    "A",
    "B flat",
    "B",
)


@dataclass
class Shape:
    """The player's limits: `steps` places per beat, a pitch range and how many notes may start together."""

    steps: int = 4
    low: int = 36
    high: int = 84
    voices: int = 1


@dataclass
class Context:
    """The track the notes are for; the fields are TrackContext's own."""

    tempo: float = 120.0
    top: int = 4
    bottom: int = 4
    tonic: int = 0
    mode: str = "major"
    keyed: bool = False
    notes: list = field(default_factory=list)
    controls: list = field(default_factory=list)

    @staticmethod
    def read(doc, controls=()):
        key = doc.get("key") or {}
        return Context(
            float(doc["tempo"]),
            int(doc["meterTop"]),
            int(doc["meterBottom"]),
            int(key.get("tonic", 0)) % 12,
            key.get("mode", "major"),
            bool(key) and float(key.get("confidence", 1.0)) > 0.0,
            doc.get("notes", []),
            list(controls),
        )

    @property
    def beat(self):
        """Frames in one quarter-note beat."""
        return RATE * 60.0 / self.tempo

    @property
    def bar(self):
        """Quarter-note beats in one bar."""
        return self.top * 4.0 / self.bottom

    def allows(self, pitch):
        """Whether `pitch` is in the track's key; with no known key every pitch is."""
        return not self.keyed or (pitch - self.tonic) % 12 in SCALES[self.mode]

    def said(self):
        """The context in the words a text model reads."""
        key = f"in {NAMES[self.tonic]} {self.mode}, " if self.keyed else ""
        return f"{key}{self.top}/{self.bottom} time, {self.tempo:g} BPM"


@dataclass
class Note:
    """A note on the grid: `step` counts grid places from transport frame 0."""

    step: int
    length: int
    pitch: int
    velocity: float


def say(event):
    print(json.dumps(event, separators=(",", ":")), flush=True)


def frame_of(step, context, steps):
    return round(step * context.beat / steps)


def reach(end, bar, waiting):
    """The first place out of reach of a model choosing its next note. It may look a bar past the end, and so leave the rest
    of this bar silent. A bar of rest is music; two in a row is a player that has stopped, so one that is `waiting`, having
    rested the whole bar before, has to choose a place in this one."""
    return end if waiting else end + bar


def first_step(frame, context, steps):
    """The first grid place at or after `frame`; a bar line may be rounded one frame differently by the sender."""
    step = int(frame * steps / context.beat)
    while frame_of(step, context, steps) < frame - 1:
        step += 1
    return step


def emit(notes, context, shape):
    for note in notes:
        start = frame_of(note.step, context, shape.steps)
        stop = max(
            start + 1, frame_of(note.step + note.length, context, shape.steps) - 1
        )
        say(
            {
                "event": "note",
                "pitch": note.pitch,
                "velocity": round(note.velocity, 3),
                "on": True,
                "frame": start,
            }
        )
        say(
            {
                "event": "note",
                "pitch": note.pitch,
                "velocity": 0.0,
                "on": False,
                "frame": stop,
            }
        )


def abandoned(player):
    """Whether the note player that started this model is gone: killed, it could not end what it had started."""
    if not player:
        return False
    try:
        os.kill(int(player), 0)
    except ProcessLookupError:
        return True
    return False


def serve(manifest, load):
    """Print the manifest for `--describe`; otherwise load the model and answer events until `stop` or end of input."""
    if "--describe" in sys.argv[1:]:
        say(manifest)
        return
    model, context, shape, at = load(), Context(), Shape(), 0
    say({"event": "ready", "id": manifest["id"]})
    for line in sys.stdin:
        if abandoned(os.environ.get("NOTE_PLAYER")):
            return
        event = json.loads(line)
        kind = event["event"]
        if kind == "context":
            context = Context.read(event, context.controls)
        elif kind == "shape":
            shape = Shape(
                int(event["steps"]),
                int(event["low"]),
                int(event["high"]),
                int(event["voices"]),
            )
            context.controls = list(event.get("controls", []))
        elif kind == "prompt":
            model.steer(event["text"], int(event.get("seed", 0)))
        elif kind == "seek":
            if int(event["frame"]) != at:
                model.moved(at, int(event["frame"]))
            at = int(event["frame"])
        elif kind == "rest":
            time.sleep(int(event["milliseconds"]) / 1000.0)
            say({"event": "rested"})
        elif kind == "render":
            end = at + int(event["frames"])
            notes, controls = model.phrase(context, shape, at, end)
            emit(notes, context, shape)
            for control in controls:
                say(control)
            say({"event": "done", "frame": end})
            at = end
        elif kind == "stop":
            return
