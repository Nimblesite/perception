"""Speech to text for the prompt box, on this machine [PROMPT-VOICE-LISTENER].

One JSON object per line, in and out, so any recogniser that speaks these lines can take this one's place. In:
  {"op": "listen", "words": ["Pressure kick", …], "wav": "take.wav"}   open the microphone; `words` are names to expect
  {"op": "finish"}   what was said so far is the whole of it; close the microphone
  {"op": "stop"}     close the microphone and forget what was said
Out: `ready`, `listening`, `heard` with the words so far, `said` with one whole utterance and when each word was said,
`stopped`, and `fault` with the reason. The microphone is open only between `listening` and `stopped`. Nothing leaves
this machine. A take is written as mono 48 kHz only when `wav` names a file; word times are seconds into it.
"""

import argparse
import json
import queue
import sys
import threading
import wave
from pathlib import Path

RATE = 48000
BLOCK = RATE // 20
PAUSE = 1.1
HOTWORD_SCORE = 2.0
TAIL = 0.6
FAULTS = (OSError, ValueError, RuntimeError, ImportError)


def tell(event, **fields):
    print(json.dumps({"event": event, **fields}, ensure_ascii=False), flush=True)


def recognizer(folder):
    """The streaming transducer in `folder`; full-precision files are used only where no int8 one exists.

    A model that comes with its word pieces (bpe.vocab) also leans towards the names it is told to expect.
    """
    import sherpa_onnx

    def part(name):
        found = sorted(folder.glob(f"{name}*.int8.onnx")) or sorted(
            folder.glob(f"{name}*.onnx")
        )
        if not found:
            raise FileNotFoundError(f"The speech model in {folder} has no {name}.")
        return str(found[0])

    vocab = folder / "bpe.vocab"
    search = {"decoding_method": "greedy_search"}
    if vocab.exists():
        search = {
            "decoding_method": "modified_beam_search",
            "modeling_unit": "bpe",
            "bpe_vocab": str(vocab),
            "hotwords_score": HOTWORD_SCORE,
        }
    engine = sherpa_onnx.OnlineRecognizer.from_transducer(
        tokens=str(folder / "tokens.txt"),
        encoder=part("encoder"),
        decoder=part("decoder"),
        joiner=part("joiner"),
        num_threads=2,
        sample_rate=16000,
        feature_dim=80,
        enable_endpoint_detection=True,
        rule1_min_trailing_silence=8,
        rule2_min_trailing_silence=PAUSE,
        **search,
    )
    return engine, vocab.exists()


def plain(text):
    """Words as a person writes them: a model that only knows capitals is not shouting."""
    text = text.strip()
    return text.lower() if text.isupper() else text


def timed(tokens, starts, end):
    """Whole words from word pieces: a piece that opens with a space opens a word, which lasts until the next one."""
    words = []
    for token, start in zip(tokens, starts):
        if token.startswith((" ", "▁")) or not words:
            words.append({"word": "", "start": round(start, 3)})
        words[-1]["word"] += token.strip(" ▁")
    for word, after in zip(words, words[1:] + [{"start": end}]):
        word["end"] = round(max(word["start"], after["start"]), 3)
    return words


class Take:
    """One stretch of listening: the recogniser's stream, the file it is kept in and how much has been heard."""

    def __init__(self, engine, names, path):
        self.engine = engine
        self.stream = engine.create_stream(**names)
        self.kept = bytearray()
        self.path = path
        self.frames = 0
        self.began = 0.0
        self.shown = ""

    def feed(self, samples):
        if self.path:
            self.kept += (samples.clip(-1, 1) * 32767).astype("<i2").tobytes()
        self.frames += len(samples)
        self.stream.accept_waveform(RATE, samples)
        while self.engine.is_ready(self.stream):
            self.engine.decode_stream(self.stream)
        text = self.engine.get_result(self.stream).strip()
        if text != self.shown:
            self.shown = text
            tell("heard", text=plain(text))
        if self.engine.is_endpoint(self.stream):
            self.settle()

    def keep(self):
        """The take so far as a file, whole before anyone is told of it."""
        if self.path:
            with wave.open(self.path, "wb") as file:
                file.setnchannels(1)
                file.setsampwidth(2)
                file.setframerate(RATE)
                file.writeframes(self.kept)

    def settle(self):
        """Report what was said since the last pause as one utterance."""
        end = self.frames / RATE
        if self.shown:
            result = self.engine.get_result_all(self.stream)
            words = timed(
                result.tokens, [self.began + t for t in result.timestamps], end
            )
            for word in words:
                word["word"] = plain(word["word"])
            self.keep()
            tell("said", text=plain(self.shown), words=words, wav=self.path)
        self.engine.reset(self.stream)
        self.began = end
        self.shown = ""

    def finish(self):
        import numpy as np

        self.stream.accept_waveform(RATE, np.zeros(int(RATE * TAIL), dtype="float32"))
        while self.engine.is_ready(self.stream):
            self.engine.decode_stream(self.stream)
        self.shown = self.engine.get_result(self.stream).strip()
        self.settle()


class Listener:
    """Owns the microphone and at most one take. Orders and sound arrive on one queue, so neither can overtake the other."""

    def __init__(self, engine, biased, source):
        self.engine = engine
        self.biased = biased
        self.source = source
        self.inbox = queue.Queue()
        self.microphone = None
        self.take = None

    def listen(self, order):
        import sounddevice

        self.quiet()
        words = [word.upper() for word in order.get("words") or [] if word.strip()]
        names = {"hotwords": "/".join(words)} if words and self.biased else {}
        self.take = Take(self.engine, names, order.get("wav") or "")
        try:
            self.microphone = sounddevice.InputStream(
                samplerate=RATE,
                channels=1,
                dtype="float32",
                blocksize=BLOCK,
                device=self.source,
                callback=lambda data, _frames, _time, _status: self.inbox.put(
                    data[:, 0].copy()
                ),
            )
            self.microphone.start()
        except sounddevice.PortAudioError as problem:
            raise RuntimeError(f"The microphone would not open: {problem}") from problem
        tell("listening")

    def quiet(self):
        if self.microphone:
            self.microphone.close()
            self.microphone = None
            tell("stopped")
        self.take = None

    def obey(self, order):
        op = order.get("op")
        if op == "listen":
            self.listen(order)
        elif op in ("finish", "stop"):
            if op == "finish" and self.take:
                self.take.finish()
            self.quiet()
        else:
            tell("fault", why=f"The listener does not know {op!r}.")

    def orders(self):
        for line in sys.stdin:
            if line.strip():
                self.inbox.put(line)
        self.inbox.put(None)

    def run(self):
        threading.Thread(target=self.orders, daemon=True).start()
        while (item := self.inbox.get()) is not None:
            try:
                if isinstance(item, str):
                    self.obey(json.loads(item))
                elif self.take:
                    self.take.feed(item)
            except FAULTS as problem:  # the box must hear of any device or model failure, and listening must end
                tell("fault", why=str(problem))
                self.quiet()
        self.quiet()


def main():
    options = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    options.add_argument(
        "model", type=Path, help="folder of a sherpa-onnx streaming transducer"
    )
    options.add_argument(
        "--device", help="microphone name or number; the system's own by default"
    )
    chosen = options.parse_args()
    device = int(chosen.device) if (chosen.device or "").isdigit() else chosen.device
    try:
        listener = Listener(*recognizer(chosen.model), device)
    except FAULTS as problem:  # a missing model or package is told, not traced
        tell("fault", why=str(problem))
        return
    tell("ready")
    listener.run()


main()
