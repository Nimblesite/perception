"""SoulX-Singer (Apache 2.0, code and weights): sings any words on any notes in the voice of a short recording.

Its authors do not say where its 42,000 hours of training vocals came from. `install.sh` fetches the pinned code and weights.
"""

from __future__ import annotations

import sys

import numpy as np

import score
import voices

HOME = score.HOME / "soulx-singer"
RATE = 24000
HOP = 480
EARLY = 0.04  # seconds the model sings its vowels before the beat it is given, measured on ten syllables in two keys
REST = 0.02  # a shorter silence is left to the syllables beside it


def _spelled(phones: tuple[str, ...]) -> str:
    return "en_" + "-".join(phones)


class Sheet:
    """The model's input: a row of syllables and rests, each with its length, its MIDI note and whether it slurs."""

    def __init__(self) -> None:
        self.rows: list[tuple[str, float, int, int]] = []
        self.at = 0.0

    def rest(self, until: float) -> None:
        if until - self.at > REST:
            self.rows.append(("<SP>", until - self.at, 0, 1))
            self.at = until

    def sound(
        self, phones: tuple[str, ...], until: float, pitch: int, slurred: bool = False
    ) -> None:
        self.rows.append(
            (_spelled(phones), until - self.at, pitch, 3 if slurred else 2)
        )
        self.at = until

    def meta(self, pitch: np.ndarray) -> dict:
        phoneme, duration, notes, kinds = zip(*self.rows)
        return {
            "phoneme": " ".join(phoneme),
            "duration": " ".join(f"{d:.4f}" for d in duration),
            "note_pitch": " ".join(map(str, notes)),
            "note_type": " ".join(map(str, kinds)),
            "f0": " ".join(f"{hz:.1f}" for hz in pitch),
        }


def _spoken(voice: voices.Voice) -> dict:
    samples = voice.samples(RATE)
    said, sheet = score.syllables(voice.words), Sheet()
    for (_, phones), (first, _, _, last) in zip(
        said, voices.syllables(samples, RATE, said)
    ):
        sheet.rest(first)
        sheet.sound(phones, last, 60)
    sheet.rest(len(samples) / RATE)
    return sheet.meta(voices.pitch(samples, RATE, HOP / RATE))


def _sung(sung: list[score.Sung], seconds: float) -> dict:
    sheet = Sheet()
    for syllable in sung:
        sheet.rest(syllable.opens)
        for index, tone in enumerate(syllable.tones):
            sheet.sound(syllable.phones, tone.end, tone.pitch, index > 0)
    sheet.rest(seconds)
    return sheet.meta(score.curve(sung, seconds))


class Singer:
    """The model, loaded once."""

    def __init__(self, steps: int = 16) -> None:
        if not (HOME / "model.pt").is_file():
            raise FileNotFoundError(
                f"SoulX-Singer is not in {HOME}; run src/toolchain/models/singing/install.sh soulx"
            )
        import torch

        sys.path.insert(0, str(HOME / "code"))
        from omegaconf import OmegaConf
        from soulxsinger.models.soulxsinger import SoulXSinger
        from soulxsinger.utils.data_processor import DataProcessor

        self.device = (
            "cuda"
            if torch.cuda.is_available()
            else "mps"
            if torch.backends.mps.is_available()
            else "cpu"
        )
        self.model = SoulXSinger(OmegaConf.load(HOME / "config.yaml"))
        kept = torch.load(HOME / "model.pt", map_location="cpu", weights_only=True)
        self.model.load_state_dict(kept["state_dict"], strict=True)
        self.model.eval().to(self.device)
        phones = HOME / "code/soulxsinger/utils/phoneme/phone_set.json"
        self.sheets, self.steps = (
            DataProcessor(HOP, RATE, str(phones), self.device),
            steps,
        )

    def sing(
        self, sung: list[score.Sung], seconds: float, voice: voices.Voice, seed: int = 0
    ) -> tuple[np.ndarray, int]:
        import torch

        given = {
            "prompt": self.sheets.process(_spoken(voice), str(voice.path)),
            "target": self.sheets.process(_sung(sung, seconds)),
        }
        torch.manual_seed(seed)
        with torch.inference_mode():
            made = self.model.infer(given, n_steps=self.steps, cfg=3, control="melody")
        wave = made.squeeze().float().cpu().numpy()
        return np.concatenate([np.zeros(int(EARLY * RATE), dtype=wave.dtype), wave])[
            : int(seconds * RATE)
        ], RATE
