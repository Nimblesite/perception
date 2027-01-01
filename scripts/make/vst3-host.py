"""[STUDIO-VST-SOUND] A small VST3 host without Steinberg's SDK: it plays one instrument through VST3's published tables, on macOS and Windows.

It answers what the worker in src/toolchain/hosts/synth_vst does, so vst3-plugin.mjs checks the plug-in's sound on Windows too.
Usage: vst3-host.py scan <plug-in.vst3>            prints its identity, name and categories
       vst3-host.py describe <plug-in.vst3> <id>   prints its ports and parameters
       vst3-host.py verify-state <plug-in.vst3> <id>   saves it, turns it, restores it and refuses damage
       vst3-host.py stream <plug-in.vst3> <id>     blocks of keys and controls in, blocks of stereo sound out
"""

import ctypes
import json
import pathlib
import struct
import sys
from ctypes import (
    POINTER,
    byref,
    c_char,
    c_double,
    c_float,
    c_int16,
    c_int32,
    c_uint32,
    c_void_p,
)

WINDOWS = sys.platform == "win32"
RATE = 48000
LARGEST = 256
COMPONENT = "E831FF31F2D54301928EBBEE25697802"
CONTROLLER = "DCD7BBE37742448DA874AACC979C759E"
PROCESSOR = "42043F99B7DA453CA569E79D9AAEC33D"
FACTORY2 = "0007B650F24B4C0BA464EDB9F00B2ABB"


def identity(digits: str) -> bytes:
    """The 16 bytes of a published identity: on Windows its first half is laid out as COM does."""
    raw = bytes.fromhex(digits)
    first = raw[3::-1] + raw[5:3:-1] + raw[7:5:-1]
    return first + raw[8:] if WINDOWS else raw


class Event(ctypes.Structure):
    """VST3's `Event` holding a note."""

    _fields_ = [
        ("bus", c_int32),
        ("offset", c_int32),
        ("beat", c_double),
        ("flags", c_int16),
        ("kind", c_int16),
        ("gap", c_int32),
        ("note", c_char * 24),
    ]


class Bus(ctypes.Structure):
    """VST3's `AudioBusBuffers`."""

    _fields_ = [("channels", c_int32), ("silent", ctypes.c_uint64), ("sides", c_void_p)]


class Work(ctypes.Structure):
    """VST3's `ProcessData`."""

    _fields_ = [
        *((name, c_int32) for name in ("mode", "size", "frames", "ins", "outs")),
        *(
            (name, c_void_p)
            for name in (
                "heard",
                "played",
                "turns",
                "turned",
                "keys",
                "sent",
                "context",
            )
        ),
    ]


class Setup(ctypes.Structure):
    """VST3's `ProcessSetup`."""

    _fields_ = [
        ("mode", c_int32),
        ("size", c_int32),
        ("most", c_int32),
        ("rate", c_double),
    ]


def call(thing: c_void_p, slot: int, kinds: list, *values: object) -> int:
    """Method `slot` of an object whose table of methods stands at its start."""
    table = ctypes.cast(thing, POINTER(POINTER(c_void_p))).contents
    return ctypes.CFUNCTYPE(c_int32, c_void_p, *kinds)(table[slot])(thing, *values)


def asked(thing: c_void_p, slot: int, kinds: list, *values: object) -> None:
    """The same, for a method that must succeed."""
    answer = call(thing, slot, kinds, *values)
    if answer != 0:
        sys.exit(f"vst3-host.py: method {slot} answered {answer}")


def table(*rows: tuple) -> tuple[list, c_void_p]:
    """An object of the host's own, as a plug-in holds it: query, hold, let go, then `rows` of kinds and function."""
    refuse = ((c_void_p, c_void_p), lambda *_: -1)
    held = ((), lambda _: 1)
    kept = [
        ctypes.CFUNCTYPE(back, c_void_p, *kinds)(work)
        for back, kinds, work in (
            (row if len(row) == 3 else (c_int32, *row))
            for row in (refuse, held, held, *rows)
        )
    ]
    methods = (c_void_p * len(kept))(*(ctypes.cast(f, c_void_p) for f in kept))
    face = (c_void_p * 1)(ctypes.addressof(methods))
    return [kept, methods, face], c_void_p(ctypes.addressof(face))


class Keys:
    """The host's `IEventList`."""

    def __init__(self) -> None:
        """Count, read and add."""
        self.events: list[Event] = []
        self.kept, self.face = table(
            ((), lambda _: len(self.events)),
            ((c_int32, POINTER(Event)), self.read),
            ((c_void_p,), lambda *_: 1),
        )

    def read(self, _this: int, index: int, out: object) -> int:
        """Event `index`, copied to the plug-in."""
        if not 0 <= index < len(self.events):
            return 1
        out[0] = self.events[index]
        return 0


class Turns:
    """The host's `IParameterChanges`: one `IParamValueQueue` of one point for each turn of a control."""

    def __init__(self, turns: list[tuple[int, int, float]]) -> None:
        """Lay out a queue for each slot, offset and value."""
        queues = [
            table(
                (c_uint32, (), lambda _, slot=slot: slot),
                ((), lambda _: 1),
                (
                    (c_int32, POINTER(c_int32), POINTER(c_double)),
                    lambda _, index, at, to, offset=offset, value=value: self.point(
                        index, at, to, offset, value
                    ),
                ),
            )
            for slot, offset, value in turns
        ]
        rows = (
            ((), lambda _: len(queues)),
            (c_void_p, (c_int32,), lambda _, index: queues[index][1].value),
        )
        self.queues = queues
        self.kept, self.face = table(*rows)

    @staticmethod
    def point(index: int, at: object, to: object, offset: int, value: float) -> int:
        """The queue's only point."""
        if index != 0:
            return 1
        at[0], to[0] = offset, value
        return 0


class Stream:
    """The host's `IBStream` over bytes. It moves at most `most` at a time, as a stream may."""

    def __init__(self, data: bytes = b"", most: int = 1000) -> None:
        """Read, write, seek and tell."""
        self.data, self.at, self.most = bytearray(data), 0, most
        moves = (c_void_p, c_int32, POINTER(c_int32))
        self.kept, self.face = table(
            (moves, self.read), (moves, self.write), ((c_void_p,), lambda *_: 1)
        )

    def read(self, _this: int, to: int, size: int, done: object) -> int:
        """Bytes from here on, copied to the plug-in."""
        piece = bytes(self.data[self.at : self.at + min(size, self.most)])
        ctypes.memmove(to, piece, len(piece))
        self.at += len(piece)
        if done:
            done[0] = len(piece)
        return 0

    def write(self, _this: int, piece: int, size: int, done: object) -> int:
        """Bytes the plug-in saves."""
        taken = min(size, self.most)
        self.data += ctypes.string_at(piece, taken)
        if done:
            done[0] = taken
        return 0


def key(kind: int, offset: int, pitch: int, number: int, velocity: float) -> Event:
    """A note on (the stream's 1, VST3's 0) or a note off (2 and 1)."""
    note = (
        struct.pack("<hhffii", 0, pitch, 0.0, velocity, 0, number)
        if kind == 1
        else struct.pack("<hhfif", 0, pitch, velocity, number, 0.0)
    )
    event = Event(offset=offset, kind=kind - 1)
    ctypes.memmove(ctypes.addressof(event) + Event.note.offset, note, len(note))
    return event


def factory(bundle: pathlib.Path) -> c_void_p:
    """The plug-in's factory, loaded as a DAW loads it."""
    folder = "x86_64-win" if WINDOWS else "MacOS"
    library = ctypes.CDLL(str(next((bundle / "Contents" / folder).iterdir()).resolve()))
    if not WINDOWS:
        library.bundleEntry(None)
    library.GetPluginFactory.restype = c_void_p
    return c_void_p(library.GetPluginFactory())


def queried(thing: c_void_p, digits: str) -> c_void_p:
    """Another interface of `thing`."""
    out = c_void_p()
    asked(thing, 0, [ctypes.c_char_p, POINTER(c_void_p)], identity(digits), byref(out))
    return out


def scan(bundle: pathlib.Path) -> None:
    """Print the first class: identity 16 bytes, cardinality 4, category 32, name 64, flags 4, subcategories 128."""
    told = ctypes.create_string_buffer(1024)
    asked(queried(factory(bundle), FACTORY2), 7, [c_int32, c_void_p], 0, told)

    def text(start: int, size: int) -> str:
        return told.raw[start : start + size].split(b"\0")[0].decode()

    found = {
        "id": told.raw[:16].hex(),
        "name": text(52, 64),
        "categories": text(120, 128),
    }
    print(json.dumps(found))


class Instrument:
    """One instrument, open and ready to play."""

    def __init__(self, bundle: pathlib.Path, number: str) -> None:
        """Make it, set it up for stereo blocks of up to `LARGEST` frames, and start it."""
        self.component = c_void_p()
        asked(
            factory(bundle),
            6,
            [ctypes.c_char_p, ctypes.c_char_p, POINTER(c_void_p)],
            *(bytes.fromhex(number), identity(COMPONENT), byref(self.component)),
        )
        asked(self.component, 3, [c_void_p], None)
        self.processor = queried(self.component, PROCESSOR)
        self.controller = queried(self.component, CONTROLLER)
        setup = Setup(0, 0, LARGEST, RATE)
        asked(self.processor, 7, [c_void_p], byref(setup))
        for media, way in ((0, 1), (1, 0)):
            asked(self.component, 10, [c_int32] * 4, media, way, 0, 1)
        asked(self.component, 11, [c_int32], 1)
        asked(self.processor, 8, [c_int32], 1)
        self.keys = Keys()
        self.sides = [(c_float * LARGEST)() for _ in range(2)]
        self.places = (c_void_p * 2)(*(ctypes.addressof(side) for side in self.sides))
        self.bus = Bus(2, 0, ctypes.addressof(self.places))

    def play(
        self, frames: int, keys: list[Event], turns: list[tuple[int, int, float]]
    ) -> list[float]:
        """One block, both sides interleaved."""
        self.keys.events = keys
        changes = Turns(turns)
        work = Work(frames=frames, outs=1, played=ctypes.addressof(self.bus))
        work.keys, work.turns = self.keys.face, changes.face
        asked(self.processor, 9, [c_void_p], byref(work))
        both = zip(*(side[:frames] for side in self.sides), strict=True)
        return [sample for pair in both for sample in pair]

    def value(self, slot: int) -> float:
        """Where a parameter stands, 0 to 1."""
        methods = ctypes.cast(self.controller, POINTER(POINTER(c_void_p))).contents
        return ctypes.CFUNCTYPE(c_double, c_void_p, c_uint32)(methods[14])(
            self.controller, slot
        )

    def parameters(self) -> list[dict]:
        """Every parameter: id 4 bytes, three names of 256, steps 4, its default 8, group 4 and flags 4."""
        found = []
        for index in range(call(self.controller, 8, [])):
            told = ctypes.create_string_buffer(1024)
            asked(self.controller, 9, [c_int32, c_void_p], index, told)
            slot = struct.unpack_from("<I", told.raw)[0]
            steps, _start, _group, flags = struct.unpack_from("<idii", told.raw, 772)
            name = told.raw[4:260].decode("utf-16-le").split("\0")[0]
            found.append(
                {"id": slot, "name": name, "steps": steps}
                | {"initial": self.value(slot), "automatable": bool(flags & 1)}
            )
        return found

    def saved(self) -> bytes:
        """Its state, as a project keeps it."""
        state = Stream()
        asked(self.component, 13, [c_void_p], state.face)
        return bytes(state.data)

    def restore(self, data: bytes) -> int:
        """Its answer to a state from a project."""
        state = Stream(data)
        return call(self.component, 12, [c_void_p], state.face)

    def close(self) -> None:
        """Stop it and let go of every interface."""
        asked(self.processor, 8, [c_int32], 0)
        asked(self.component, 11, [c_int32], 0)
        asked(self.component, 4, [])
        call(self.processor, 2, [])
        call(self.controller, 2, [])
        if call(self.component, 2, []) != 0:
            sys.exit("vst3-host.py: the instrument outlives its last holder")


def describe(one: Instrument) -> None:
    """Print its ports and its parameters."""
    ports = [
        call(one.component, 7, [c_int32, c_int32], *port) for port in ((0, 0), (1, 0))
    ]
    told = {"inputs": ports[0], "outputs": len(one.sides), "notes": ports[1] == 1}
    print(json.dumps(told | {"parameters": one.parameters()}))


def verify_state(one: Instrument) -> None:
    """A saved state brings every control back; a damaged one is refused and changes nothing."""
    first, slot = one.saved(), one.parameters()[0]["id"]
    before = one.value(slot)
    turned = 0.25 if before >= 0.5 else 0.75
    one.play(64, [], [(slot, 0, turned)])
    second = one.saved()
    if abs(one.value(slot) - turned) > 1e-6 or second == first:
        sys.exit("vst3-host.py: a turned control is not in the state")
    for damaged in (b"", first[: len(first) // 2], b"\xff" + first, b"{}"):
        if one.restore(damaged) == 0 or one.saved() != second:
            sys.exit(f"vst3-host.py: a damaged state of {len(damaged)} bytes was taken")
    if (
        one.restore(first) != 0
        or one.saved() != first
        or abs(one.value(slot) - before) > 1e-6
    ):
        sys.exit("vst3-host.py: the state did not come back")
    print(json.dumps({"event": "vst.state-restored", "bytes": len(first)}))


def stream(one: Instrument) -> None:
    """Play blocks from standard input until it ends."""
    source, sink = sys.stdin.buffer, sys.stdout.buffer
    sink.write(struct.pack("<4I", 0x3156534F, 0, 2, 1))
    while head := source.read(12):
        frames, many, more = struct.unpack("<3I", head)
        keys, turns = [], []
        for _ in range(many):
            kind, offset, pitch, _, note, velocity = struct.unpack(
                "<5If", source.read(24)
            )
            keys.append(key(kind, offset, pitch, note, velocity))
        for _ in range(more):
            turns.append(struct.unpack("<IId", source.read(16)))
        sink.write(
            struct.pack(f"<2I{frames * 2}f", frames, 0, *one.play(frames, keys, turns))
        )


if __name__ == "__main__":
    match sys.argv[1:]:
        case ["scan", bundle]:
            scan(pathlib.Path(bundle))
        case ["describe" | "verify-state" | "stream" as asks, bundle, number]:
            instrument = Instrument(pathlib.Path(bundle), number)
            {"describe": describe, "verify-state": verify_state, "stream": stream}[
                asks
            ](instrument)
            instrument.close()
        case _:
            sys.exit(__doc__)
