"""[STUDIO-VST-SOUND] A small VST3 host without Steinberg's SDK: it plays one instrument through VST3's published tables, on macOS and Windows.

It answers what the worker in src/toolchain/hosts/synth_vst does, so vst3-plugin.mjs checks the plug-in's sound on Windows too.
Usage: vst3-host.py scan <plug-in.vst3>            prints its identity, name and categories
       vst3-host.py stream <plug-in.vst3> <id>     blocks of keys in, blocks of stereo sound out
"""

import ctypes
import json
import pathlib
import struct
import sys
from ctypes import POINTER, byref, c_char, c_double, c_float, c_int16, c_int32, c_void_p

WINDOWS = sys.platform == "win32"
RATE = 48000
LARGEST = 256
COMPONENT = "E831FF31F2D54301928EBBEE25697802"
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


class Keys:
    """The host's own `IEventList`: a table of functions a plug-in calls."""

    def __init__(self) -> None:
        """Lay out the table: query, hold, let go, count, read, add."""
        self.events: list[Event] = []
        one = ctypes.CFUNCTYPE(c_int32, c_void_p)
        read = ctypes.CFUNCTYPE(c_int32, c_void_p, c_int32, POINTER(Event))
        refuse = ctypes.CFUNCTYPE(c_int32, c_void_p, c_void_p, c_void_p)
        self.kept = [
            refuse(lambda *_: -1),
            one(lambda _: 1),
            one(lambda _: 1),
            one(lambda _: len(self.events)),
            read(self.read),
            refuse(lambda *_: 1),
        ]
        self.table = (c_void_p * 6)(*(ctypes.cast(f, c_void_p) for f in self.kept))
        self.face = c_void_p(ctypes.addressof(self.table))

    def read(self, _this: int, index: int, out: object) -> int:
        """Event `index`, copied to the plug-in."""
        if not 0 <= index < len(self.events):
            return 1
        out[0] = self.events[index]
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


def stream(bundle: pathlib.Path, number: str) -> None:
    """Play blocks from standard input until it ends."""
    component = c_void_p()
    asked(
        factory(bundle),
        6,
        [ctypes.c_char_p, ctypes.c_char_p, POINTER(c_void_p)],
        *(bytes.fromhex(number), identity(COMPONENT), byref(component)),
    )
    asked(component, 3, [c_void_p], None)
    processor = queried(component, PROCESSOR)
    setup = Setup(0, 0, LARGEST, RATE)
    asked(processor, 7, [c_void_p], byref(setup))
    for media, way in ((0, 1), (1, 0)):
        asked(component, 10, [c_int32] * 4, media, way, 0, 1)
    asked(component, 11, [c_int32], 1)
    asked(processor, 8, [c_int32], 1)
    keys = Keys()
    sides = [(c_float * LARGEST)() for _ in range(2)]
    places = (c_void_p * 2)(*(ctypes.addressof(side) for side in sides))
    bus = Bus(2, 0, ctypes.addressof(places))
    source, sink = sys.stdin.buffer, sys.stdout.buffer
    sink.write(struct.pack("<4I", 0x3156534F, 0, 2, 1))
    while head := source.read(12):
        frames, many, _ = struct.unpack("<3I", head)
        keys.events = []
        for _ in range(many):
            kind, offset, pitch, _, note, velocity = struct.unpack(
                "<5If", source.read(24)
            )
            keys.events.append(key(kind, offset, pitch, note, velocity))
        work = Work(frames=frames, outs=1, played=ctypes.addressof(bus), keys=keys.face)
        # An interface is a place that holds its table's place.
        face = c_void_p(keys.face.value)
        work.keys = ctypes.addressof(face)
        asked(processor, 9, [c_void_p], byref(work))
        both = [
            sample
            for pair in zip(*(side[:frames] for side in sides))
            for sample in pair
        ]
        sink.write(struct.pack(f"<2I{frames * 2}f", frames, 0, *both))
    asked(processor, 8, [c_int32], 0)
    asked(component, 11, [c_int32], 0)
    asked(component, 4, [])
    call(processor, 2, [])
    if call(component, 2, []) != 0:
        sys.exit("vst3-host.py: the instrument outlives its last holder")


if __name__ == "__main__":
    match sys.argv[1:]:
        case ["scan", bundle]:
            scan(pathlib.Path(bundle))
        case ["stream", bundle, number]:
            stream(pathlib.Path(bundle), number)
        case _:
            sys.exit(__doc__)
