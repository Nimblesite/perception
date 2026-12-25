"""ACE-Step 1.5 turbo as an instrument: it makes one sound from the prompt, and the track's notes play that sound.

  uv run --with torch --with transformers --with diffusers --with soundfile ace_step.py

ACE-Step writes whole recordings and cannot hear notes, so it is asked for one held note, or one hit for a drum. The
sound is then played at each note's pitch from its exact frame, which any computer can do live.
Reads the events.py protocol; answers each `render` with 48 kHz stereo float32 on standard output.
"""

from __future__ import annotations

import os
import sys
import time

import events
import numpy as np
import sound

MANIFEST = events.manifest("ace_step")
# The published weights in the layout diffusers loads, pinned to the revision this was checked with.
MODEL = os.environ.get("ACE_STEP_MODEL", "Runware/acestep-v15-turbo-diffusers")
REVISION = "be23effe449c5957947f3020fd63bee23c64abe4"
SECONDS = 10.0
HELD = "Sampler instrument recording: {}. One single long sustained note in the middle register, held steady, solo, dry, isolated. No drums, no melody, no chords."
CLEAR, TRIES = (
    0.5,
    3,
)  # how surely a take must hold one note, and how many seeds are tried for one that does
HIT = "Drum sample recording: {}. One single hit, then silence, solo, dry, isolated. No melody, no beat."


def loaded():
    import torch
    from diffusers import AceStepPipeline

    pipe = AceStepPipeline.from_pretrained(
        MODEL, revision=REVISION, torch_dtype=torch.bfloat16
    )
    pipe.vae.to(torch.float32)
    decode = pipe.vae.decode
    pipe.vae.decode = lambda latents, *rest, **more: decode(
        latents.float(), *rest, **more
    )
    pipe.set_progress_bar_config(disable=True)
    return pipe


def recorded(pipe, session: events.Session, seed: int) -> np.ndarray:
    """One take by the model: ten seconds of stereo at 48 kHz."""
    import torch

    key = session.context.get("key", {"confidence": 0})
    named = (
        {"keyscale": f"{events.STEPS[key['tonic']]} {key['mode']}"}
        if key["confidence"] > 0
        else {}
    )
    made = pipe(
        prompt=(HIT if session.drums else HELD).format(session.prompt),
        lyrics="[Instrumental]",
        audio_duration=SECONDS,
        num_inference_steps=round(session.value("steps", 0)),
        generator=torch.Generator().manual_seed(seed),
        **named,
    )
    return made.audios[0].float().numpy().T.astype(np.float32)


def voiced(session: events.Session) -> sound.Sound:
    """The sound the notes play: a hit, or the first take that clearly holds one note, else the clearest."""
    pipe, best = loaded(), None
    if session.drums:
        return sound.hit(recorded(pipe, session, session.seed))
    for seed in range(session.seed, session.seed + TRIES):
        take = recorded(pipe, session, seed)
        clear = sound.steadiest(take.mean(axis=1))[3]
        best = max(best or (0.0, None), (clear, take), key=lambda found: found[0])
        if clear >= CLEAR:
            break
    return sound.held(best[1])


def shape(
    session: events.Session, note: events.Note, first: int, frames: int
) -> np.ndarray:
    """A note's loudness: up over the attack, held while the key is down, then down over the release."""
    at = np.arange(first, first + frames, dtype=np.float64)
    attack, release = (
        session.value(key, note.start) * events.RATE for key in ("attack", "release")
    )
    up = np.clip((at - note.start) / attack, 0, 1)
    down = (
        np.ones(frames)
        if session.drums
        else np.clip(1 - (at - note.end) / release, 0, 1)
    )
    return (note.velocity * up * down).astype(np.float32)[:, None]


def render(session: events.Session, voice: sound.Sound, frames: int) -> np.ndarray:
    first, session.position = session.position, session.position + frames
    session.given = session.position
    out = np.zeros((frames, 2), dtype=np.float32)
    for note in session.notes():
        ring = (
            len(voice.samples)
            if session.drums
            else session.value("release", note.start) * events.RATE
        )
        if note.start < first + frames and note.end + ring > first:
            out += sound.read(voice, note.pitch, first - note.start, frames) * shape(
                session, note, first, frames
            )
    return out * np.float32(session.value("gain", first))


def main() -> None:
    session, voice = events.Session(settings=MANIFEST["settings"]), None
    for event in events.events(sys.stdin):
        if event["event"] == "stop":
            return
        if event["event"] != "render":
            session.take(event)
            continue
        if voice is None:
            began = time.perf_counter()
            voice = voiced(session)
            events.tell(
                event="ready",
                seconds=round(time.perf_counter() - began, 1),
                root=voice.root,
            )
        sys.stdout.buffer.write(
            render(session, voice, int(event["frames"])).astype("<f4").tobytes()
        )
        sys.stdout.buffer.flush()


if __name__ == "__main__":
    main()
