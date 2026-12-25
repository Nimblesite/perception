"""A sine for every note: the adapter protocol's reference and its test, needing no model and no packages.

TONE_DELAY_MS makes it slow, to check that a song sounds the same however long a model takes [DAW-RENDER-CLOCK].
"""
from __future__ import annotations

import json
import math
import os
import struct
import sys
import time

import events

MANIFEST = {
    "id": "tone",
    "name": "Test tone",
    "licence": "The same as Perception",
    "delivery": "stream",
    "place": "local",
    "needs": "Nothing",
    "uses": [{"part": part, "how": "applied"} for part in ("notes", "velocity", "tempo")]
    + [{"part": part, "how": "ignored"} for part in ("meter", "key", "chords", "control", "seed", "audio")],
    "voices": [],
}


def sample(notes: list[events.Note], at: int) -> float:
    """Each sounding note starts at phase zero on its own frame."""
    return sum(
        0.2 * note.velocity * math.sin(2 * math.pi * 440 * 2 ** ((note.pitch - 69) / 12) * (at - note.start) / events.RATE)
        for note in notes
        if note.sounds(at, at + 1)
    )


def render(session: events.Session, frames: int) -> bytes:
    time.sleep(float(os.environ.get("TONE_DELAY_MS", "0")) / 1000)
    first, session.position = session.position, session.position + frames
    session.given = session.position
    nearby = [note for note in session.notes() if note.sounds(first, first + frames)]
    values = (sample(nearby, at) for at in range(first, first + frames))
    return b"".join(struct.pack("<2f", value, value) for value in values)


def main() -> None:
    if "--describe" in sys.argv:
        print(json.dumps(MANIFEST))
        return
    session = events.Session()
    for event in events.events(sys.stdin):
        if event["event"] == "stop":
            return
        if event["event"] == "render":
            sys.stdout.buffer.write(render(session, int(event["frames"])))
            sys.stdout.buffer.flush()
        else:
            session.take(event)


if __name__ == "__main__":
    main()
