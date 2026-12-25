"""Who sings: a stock voice, or the user's own recording, and where each sound is in it.

No real singers: the stock voices are synthetic Kokoro ones. The aligner is Charsiu's 10 ms frame classifier (MIT).
"""

from __future__ import annotations

import functools
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import score

ALIGNER_RATE = 16000
STEP = 0.01
EASE = 10  # semitones from a voice's speaking note to the middle of its singing range
ALPHABET = "[SIL] NG F M AE R UW N IY AW V UH OW AA ER HH Z K CH W EY ZH T EH Y AH B P TH DH AO G L JH OY SH D AY S IH"
PHONES = (
    ALPHABET.split()
)  # Kokoro 82M (Apache 2.0, weights and voices), spoken through kokoro-onnx (MIT).
STOCK = {
    "af_heart": "Heart",
    "am_michael": "Michael",
    "bf_emma": "Emma",
    "bm_george": "George",
}
SAMPLE = "I walked along the river this morning, and the water was calm and clear. We sang all the way home."


@dataclass(frozen=True)
class Phone:
    name: str  # ARPABET, or [SIL]
    syllable: int  # -1 for silence
    start: float
    end: float


@dataclass(frozen=True)
class Voice:
    """A recording of someone speaking and the words they say in it."""

    path: Path
    words: str
    first: float = 0.0  # seconds into the recording where the words are
    last: float | None = None

    def samples(self, rate: int) -> np.ndarray:
        import librosa

        long = None if self.last is None else self.last - self.first
        return librosa.load(
            self.path, sr=rate, mono=True, offset=self.first, duration=long
        )[0]


def stock(name: str, words: str, folder: Path) -> Voice:
    """A stock voice saying `words`, written into `folder`."""
    import soundfile
    from kokoro_onnx import Kokoro

    if name not in STOCK:
        raise ValueError(f"there is no voice called {name}; choose {', '.join(STOCK)}")
    files = score.HOME / "singing/kokoro"
    speaker = Kokoro(str(files / "kokoro-v1.0.onnx"), str(files / "voices-v1.0.bin"))
    samples, rate = speaker.create(
        words, voice=name, speed=0.95, lang="en-gb" if name[0] == "b" else "en-us"
    )
    path = folder / f"{name}.wav"
    soundfile.write(path, samples, rate)
    return Voice(path, words)


@functools.cache
def _aligner():
    import torch
    from transformers import Wav2Vec2Config, Wav2Vec2Model

    folder = score.HOME / "singing/charsiu"
    model = Wav2Vec2Model(Wav2Vec2Config.from_json_file(folder / "config.json"))
    weights = torch.load(
        folder / "pytorch_model.bin", map_location="cpu", weights_only=True
    )
    model.load_state_dict(
        {
            k.removeprefix("wav2vec2."): v
            for k, v in weights.items()
            if k.startswith("wav2vec2.")
        },
        strict=False,
    )
    return model.eval(), weights["lm_head.weight"], weights["lm_head.bias"]


def _scores(samples: np.ndarray, rate: int) -> np.ndarray:
    import librosa
    import torch

    model, weight, bias = _aligner()
    heard = librosa.resample(
        np.asarray(samples, dtype=np.float32), orig_sr=rate, target_sr=ALIGNER_RATE
    )
    heard = (heard - heard.mean()) / (heard.std() + 1e-7)
    with torch.inference_mode():
        hidden = model(torch.from_numpy(heard)[None]).last_hidden_state[0]
        return torch.log_softmax(hidden @ weight.T + bias, -1).numpy()


def viterbi(scores: np.ndarray, skippable: list[bool]) -> list[int]:
    """The column each frame is in, on the likeliest path through the columns in order; a skippable one may be left out."""
    frames, count = scores.shape
    cost, back = np.full((frames, count), -np.inf), np.zeros((frames, count), dtype=int)
    cost[0, 0] = scores[0, 0]
    if skippable[0] and count > 1:
        cost[0, 1] = scores[0, 1]
    for t in range(1, frames):
        for s in range(count):
            froms = (
                [s]
                + ([s - 1] if s else [])
                + ([s - 2] if s > 1 and skippable[s - 1] else [])
            )
            best = max(froms, key=lambda f: cost[t - 1, f])
            cost[t, s], back[t, s] = cost[t - 1, best] + scores[t, s], best
    ends = [count - 1] + ([count - 2] if skippable[-1] and count > 1 else [])
    at = max(ends, key=lambda s: cost[-1, s])
    if not np.isfinite(cost[-1, at]):
        raise ValueError("the recording is too short for its words")
    path = [at]
    for t in range(frames - 1, 0, -1):
        path.append(back[t, path[-1]])
    return path[::-1]


def phones(
    samples: np.ndarray,
    rate: int,
    said: list[tuple[int, tuple[str, ...]]],
    near: list[tuple[float, float]] | None = None,
) -> list[Phone]:
    """Where each phone of `said`, syllables with their word's index, is spoken. Silence may fall between words.

    `near` says roughly when each syllable is heard, which a long sung vowel needs to keep the path from drifting.
    """
    names, owners, optional = ["[SIL]"], [-1], [True]
    for index, (word, sounds) in enumerate(said):
        if index and word != said[index - 1][0]:
            names, owners, optional = (
                names + ["[SIL]"],
                owners + [-1],
                optional + [True],
            )
        names += [s.rstrip("012") for s in sounds]
        owners += [index] * len(sounds)
        optional += [False] * len(sounds)
    names, owners, optional = names + ["[SIL]"], owners + [-1], optional + [True]
    scores = _scores(samples, rate)[:, [PHONES.index(n) for n in names]]
    if near:
        at = np.arange(len(scores)) * STEP
        for state, owner in enumerate(owners):
            if owner >= 0:
                scores[(at < near[owner][0]) | (at > near[owner][1]), state] -= 50
    path = np.array(viterbi(scores, optional))
    out = []
    for state, (name, owner) in enumerate(zip(names, owners)):
        frames = np.flatnonzero(path == state)
        if len(frames):
            out.append(Phone(name, owner, frames[0] * STEP, (frames[-1] + 1) * STEP))
    return out


def pitch(samples: np.ndarray, rate: int, step: float = 0.02) -> np.ndarray:
    """Hertz every `step` seconds, 0 where nothing is voiced."""
    import pyworld

    wave = np.asarray(samples, dtype=np.float64)
    found, at = pyworld.harvest(
        wave, rate, frame_period=step * 1000, f0_floor=60, f0_ceil=1000
    )
    return pyworld.stonemask(wave, found, at, rate)


def centre(voice: Voice) -> float:
    """The MIDI note a speaker sings around with ease: a little above the one they speak on."""
    spoken = pitch(voice.samples(ALIGNER_RATE), ALIGNER_RATE)
    if not (spoken > 0).any():
        raise ValueError("no voice is heard in the recording")
    return 69 + 12 * float(np.log2(np.median(spoken[spoken > 0]) / 440)) + EASE


def syllables(
    samples: np.ndarray,
    rate: int,
    said: list[tuple[int, tuple[str, ...]]],
    near: list[tuple[float, float]] | None = None,
) -> list[tuple[float, float, float, float]]:
    """Each syllable's (opening, vowel start, vowel end, closing) in the recording."""
    heard = phones(samples, rate, said, near)
    out = []
    for index, (_, sounds) in enumerate(said):
        mine = [p for p in heard if p.syllable == index]
        at = next((i for i, s in enumerate(sounds) if score.vowel(s)), 0)
        out.append((mine[0].start, mine[at].start, mine[at].end, mine[-1].end))
    return out
