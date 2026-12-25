"""Any chat model as a live note model [LIVE-NOTES-MODELS]: Ollama on this computer, or a hosted service with your own key.

The model is asked for one bar at a time as JSON whose schema already limits every note to the grid, the range and the
key, so a small model cannot answer with prose or a wrong note. It can also move the instrument's own controls.
NOTES_CHAT_URL is an OpenAI-style address (http://127.0.0.1:11434/v1, Ollama's, when unset), NOTES_CHAT_MODEL the
model's name there, and NOTES_CHAT_KEY the key a hosted service needs. The key is read from the environment only.
Usage: chat_notes.py [--describe]
"""

import http.client
import json
import os
import time
import urllib.request

from note_model import Note, first_step, frame_of, say, serve

URL = os.environ.get("NOTES_CHAT_URL", "http://127.0.0.1:11434/v1").rstrip("/")
MODEL = os.environ.get("NOTES_CHAT_MODEL", "")
LOCAL = URL.split("//")[-1].split(":")[0].split("/")[0] in ("127.0.0.1", "localhost")
MANIFEST = {
    "id": "chat",
    "name": MODEL or "Chat model",
    "licence": "The chosen model's own",
    "makes": "notes",
    "delivery": "stream",
    "place": "local" if LOCAL else "hosted",
    "needs": "Ollama and a model you have pulled"
    if LOCAL
    else "Your own key; the prompt and this track's notes are sent to the service",
    "uses": {
        "prompt": "input",
        "notes": "input",
        "seed": "input",
        "tempo": "words",
        "meter": "words",
        "key": "words",
        "velocity": "input",
        "chords": "ignored",
        "audio": "ignored",
        "control": "input",
    },
}
REMEMBERED = 4
REST, HOLD = ".", "-"
LETTERS = ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B")
SECONDS = 30


class Chat:
    def __init__(self):
        if not MODEL:
            raise SystemExit("NOTES_CHAT_MODEL does not name a chat model.")
        self.prompt, self.seed, self.bars, self.controls = "", 0, [], []
        self.missed = 0

    def steer(self, prompt, seed):
        self.prompt, self.seed = prompt, seed

    def moved(self, before, at):
        """Each bar is asked for on its own, so another part of the song needs nothing."""

    def schema(self, context, shape, places):
        pitches = [
            named(p) for p in range(shape.low, shape.high + 1) if context.allows(p)
        ]
        row = lambda items, count: {
            "type": "array",
            "minItems": count,
            "maxItems": count,
            "items": items,
        }
        # Every choice is listed: some servers ignore a number's limits but none ignores a list.
        fields = {
            f"line{voice + 1}": row({"enum": [REST, HOLD] + pitches}, places)
            for voice in range(shape.voices)
        }
        fields["loud"] = row({"enum": list(range(3, 10))}, beats(places, shape))
        if self.controls:
            fields["moves"] = {
                "type": "object",
                "additionalProperties": False,
                "required": self.controls,
                "properties": {
                    name: row({"enum": list(range(0, 101, 10))}, beats(places, shape))
                    for name in self.controls
                },
            }
        return {
            "type": "object",
            "additionalProperties": False,
            "required": list(fields),
            "properties": fields,
        }

    def messages(self, context, shape, at, places):
        moves = (
            " `moves` turns each named control, one percentage a beat."
            if self.controls
            else ""
        )
        system = (
            f"You improvise one instrument's part, live, one bar at a time, {context.said()}. Each line has {places} places, "
            f"{shape.steps} to a beat: a note name starts a note, `{HOLD}` holds it and `{REST}` is silence. `loud` is 3 to 9 for "
            f"each beat.{moves} Write a real musical phrase: a rhythm with gaps, a motif that returns, notes that move."
        )
        talk = [{"role": "system", "content": system}]
        for bar in self.bars[-REMEMBERED:]:
            talk += [
                {"role": "user", "content": "Next bar."},
                {"role": "assistant", "content": bar},
            ]
        heard = [
            n
            for n in context.notes
            if at <= n["start"] * context.beat < at + context.bar * context.beat
        ]
        band = (
            f" The song plays {' '.join(named(n['pitch']) for n in heard[:16])} in this bar."
            if heard
            else ""
        )
        return talk + [
            {"role": "user", "content": f"Next bar. Play this: {self.prompt}.{band}"}
        ]

    def ask(self, context, shape, at, places):
        body = {
            "model": MODEL,
            "messages": self.messages(context, shape, at, places),
            "seed": self.seed + len(self.bars),
            "temperature": 0.9,
            "response_format": {
                "type": "json_schema",
                "json_schema": {
                    "name": "bar",
                    "strict": True,
                    "schema": self.schema(context, shape, places),
                },
            },
        }
        headers = {"Content-Type": "application/json"}
        if os.environ.get("NOTES_CHAT_KEY"):
            headers["Authorization"] = f"Bearer {os.environ['NOTES_CHAT_KEY']}"
        request = urllib.request.Request(
            f"{URL}/chat/completions", json.dumps(body).encode(), headers
        )
        with urllib.request.urlopen(request, timeout=SECONDS) as answer:
            return json.load(answer)["choices"][0]["message"]["content"]

    def phrase(self, context, shape, at, end):
        self.controls = context.controls
        first, last = (
            first_step(at, context, shape.steps),
            first_step(end, context, shape.steps),
        )
        places = last - first
        try:
            text = self.ask(context, shape, at, places)
            bar = json.loads(text)
            matched(bar, self.schema(context, shape, places))
        except (
            OSError,
            http.client.HTTPException,
            LookupError,
            TypeError,
            ValueError,
            RecursionError,
        ) as why:
            # The first miss is asked again at once; a service that goes on failing is not asked dozens of times a second.
            time.sleep(min(4.0, 0.25 * 2 ** (self.missed - 1)) if self.missed else 0.0)
            self.missed = min(self.missed + 1, 6)
            say(
                {
                    "event": "fault",
                    "reason": f"The chat model did not answer with a bar: {why}",
                }
            )
            return [], []
        self.missed = 0
        self.bars.append(text)
        notes = [
            note
            for voice in range(shape.voices)
            for note in lined(bar[f"line{voice + 1}"], bar["loud"], first, shape)
        ]
        moves = [
            {
                "event": "control",
                "address": name,
                "value": percent / 100.0,
                "frame": frame_of(first + beat * shape.steps, context, shape.steps),
            }
            for name in self.controls
            for beat, percent in enumerate(bar["moves"][name])
        ]
        return sorted(notes, key=lambda note: note.step), sorted(
            moves, key=lambda move: move["frame"]
        )


def matched(value, schema, name="the bar"):
    """Raise unless `value` is what `schema` asks for: a server may ignore the schema it is sent."""
    if "enum" in schema:
        if value not in schema["enum"]:
            raise ValueError(f"{name} may not hold {str(value)[:20]!r}")
    elif schema["type"] == "array":
        if not isinstance(value, list) or len(value) != schema["minItems"]:
            raise ValueError(f"{name} is not a list of {schema['minItems']}")
        for item in value:
            matched(item, schema["items"], name)
    else:
        for key in schema["required"]:
            if not isinstance(value, dict) or key not in value:
                raise ValueError(f"{name} has no {key}")
            matched(value[key], schema["properties"][key], key)


def beats(places, shape):
    return max(1, -(-places // shape.steps))


def named(pitch):
    return f"{LETTERS[pitch % 12]}{pitch // 12 - 1}"


def numbered(name):
    letter = name.rstrip("-0123456789")
    return LETTERS.index(letter) + 12 * (int(name[len(letter) :]) + 1)


def lined(line, loud, first, shape):
    """One line's notes: a name starts a note, a hold lengthens it, a rest ends it."""
    notes, sounding = [], False
    for place, cell in enumerate(line):
        if cell == HOLD and sounding:
            notes[-1].length += 1
        elif cell in (HOLD, REST):
            sounding = False
        else:
            notes.append(
                Note(first + place, 1, numbered(cell), loud[place // shape.steps] / 9.0)
            )
            sounding = True
    return notes


if __name__ == "__main__":
    serve(MANIFEST, Chat)
