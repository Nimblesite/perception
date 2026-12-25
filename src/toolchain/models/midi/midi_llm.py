"""MIDI-LLM as a live note model [LIVE-NOTES-MIDI-LLM]: https://github.com/slSeanWU/MIDI-LLM (Llama 3.2 Community License).

The model writes music as triplets of onset, duration and instrument-pitch tokens, 10 ms apart. Each token is sampled
only from the places the track allows: the meter's grid, the key, the range and the number of voices.
Usage: midi_llm.py [--describe]   (MIDI_LLM_GGUF names the weights file)
"""

import ctypes
import os

import numpy as np
from note_model import Note, first_step, frame_of, reach, serve

TEXT, BOS = 128256, 55026
ONSET, LENGTH, PITCH = 0, 10000, 11000
TICK = 480
SYSTEM = "You are a world-class composer. Please compose some music according to the following description: "
ROOM, SPAN = 2048, 8000
TEMPERATURE, NUCLEUS = 1.0, 0.98
# The repetition penalty: past two in the last eight notes, each further one makes a pitch less likely by this much (in logits).
LATELY, SPARED, WEAR = 8, 2, 1.0
MANIFEST = {
    "id": "midi-llm",
    "name": "MIDI-LLM 1B",
    "licence": "Llama 3.2 Community License",
    "makes": "notes",
    "delivery": "stream",
    "place": "local",
    "needs": "1.2 GB of memory; a graphics chip is optional",
    "uses": {
        "prompt": "input",
        "notes": "input",
        "seed": "input",
        "tempo": "words",
        "meter": "words",
        "key": "applied",
        "velocity": "applied",
        "chords": "ignored",
        "audio": "ignored",
        "control": "ignored",
    },
}


# Two cores are left for the sound and the screen.
THREADS = max(1, min(6, (os.cpu_count() or 4) - 2))


class MidiLlm:
    def __init__(self):
        import llama_cpp

        self.api = llama_cpp
        path = os.environ.get("MIDI_LLM_GGUF", "")
        if not path:
            raise SystemExit("MIDI_LLM_GGUF does not name the MIDI-LLM weights file.")
        threads = int(os.environ.get("NOTE_THREADS") or THREADS)
        self.llm = llama_cpp.Llama(
            path,
            n_ctx=ROOM,
            n_batch=512,
            n_threads=threads,
            n_threads_batch=threads,
            n_gpu_layers=-1,
            verbose=False,
        )
        self.size = self.llm.n_vocab()
        self.prompt, self.rng, self.fresh = "", np.random.default_rng(0), True
        self.program, self.base, self.told, self.played = -1, 0, 0, []
        self.rested = True

    def steer(self, prompt, seed):
        """A new prompt keeps the notes already played as its past, so the music turns instead of restarting."""
        self.prompt, self.rng, self.fresh, self.program = (
            prompt,
            np.random.default_rng(seed),
            True,
            -1,
        )

    def moved(self, before, at):
        """The next bar is another part of the song: the bars just played become its past, whatever bar follows them."""
        self.played = [
            (frame + at - before, length, note) for frame, length, note in self.played
        ]
        self.fresh = True

    def logits(self, low, places):
        row = ctypes.cast(
            self.api.llama_get_logits_ith(self.llm._ctx.ctx, -1),
            ctypes.POINTER(ctypes.c_float),
        )
        return np.ctypeslib.as_array(row, shape=(self.size,))[
            TEXT + low + places
        ].astype(np.float64)

    def worn(self, options):
        """How much each pitch has been leaned on lately: a small model that starts repeating a note never stops by itself."""
        lately = [value % 128 for _, _, value in self.played[-LATELY:]]
        return np.array(
            [WEAR * max(0, lately.count(p % 128) - SPARED) for p in options]
        )

    def pick(self, low, places, against=0.0):
        """Sample one of `places` by the model's own odds among them."""
        odds = (self.logits(low, places) - against) / TEMPERATURE
        odds = np.exp(odds - odds.max())
        odds /= odds.sum()
        order = np.argsort(-odds)
        keep = order[: np.searchsorted(np.cumsum(odds[order]), NUCLEUS) + 1]
        return int(places[self.rng.choice(keep, p=odds[keep] / odds[keep].sum())])

    def feed(self, onset, length, note):
        self.llm.eval(
            [TEXT + ONSET + onset, TEXT + LENGTH + length, TEXT + PITCH + note]
        )

    def tick(self, frame):
        return round((frame - self.base) / TICK)

    def begin(self, context, at):
        """Read the prompt, then the last two bars as the past, on a clock that starts at a bar line."""
        bar = context.bar * context.beat
        start = round((round(at / bar) - 2) * bar)
        self.base = (
            start if any(event[0] >= start for event in self.played) else max(0, start)
        )
        self.llm.reset()
        words = f"{SYSTEM}{self.prompt.rstrip('. ')}, {context.said()}. "
        self.llm.eval(
            self.llm.tokenize(words.encode(), add_bos=True, special=False)
            + [TEXT + BOS]
        )
        self.played = [event for event in self.played if event[0] >= self.base]
        self.fresh, self.told = False, self.base
        self.others(context, at)
        for frame, length, note in self.played:
            self.feed(self.tick(frame), length, note)

    def others(self, context, until):
        """The song's own notes up to `until`, as events of the piano program."""
        for note in context.notes:
            frame = round(note["start"] * context.beat)
            if self.told <= frame < until and self.llm.n_tokens < ROOM - 64:
                self.feed(
                    self.tick(frame),
                    max(1, min(999, round(note["length"] * context.beat / TICK))),
                    note["pitch"],
                )
        self.told = max(self.told, until)

    def pitches(self, context, shape, taken):
        programs = range(128) if self.program < 0 else [self.program]
        allowed = [
            p
            for p in range(shape.low, shape.high + 1)
            if context.allows(p) and p not in taken
        ]
        return np.array(
            [program * 128 + pitch for program in programs for pitch in allowed]
        )

    def phrase(self, context, shape, at, end):
        if self.fresh or self.tick(end) + 400 > SPAN or self.llm.n_tokens > ROOM - 400:
            self.begin(context, at)
        notes, step, last = (
            [],
            first_step(at, context, shape.steps),
            first_step(end, context, shape.steps),
        )
        while step < last:
            waiting = self.rested and not notes
            ahead = reach(last, round(context.bar * shape.steps), waiting)
            places = np.array(
                [
                    self.tick(frame_of(s, context, shape.steps))
                    for s in range(step, ahead)
                ]
            )
            chosen = step + int(np.searchsorted(places, self.pick(ONSET, places)))
            self.others(context, frame_of(min(chosen, last), context, shape.steps))
            if chosen >= last:
                break
            taken = [note.pitch for note in notes if note.step == chosen]
            options = self.pitches(context, shape, taken)
            if len(options) == 0:
                break
            notes.append(self.note(context, shape, chosen, options))
            step = chosen + (1 if len(taken) + 1 >= shape.voices else 0)
        self.rested = not notes
        return (single(notes) if shape.voices == 1 else notes), []

    def note(self, context, shape, step, options):
        frame = frame_of(step, context, shape.steps)
        self.llm.eval([TEXT + ONSET + self.tick(frame)])
        unit = context.beat / shape.steps / TICK
        lengths = np.array(
            [max(1, min(999, round(n * unit))) for n in range(1, shape.steps * 4 + 1)]
        )
        length = self.pick(LENGTH, lengths)
        self.llm.eval([TEXT + LENGTH + length])
        value = self.pick(PITCH, options, self.worn(options))
        self.llm.eval([TEXT + PITCH + value])
        self.program = value // 128
        self.played.append((frame, length, value))
        return Note(
            step,
            1 + int(np.searchsorted(lengths, length)),
            value % 128,
            accent(step, context, shape),
        )


def accent(step, context, shape):
    """MIDI-LLM writes no loudness, so the bar's first beat, the other beats and the rest get fixed levels."""
    if step % round(context.bar * shape.steps) == 0:
        return 0.9
    return 0.75 if step % shape.steps == 0 else 0.6


def single(notes):
    """One voice: a note ends where the next begins."""
    return [
        Note(
            n.step,
            min(n.length, after.step - n.step) if after else n.length,
            n.pitch,
            n.velocity,
        )
        for n, after in zip(notes, notes[1:] + [None])
    ]


if __name__ == "__main__":
    serve(MANIFEST, MidiLlm)
