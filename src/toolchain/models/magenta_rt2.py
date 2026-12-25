"""Magenta RealTime 2 as a live instrument: it hears the prompt and the track's notes, 40 ms at a time.

  uv run --with 'magenta-rt[mlx]' magenta_rt2.py            Apple Silicon
  uv run --with 'magenta-rt[jax]' magenta_rt2.py            anywhere else

Reads the events.py protocol; answers each `render` with 48 kHz stereo float32 on standard output.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import sys
import time

import numpy as np

import events

FRAME = 1920  # one model step: 25 a second
OFF, HELD, ONSET = 0, 1, 2
SETTLE = 10  # silent steps before the first note, so the model does not open with a noise of its own
MANIFEST = {
    "id": "magenta-rt2-small",
    "name": "Magenta RealTime 2 (small)",
    "licence": "CC BY 4.0",
    "delivery": "stream",
    "place": "local",
    "needs": "Apple Silicon to play live, as Google states; any computer renders slower than live",
    "uses": [
        {"part": "notes", "how": "input"},
        {"part": "velocity", "how": "applied"},
        {"part": "tempo", "how": "words"},
        {"part": "meter", "how": "words"},
        {"part": "key", "how": "words"},
        {"part": "chords", "how": "ignored"},
        {"part": "control", "how": "ignored"},
        {"part": "seed", "how": "ignored"},
        {"part": "audio", "how": "ignored"},
    ],
    "voices": [],
}


def roll(notes: list[events.Note], first: int, lead: int) -> list[int]:
    """The 128 keys' states for the step heard from `first`. A note known in time is sent `lead` frames ahead."""
    keys = [OFF] * 128
    for note in notes:
        at = first + lead if note.ahead else first
        if note.sounds(at, at + FRAME):
            keys[note.pitch] = max(keys[note.pitch], ONSET if note.start >= at else HELD)
    return keys


def struck(notes: list[events.Note], first: int, lead: int) -> int:
    """1 when a drum is hit in the step heard from `first`, the model's one drum input."""
    return int(any(0 <= n.start - (first + lead if n.ahead else first) < FRAME for n in notes))


def level(notes: list[events.Note], first: int, lead: int) -> float:
    """The loudest velocity heard from `first`; the model has no velocity input."""
    heard = ((n.velocity, first if n.ahead else first - lead, n) for n in notes)
    return max((velocity for velocity, at, n in heard if n.sounds(at, at + FRAME)), default=0.0)


def system(size: str, follow: float, drums: bool):
    """The model on MLX when it is installed, else on JAX."""
    scales = {"musiccoca": 3.0, "notes": follow, "drums": 1.0 if not drums else 4.0}
    if importlib.util.find_spec("mlx"):
        from magenta_rt import MagentaRTStdMlxfn

        return MagentaRTStdMlxfn(size=size, temperature=1.1, top_k=40, cfg_scales=scales)
    import jax.numpy as jnp
    from magenta_rt.jax import model
    from magenta_rt.jax.system import MagentaRTSystem

    # CPUs emulate bfloat16: float32 is 1.5 times faster and as exact.
    model.MagentaRTMIDIBase.compute_dtype = jnp.float32
    return MagentaRTSystem(size=size, temperature=1.1, top_k=40, cfg_scales=scales)


class Instrument:
    """One streaming voice. `lead` frames of notes are sent ahead, to cancel the model's own attack delay."""

    def __init__(self, options: argparse.Namespace) -> None:
        self.model, self.state = system(options.size, options.follow, options.drums), None
        self.lead, self.off, self.styled, self.style = options.lead * FRAME, set(options.without), None, None
        self.drums = options.drums
        self.gain, self.spent, self.made = 0.0, 0.0, 0
        self.ready = np.zeros((0, 2), dtype=np.float32)  # made but not asked for yet

    def restyle(self, session: events.Session) -> None:
        told = "" if "words" in self.off or not session.context else f", {events.words(session.context)}"
        if session.prompt + told != self.styled:
            self.styled = session.prompt + told
            self.style = self.model.embed_style(self.styled)

    def conditions(self, session: events.Session, first: int) -> dict:
        given = {"mulan_tokens_25hz": self.style, "drum_pianoroll_tokens": [0]}
        if self.drums:
            hit = struck(session.notes(), first, self.lead)
            return given | {"pianoroll_with_onsets_tokens": [OFF] * 128, "drum_pianoroll_tokens": [hit]}
        if "notes" not in self.off:
            given["pianoroll_with_onsets_tokens"] = roll(session.notes(), first, self.lead)
        return given

    def step(self, session: events.Session, first: int) -> np.ndarray:
        began = time.perf_counter()
        wave, self.state = self.model.generate(
            conditioning=self.conditions(session, first), frames=1, state=self.state
        )
        self.spent, self.made = self.spent + time.perf_counter() - began, self.made + 1
        samples = np.asarray(wave.samples, dtype=np.float32)
        # Between notes the last level holds, so the model's own release rings out.
        target = 1.0 if "velocity" in self.off or "notes" in self.off else level(session.notes(), first, self.lead) or self.gain
        ramp = np.linspace(self.gain, target, len(samples), dtype=np.float32)[:, None]
        self.gain = target
        return samples * ramp

    def settle(self, session: events.Session) -> None:
        """Start the model before the first step heard, so a note on that step already sounds."""
        for step in range(-SETTLE - self.lead // FRAME, 0):
            self.step(session, session.position + step * FRAME)
        self.spent, self.made = 0.0, 0

    def render(self, session: events.Session, frames: int) -> None:
        self.restyle(session)
        if self.state is None:
            self.settle(session)
        while len(self.ready) < frames:
            self.ready = np.concatenate([self.ready, self.step(session, session.position)])
            session.position += FRAME
        sys.stdout.buffer.write(self.ready[:frames].astype("<f4").tobytes())
        sys.stdout.buffer.flush()
        self.ready = self.ready[frames:]
        events.tell(event="speed", realTime=round(self.made * FRAME / events.RATE / self.spent, 3), late=session.late)


def options() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--describe", action="store_true", help="print the manifest and exit")
    parser.add_argument("--size", default="mrt2_small")
    parser.add_argument("--follow", type=float, default=5.0, help="how strongly the notes steer the model, -1 to 7")
    parser.add_argument("--lead", type=int, default=2, help="40 ms steps the notes are sent ahead")
    parser.add_argument("--drums", action="store_true", help="play a drum: every note is a hit, whatever its pitch")
    parser.add_argument("--without", nargs="*", default=[], choices=["notes", "words", "velocity"])
    return parser.parse_args()


def main() -> None:
    chosen = options()
    if chosen.describe:
        print(json.dumps(MANIFEST))
        return
    instrument, session = Instrument(chosen), events.Session(lead=chosen.lead * FRAME)
    events.tell(event="ready")
    for event in events.events(sys.stdin):
        if event["event"] == "stop":
            return
        if event["event"] == "render":
            instrument.render(session, int(event["frames"]))
        else:
            session.take(event)


if __name__ == "__main__":
    main()
