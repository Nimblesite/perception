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

import align
import events
import numpy as np

FRAME = 1920  # one model step: 25 a second
FREE, OFF, HELD, ONSET = -1, 0, 1, 2
DELAY = 3000  # the usual 62 ms from the step a note is sent on to hearing it, measured over 70 notes and 2 prompts
AFTERWARDS = (
    5 * FRAME
)  # sound past an attack that finding it needs, beyond the steps run ahead
SETTLE = 10  # silent steps before the first note, so the model does not open with a noise of its own
MANIFEST = events.manifest("magenta_rt2")


def roll(notes: list[events.Note], first: int) -> list[int]:
    """The 128 keys' states for the step from `first`; a note that starts in it is an onset."""
    keys = [OFF] * 128
    for note in notes:
        if note.sounds(first, first + FRAME):
            keys[note.pitch] = max(
                keys[note.pitch], ONSET if note.start >= first else HELD
            )
    return keys


def harmonised(keys: list[int], free: set[int]) -> list[int]:
    """The keys with the chord's own notes left to the model, from C2 to C6, wherever the track plays none."""
    return [
        FREE if state == OFF and 36 <= key <= 84 and key % 12 in free else state
        for key, state in enumerate(keys)
    ]


def struck(notes: list[events.Note], first: int) -> int:
    """1 when a drum is hit in the step from `first`, the model's one drum input."""
    return int(any(first <= n.start < first + FRAME for n in notes))


def system(size: str):
    """The model on MLX when it is installed, else on JAX."""
    if importlib.util.find_spec("mlx"):
        from magenta_rt import MagentaRTStdMlxfn

        return MagentaRTStdMlxfn(size=size)
    import jax.numpy as jnp
    from magenta_rt.jax import model
    from magenta_rt.jax.system import MagentaRTSystem

    # CPUs emulate bfloat16: float32 is 1.5 times faster and as exact.
    model.MagentaRTMIDIBase.compute_dtype = jnp.float32
    return MagentaRTSystem(size=size)


class Instrument:
    """One streaming voice. The model runs `ahead` steps before the transport, so its attacks can be put on time."""

    def __init__(self, options: argparse.Namespace) -> None:
        self.model, self.state = system(options.size), None
        self.ahead, self.off = options.ahead * FRAME, set(options.without)
        self.styled, self.style, self.gain = None, None, 0.0
        self.aligner, self.waiting = align.Aligner(DELAY if options.ahead else 0), []
        self.spent, self.made = 0.0, 0

    def restyle(self, session: events.Session) -> None:
        told = (
            ""
            if "words" in self.off or not session.context
            else f", {events.words(session.context)}"
        )
        if session.prompt + told != self.styled:
            self.styled = session.prompt + told
            self.style = self.model.embed_style(self.styled)

    def conditions(self, session: events.Session, first: int) -> dict:
        given = {"mulan_tokens_25hz": self.style, "drum_pianoroll_tokens": [0]}
        if session.drums:
            hit = struck(session.notes(), first)
            return given | {
                "pianoroll_with_onsets_tokens": [OFF] * 128,
                "drum_pianoroll_tokens": [hit],
            }
        if "notes" not in self.off:
            free = (
                events.chord(session.context, first)
                if session.value("harmony", first) >= 0.5
                else set()
            )
            given["pianoroll_with_onsets_tokens"] = harmonised(
                roll(session.notes(), first), free
            )
        return given

    def step(self, session: events.Session, first: int) -> np.ndarray:
        began = time.perf_counter()
        now = {s["key"]: session.value(s["key"], first) for s in session.settings}
        wave, self.state = self.model.generate(
            conditioning=self.conditions(session, first),
            cfg_scales={
                "musiccoca": now["words"],
                "notes": now["notes"],
                "drums": now["hits"] if session.drums else 1.0,
            },
            temperature=now["temperature"],
            top_k=round(now["top_k"]),
            frames=1,
            state=self.state,
        )
        self.spent, self.made = self.spent + time.perf_counter() - began, self.made + 1
        return np.asarray(wave.samples, dtype=np.float32)

    def settle(self, session: events.Session) -> None:
        """Start the model before the first step heard, so it does not open the song with a noise of its own."""
        for step in range(-SETTLE, 0):
            self.step(session, session.given + step * FRAME)
        self.aligner.base = session.given
        self.spent, self.made = 0.0, 0

    def advance(self, session: events.Session) -> None:
        """One more step from the model, then every attack that step completes is put on its frame."""
        first, session.given = session.given, session.given + FRAME
        self.aligner.feed(self.step(session, first))
        if self.ahead and "notes" not in self.off:
            struck_now = [
                n for n in session.notes() if first <= n.start < session.given
            ]
            for due in sorted({n.start for n in struck_now}):
                self.waiting.append(
                    (
                        first,
                        due,
                        [
                            n.pitch
                            for n in struck_now
                            if n.start == due and not session.drums
                        ],
                    )
                )
        while self.waiting and self.waiting[0][0] + self.ahead <= first:
            self.aligner.note(*self.waiting.pop(0))

    def levels(self, session: events.Session, first: int, frames: int) -> np.ndarray:
        """The loudest sounding velocity on each frame; between notes the last holds, so the model's release rings."""
        gains = np.zeros(frames, dtype=np.float32)
        for note in session.notes():
            low, high = max(note.start - first, 0), min(note.end - first, frames)
            if low < high:
                gains[int(low) : int(high)] = np.maximum(
                    gains[int(low) : int(high)], note.velocity
                )
        held = np.maximum.accumulate(np.where(gains > 0, np.arange(1, frames + 1), 0))
        gains = np.concatenate([[self.gain], gains])[held]
        smooth = np.convolve(
            np.concatenate([np.full(95, self.gain, np.float32), gains]),
            np.ones(96) / 96,
            "valid",
        )
        self.gain = float(gains[-1])
        return smooth.astype(np.float32)[:, None]

    def output(self, session: events.Session, first: int, frames: int) -> np.ndarray:
        """The model plays quietly, so its own output gain comes last; a turn of it glides over 2 ms."""
        gains = np.array(
            [session.value("gain", at) for at in range(first - 95, first + frames, 96)],
            dtype=np.float32,
        )
        return np.interp(np.arange(frames), np.arange(len(gains)) * 96, gains).astype(
            np.float32
        )[:, None]

    def render(self, session: events.Session, frames: int) -> None:
        self.restyle(session)
        if self.state is None:
            if session.played:
                self.ahead, self.aligner = 0, align.Aligner(0)
            self.settle(session)
        while (
            session.given
            < session.position + frames + self.ahead + AFTERWARDS * bool(self.ahead)
        ):
            self.advance(session)
        sound = self.aligner.read(session.position, frames)
        if not {"velocity", "notes"} & self.off:
            sound = sound * self.levels(session, session.position, frames)
        sound = sound * self.output(session, session.position, frames)
        session.position += frames
        sys.stdout.buffer.write(sound.astype("<f4").tobytes())
        sys.stdout.buffer.flush()
        speed = round(self.made * FRAME / events.RATE / self.spent, 3)
        events.tell(
            event="speed",
            realTime=speed,
            late=session.late,
            delays=self.aligner.measured[-8:],
        )


def options() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--describe", action="store_true", help="print the manifest and exit"
    )
    parser.add_argument("--size", default="mrt2_small")
    parser.add_argument(
        "--ahead",
        type=int,
        default=6,
        help="40 ms steps the model runs ahead; 0 for live keys",
    )
    parser.add_argument(
        "--drums",
        action="store_true",
        help="play a drum: every note is a hit, whatever its pitch",
    )
    parser.add_argument(
        "--without", nargs="*", default=[], choices=["notes", "words", "velocity"]
    )
    return parser.parse_args()


def main() -> None:
    chosen = options()
    if chosen.describe:
        print(json.dumps(MANIFEST))
        return
    instrument, session = (
        Instrument(chosen),
        events.Session(settings=MANIFEST["settings"], drums=chosen.drums),
    )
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
