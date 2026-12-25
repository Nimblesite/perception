"""Words onto notes, checked without a model: the dictionary here is a few entries in the CMU format."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

import numpy as np

import score
from score import Tone

ENTRIES = """HOLD 1 HH OW1 L D
THE 1 DH AH0
LIGHT 1 L AY1 T
UNTIL 1 AH0 N T IH1 L
MORNING 1 M AO1 R N IH0 NG
FINDS 1 F AY1 N D Z
US 1 AH1 S
EXTRA 1 EH1 K S T R AH0
"""


def tones(*notes: tuple[int, float, float]) -> list[Tone]:
    return [Tone(pitch, start, start + length) for pitch, start, length in notes]


class Placing(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.folder.cleanup)
        words = Path(cls.folder.name) / "singing/nltk/corpora/cmudict"
        words.mkdir(parents=True)
        (words / "cmudict").write_text(ENTRIES)
        kept = score.HOME
        cls.addClassCleanup(lambda: setattr(score, "HOME", kept))
        score.HOME = Path(cls.folder.name)
        score._dictionary.cache_clear()
        cls.addClassCleanup(score._dictionary.cache_clear)

    def test_syllables_open_with_what_english_allows(self) -> None:
        said = score.syllables("Until the morning, extra!")
        self.assertEqual([w for w, _ in said], [0, 0, 1, 2, 2, 3, 3])
        self.assertEqual([p for _, p in said][:2], [("AH0", "N"), ("T", "IH1", "L")])
        self.assertEqual(
            [p for _, p in said][-2:], [("EH1", "K"), ("S", "T", "R", "AH0")]
        )

    def test_a_vowel_lands_on_its_note_and_consonants_come_before(self) -> None:
        sung = score.place("hold the light", tones((60, 1, 1), (62, 2, 1), (64, 3, 2)))
        self.assertEqual([s.tones[0].start for s in sung], [1, 2, 3])
        for syllable in sung:
            self.assertAlmostEqual(
                syllable.tones[0].start - syllable.opens, score.lead(syllable.phones)
            )
        self.assertEqual(sung[0].end, sung[1].opens)
        self.assertEqual(sung[-1].end, 5)

    def test_spare_notes_slur_and_missing_ones_split(self) -> None:
        slurred = score.place(
            "hold us", tones((60, 0, 1), (62, 1, 0.25), (64, 1.25, 1))
        )
        self.assertEqual([len(s.tones) for s in slurred], [2, 1])
        split = score.place("until the light", tones((60, 0, 2), (67, 2, 1)))
        self.assertEqual([s.tones[0].pitch for s in split], [60, 60, 60, 67])
        self.assertEqual([len(s.tones) for s in split], [1, 1, 1, 1])
        starts = [s.tones[0].start for s in split]
        self.assertEqual(starts, sorted(starts))

    def test_what_cannot_be_sung_is_refused(self) -> None:
        for words, notes, why in (
            ("", tones((60, 0, 1)), "no words"),
            ("...", tones((60, 0, 1)), "no words"),
            ("hold", [], "no melody"),
            ("until the morning finds us", tones((60, 0, 0.3)), "do not fit"),
        ):
            with self.subTest(words=words), self.assertRaisesRegex(ValueError, why):
                score.place(words, notes)

    def test_a_chord_sings_its_top_note_alone(self) -> None:
        top = score.line(tones((60, 0, 2), (64, 0, 2), (67, 0, 2), (65, 1, 1)))
        self.assertEqual(
            [(t.pitch, t.start, t.end) for t in top], [(67, 0, 1), (65, 1, 2)]
        )


class Pitch(unittest.TestCase):
    def test_the_curve_holds_each_note_and_rests_between(self) -> None:
        sung = [
            score.Sung(("AH1",), 0, 0.5, (Tone(57, 0.5, 1.0),)),
            score.Sung(("AH1",), 1, 2.0, (Tone(64, 2.0, 2.5),)),
        ]
        curve = score.curve(sung, 3.0)
        self.assertEqual(len(curve), 150)
        self.assertTrue(
            (curve[:25] == 0).all()
            and (curve[50:100] == 0).all()
            and (curve[125:] == 0).all()
        )
        for pitch, at in ((57, 0.9), (64, 2.4)):
            self.assertLess(
                abs(1200 * np.log2(curve[int(at * score.CURVE)] / score.hertz(pitch))),
                5,
            )

    def test_vibrato_stays_within_a_third_of_a_semitone(self) -> None:
        curve = score.curve([score.Sung(("AH1",), 0, 0.0, (Tone(60, 0.0, 3.0),))], 3.0)
        held = 1200 * np.log2(curve[30:140] / score.hertz(60))
        self.assertTrue(20 < held.max() <= 36 and -36 <= held.min() < -20)

    def test_the_melody_moves_by_octaves_to_suit_a_voice(self) -> None:
        melody = tones((69, 0, 1), (72, 1, 1), (64, 2, 1))
        self.assertEqual(
            [score.octave(melody, c) for c in (69, 57, 53, 80)], [0, -12, -12, 12]
        )


if __name__ == "__main__":
    unittest.main()
