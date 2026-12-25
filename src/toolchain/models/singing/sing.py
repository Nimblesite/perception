"""Sings words on a track's notes [SINGING-ADAPTER].

Reads the events.py protocol: `context` (the track whose notes are the melody), `lyrics` {text}, `voice` {id} for a stock
voice or {recording, words, from, until} for the user speaking, the last two in seconds, and `prompt` for its seed. With --out it writes the clip there and prints
one `clip` event saying where it starts; otherwise each `render` answers with 48 kHz stereo float32 in step with the song.
"""

from __future__ import annotations

import argparse
import json
import sys
import tempfile
import time
import warnings
from pathlib import Path

import numpy as np

sys.path.insert(1, str(Path(__file__).resolve().parent.parent))
import events
import score
import voices

PEAK = 0.7
AROUND = 0.35
KOKORO = "Synthetic; Kokoro 82M, Apache 2.0"
VOICES = [{"id": "user", "name": "Your voice", "licence": "Your own recording"}] + [
    {"id": key, "name": name, "licence": KOKORO} for key, name in voices.STOCK.items()
]
USES = {
    "notes": "input",
    "tempo": "input",
    "lyrics": "input",
    "voice": "input",
    "velocity": "ignored",
    "meter": "ignored",
}
USES |= {
    "key": "ignored",
    "chords": "ignored",
    "control": "ignored",
    "audio": "ignored",
}


def manifest(model: str) -> dict:
    """What Studio shows about a model. The key, chords and meter reach the voice through the melody's notes."""
    own = model == "own-voice"
    uses = USES | {"seed": "ignored" if own else "input"}
    return {
        "id": model,
        "name": "Your recording, sung" if own else "SoulX-Singer",
        "licence": "WORLD: modified BSD; Charsiu aligner: MIT"
        if own
        else "Apache 2.0; the authors do not say what it was trained on",
        "delivery": "clip",
        "place": "local",
        "needs": "Any computer"
        if own
        else "Any computer; a GPU to sing faster than the line lasts",
        "uses": [{"part": part, "how": how} for part, how in uses.items()],
        "voices": VOICES,
    }


class Song(events.Session):
    """The session plus the words and who sings them."""

    def __init__(self) -> None:
        super().__init__()
        self.lyrics = ""
        self.voice = {"id": "af_heart"}

    def take(self, event: dict) -> None:
        if event["event"] == "lyrics":
            self.lyrics = event["text"]
        elif event["event"] == "voice":
            self.voice = event
        else:
            super().take(event)


def speaker(song: Song, model: str, folder: Path) -> voices.Voice:
    if song.voice.get("id", "user") != "user":
        # The user's-recording route sings what is spoken, so a stock voice has to speak the line itself.
        return voices.stock(
            song.voice["id"],
            song.lyrics if model == "own-voice" else voices.SAMPLE,
            folder,
        )
    path = Path(song.voice.get("recording", ""))
    if not path.is_file():
        raise ValueError("there is no recording of your voice")
    said = song.voice.get("words") or song.lyrics
    if model == "own-voice" and score.words_of(said.lower()) != score.words_of(
        song.lyrics.lower()
    ):
        raise ValueError(
            "your recording says other words; speak the line to sing, or choose SoulX-Singer"
        )
    until = song.voice.get("until")
    # The recogniser hears a word a little after it starts, and its last word's end is a guess.
    first = max(0.0, song.voice.get("from", 0.0) - AROUND)
    return voices.Voice(path, said, first, until + AROUND if until else None)


def clip(song: Song, model: str) -> tuple[np.ndarray, float, dict]:
    """The sung line at 48 kHz, the second of the song it starts at, and what was done."""
    import librosa

    began = time.perf_counter()
    if not song.clip:
        raise ValueError("there is no melody to sing")
    first = min(n.start for n in song.clip) / events.RATE
    offset = max(0.0, first - score.ROOM)
    tones = [
        score.Tone(
            n.pitch, n.start / events.RATE - offset, n.end / events.RATE - offset
        )
        for n in song.clip
    ]
    with tempfile.TemporaryDirectory() as folder:
        voice = speaker(song, model, Path(folder))
        shift = score.octave(tones, voices.centre(voice))
        sung = score.place(
            song.lyrics, [score.Tone(t.pitch + shift, t.start, t.end) for t in tones]
        )
        seconds = sung[-1].end + score.TAIL
        if model == "own-voice":
            import own_voice

            samples, rate = own_voice.sing(sung, seconds, voice)
        else:
            import soulx

            samples, rate = soulx.Singer().sing(sung, seconds, voice, song.seed)
    wave = librosa.resample(samples, orig_sr=rate, target_sr=events.RATE)
    peak = float(np.abs(wave).max())
    if peak < 1e-4:
        raise ValueError("the model made no sound")
    spent = time.perf_counter() - began
    done = {
        "syllables": len(sung),
        "octaves": shift // 12,
        "seconds": round(seconds, 3),
        "took": round(spent, 2),
    }
    return wave * PEAK / peak, offset, done


def write(song: Song, model: str, out: Path) -> None:
    import soundfile

    wave, offset, done = clip(song, model)
    soundfile.write(out, wave, events.RATE, subtype="PCM_16")
    print(
        json.dumps(
            {
                "event": "clip",
                "path": str(out),
                "start": offset * song.context["tempo"] / 60,
                **done,
            }
        )
    )


class Stream:
    """The clip in step with the transport, silent around it."""

    def __init__(self, song: Song, model: str) -> None:
        wave, offset, done = clip(song, model)
        self.wave = np.concatenate(
            [
                np.zeros(round(offset * events.RATE), dtype=np.float32),
                wave.astype(np.float32),
            ]
        )
        events.tell(
            event="speed", realTime=round(done["seconds"] / done["took"], 3), late=0
        )

    def render(self, song: Song, frames: int) -> None:
        part = self.wave[song.position : song.position + frames]
        part = np.pad(part, (0, frames - len(part)))
        song.position += frames
        sys.stdout.buffer.write(
            np.repeat(part[:, None], 2, axis=1).astype("<f4").tobytes()
        )
        sys.stdout.buffer.flush()


def serve(model: str, out: Path | None) -> None:
    song, stream = Song(), None
    for event in events.events(sys.stdin):
        if event["event"] == "stop":
            break
        if event["event"] == "render":
            stream = stream or Stream(song, model)
            stream.render(song, int(event["frames"]))
        else:
            song.take(event)
    if out:
        write(song, model, out)


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--model", choices=["own-voice", "soulx-singer"], default="own-voice"
    )
    parser.add_argument(
        "--describe", action="store_true", help="print the manifest and exit"
    )
    parser.add_argument("--out", type=Path, help="write the clip to this WAV file")
    chosen = parser.parse_args()
    if chosen.describe:
        print(json.dumps(manifest(chosen.model)))
        return 0
    warnings.filterwarnings("ignore")
    try:
        serve(chosen.model, chosen.out)
    except (ValueError, OSError) as why:
        print(why, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
