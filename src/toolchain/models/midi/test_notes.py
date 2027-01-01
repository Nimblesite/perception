"""The note adapters' protocol and the OSC bridge, run as Studio runs them [LIVE-NOTES-MODELS] [DAW-OSC-PEERS].

A small server answers in the chat model's place with bars written here, so what is checked is the adapter, not a model.
"""

import contextlib
import json
import os
import random
import re
import socket
import struct
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

import osc_bridge
from note_model import Context, first_step, frame_of, reach

HERE = Path(__file__).parent
STUDIO = HERE.parents[3]
# [SYNTH-ARRANGEMENT-FILE] A project file's suffix, as Studio's own source declares it.
SUFFIX = "." + re.search(
    r'^ *export extension = "(\w+)"',
    (STUDIO / "src/studio/src/song_files.ospml").read_text(),
    re.MULTILINE,
).group(1)
DAW = Path(os.environ.get("DAW", STUDIO / "target/daw/daw"))
BAR = {
    "line1": ["C4", "-", "G4", ".", "C5", "-", "-", "-"],
    "loud": [9, 3, 6, 6],
    "moves": {"cutoff": [0, 50, 100, 20]},
}


CLOSED = object()


def free_port():
    """A UDP port nothing is listening on."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


class Asked(BaseHTTPRequestHandler):
    replies, requests, always = [], [], False
    # Cleared, no request is answered.
    answering = threading.Event()
    answering.set()

    def do_POST(self):
        self.requests.append(
            json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        )
        self.answering.wait(60)
        reply = self.fitting() if self.always else self.replies.pop(0)
        if reply is CLOSED:
            self.close_connection = True
            return
        if isinstance(reply, (str, type(None))):
            reply = {"choices": [{"message": {"content": reply}}]}
        body = json.dumps(reply).encode()
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)

    def fitting(self):
        """A bar of one note, as this request asks for it."""
        asked = self.requests[-1]["response_format"]["json_schema"]["schema"]
        line, loud = asked["properties"]["line1"], asked["properties"]["loud"]
        return json.dumps(
            {
                "line1": [line["items"]["enum"][-1]] + ["."] * (line["minItems"] - 1),
                "loud": [9] * loud["minItems"],
            }
        )

    def log_message(self, *_):
        pass


class Grid(unittest.TestCase):
    def test_every_place_of_every_meter_and_tempo_is_found_again_from_its_frame(self):
        for tempo in (60.0, 97.5, 126.0, 133.7):
            for steps in (1, 2, 3, 4, 8):
                context = Context(tempo=tempo)
                for step in range(0, 400, 7):
                    frame = frame_of(step, context, steps)
                    self.assertEqual(first_step(frame, context, steps), step)
                    self.assertEqual(first_step(frame + 1, context, steps), step)
                    self.assertEqual(first_step(frame + 2, context, steps), step + 1)

    def test_the_key_allows_its_own_seven_notes_and_an_unknown_key_allows_all(self):
        flat_major = Context(tonic=8, mode="major", keyed=True)
        self.assertEqual(
            [p % 12 for p in range(60, 72) if flat_major.allows(p)],
            [0, 1, 3, 5, 7, 8, 10],
        )
        self.assertTrue(all(Context().allows(p) for p in range(128)))

    def test_a_model_may_rest_one_bar_but_not_two(self):
        self.assertEqual(reach(16, 8, False), 24)
        self.assertEqual(reach(16, 8, True), 16)


class ChatModel(unittest.TestCase):
    def setUp(self):
        self.server = HTTPServer(("127.0.0.1", 0), Asked)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        environment = {
            **os.environ,
            "NOTES_CHAT_URL": f"http://127.0.0.1:{self.server.server_port}/v1",
            "NOTES_CHAT_MODEL": "stand-in",
        }
        self.model = subprocess.Popen(
            [sys.executable, HERE / "chat_notes.py"],
            env=environment,
            text=True,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
        )
        self.assertEqual(self.heard()["event"], "ready")

    def tearDown(self):
        self.tell(event="stop")
        self.assertEqual(self.model.wait(5), 0)
        self.model.stdin.close()
        self.model.stdout.close()
        self.server.shutdown()
        self.server.server_close()

    def tell(self, **event):
        self.model.stdin.write(json.dumps(event) + "\n")
        self.model.stdin.flush()

    def heard(self):
        return json.loads(self.model.stdout.readline())

    def bar(self):
        events = [self.heard()]
        while events[-1]["event"] != "done":
            events.append(self.heard())
        return events

    def test_a_bar_lands_on_the_grid_in_the_key_and_a_broken_answer_is_a_fault_not_a_note(
        self,
    ):
        Asked.requests.clear()
        Asked.replies[:] = [json.dumps(BAR), "not a bar"]
        self.tell(
            event="context",
            tempo=120.0,
            meterTop=4,
            meterBottom=4,
            key={"tonic": 0, "mode": "major", "confidence": 0.9},
            notes=[],
        )
        self.tell_shape()
        self.tell(event="prompt", text="a calm answer", seed=3)
        self.tell(event="seek", frame=96000)
        self.tell(event="render", frames=96000)
        events = self.bar()
        notes = [
            (e["frame"], e["pitch"], e["velocity"])
            for e in events
            if e["event"] == "note" and e["on"]
        ]
        self.assertEqual(
            notes, [(96000, 60, 1.0), (120000, 67, 0.333), (144000, 72, 0.667)]
        )
        self.assertEqual(
            [e["frame"] for e in events if e["event"] == "note" and not e["on"]],
            [119999, 131999, 191999],
        )
        self.assertEqual(
            [(e["frame"], e["value"]) for e in events if e["event"] == "control"],
            [(96000, 0.0), (120000, 0.5), (144000, 1.0), (168000, 0.2)],
        )
        choices = Asked.requests[0]["response_format"]["json_schema"]["schema"][
            "properties"
        ]["line1"]["items"]["enum"]
        self.assertEqual(
            choices, [".", "-", "C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
        )
        self.assertIn("a calm answer", Asked.requests[0]["messages"][-1]["content"])
        self.assertIn("4/4 time, 120 BPM", Asked.requests[0]["messages"][0]["content"])
        self.tell(event="render", frames=96000)
        broken = self.bar()
        self.assertEqual([e["event"] for e in broken], ["fault", "done"])

    def tell_shape(self):
        self.tell(
            event="shape", steps=2, low=60, high=72, voices=1, controls=["cutoff"]
        )

    def test_an_answer_that_is_nearly_a_bar_costs_that_bar_and_the_model_plays_on(self):
        whole = {"line1": ["C4", "-", ".", "."], "loud": [9, 9]}
        moved = {**whole, "moves": {"cutoff": [0, 100]}}
        nearly = [
            json.dumps(wrong)
            for wrong in (
                [1],
                7,
                None,
                {},
                {"line1": whole["line1"], "moves": moved["moves"]},
                {**moved, "loud": [9]},
                {**moved, "loud": 9},
                {**moved, "loud": ["9", "9"]},
                {**moved, "loud": [9, 90]},
                {**moved, "line1": ["C4"]},
                {**moved, "line1": ["C4", "-", ".", ".", "."]},
                {**moved, "line1": ["Cb4", "-", ".", "."]},
                {**moved, "line1": ["C9", "-", ".", "."]},
                {**moved, "line1": [None, "-", ".", "."]},
                {**moved, "line1": [["C4"], "-", ".", "."]},
                {**moved, "line1": {"0": "C4"}},
                whole,
                {**whole, "moves": []},
                {**whole, "moves": {}},
                {**whole, "moves": {"cutoff": [0]}},
                {**whole, "moves": {"cutoff": [0, 1000]}},
            )
        ]
        nearly += ["[" * 100000, None, {}, [], {"choices": []}, {"choices": None}]
        nearly += [{"choices": [{"message": None}]}, CLOSED]
        self.tell_shape()
        for wrong in nearly:
            Asked.replies[:] = [wrong, json.dumps(moved)]
            with self.subTest(answer=str(wrong)[:80]):
                self.tell(event="render", frames=48000)
                events = self.bar()
                self.assertEqual([e["event"] for e in events], ["fault", "done"])
                self.assertIn("did not answer with a bar", events[0]["reason"])
                self.tell(event="render", frames=48000)
                self.assertEqual(
                    [e["event"] for e in self.bar()],
                    ["note", "note", "control", "control", "done"],
                )

        Asked.replies[:] = ["not a bar"] * 4
        began = time.monotonic()
        for _ in range(4):
            self.tell(event="render", frames=48000)
            self.assertEqual(self.bar()[0]["event"], "fault")
        self.assertGreater(time.monotonic() - began, 1.7)


class Bridge(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.controls = str(Path(self.folder.name) / "controls")
        self.peer = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.peer.bind(("127.0.0.1", 0))
        self.peer.settimeout(0.01)
        self.port = free_port()
        self.clock(0)
        plan = (
            ["1"]
            + [f"n {step * 6000} 3000 {60 + step} 0.5 0" for step in range(12)]
            + ["c 30000 cutoff 0.25", "."]
        )
        Path(self.controls + ".notes.0").write_text("\n".join(plan))
        environment = {
            **os.environ,
            "NOTES_OSC_PORT": str(self.port),
            "NOTES_OSC_TO": f"127.0.0.1:{self.peer.getsockname()[1]}",
        }
        self.bridge = subprocess.Popen(
            [sys.executable, HERE / "osc_bridge.py", self.controls], env=environment
        )
        self.assertTrue(until(lambda: Path(self.controls + ".osc").exists()))

    def tearDown(self):
        Path(self.controls + ".at").write_text("-1\n")
        self.assertEqual(self.bridge.wait(5), 0)
        self.peer.close()
        self.folder.cleanup()

    def clock(self, frame):
        osc_bridge.whole_write(self.controls + ".at", f"{frame}\n")

    def played(self, seconds):
        """The play's clock steps a block at a time, as the renderer writes it; the bundles that came meanwhile."""
        began, bundles = time.time(), []
        while time.time() - began < seconds:
            self.clock(int((time.time() - began) * 48000) // 960 * 960)
            try:
                bundles.append((time.time(), self.peer.recv(4096)))
            except TimeoutError:
                continue
        return began, bundles

    def test_notes_and_moves_reach_another_app_before_they_sound_stamped_with_their_time(
        self,
    ):
        began, bundles = self.played(1.4)
        stamped = {}
        for arrived, packet in bundles:
            whole, part = struct.unpack(">II", packet[8:16])
            at = whole - osc_bridge.EPOCH + part / 2**32
            (body,) = osc_bridge.opened(packet)
            stamped[body] = at - began
        for step in range(1, 11):
            note = osc_bridge.message("/track/1/note", 60 + step, 0.5, 3000 / 48000)
            self.assertAlmostEqual(stamped[note], step * 0.125, delta=0.03)
        self.assertIn(osc_bridge.message("/track/1/instrument/cutoff", 0.25), stamped)

    def test_a_clock_read_late_does_not_move_the_notes(self):
        outbox = osc_bridge.Outbox(self.controls, "127.0.0.1:9")
        written = time.time() - 0.1
        self.clock(9600)
        os.utime(self.controls + ".at", (written, written))
        outbox.read()
        self.assertAlmostEqual(outbox.began, written - 0.2, delta=0.001)
        outbox.socket.close()
        self.clock(0)

    def test_the_newest_value_of_each_address_waits_and_malformed_packets_do_not(self):
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sender:
            there = ("127.0.0.1", self.port)
            for value in range(50):
                sender.sendto(osc_bridge.message("/track/1/gain", value / 50), there)
            sender.sendto(
                osc_bridge.bundle(
                    time.time(), osc_bridge.message("/bus/Fog/gain", 0.5)
                ),
                there,
            )
            for junk in (
                b"",
                b"abc",
                b"#bundle\0" + b"\0" * 8 + b"\xff\xff\xff\xff",
                b"track/1\0",
            ):
                sender.sendto(junk, there)
        osc_file = Path(self.controls + ".osc")
        self.assertTrue(
            until(lambda: len(osc_file.read_text().split("\n")) >= 3),
            osc_file.read_text(),
        )
        rows = osc_file.read_text().split("\n")
        self.assertEqual(rows[-1], ".")
        bodies = [bytes(map(int, row.split(" ")[1:])) for row in rows[:-1]]
        self.assertEqual(
            bodies,
            [
                osc_bridge.message("/track/1/gain", 49 / 50),
                osc_bridge.message("/bus/Fog/gain", 0.5),
            ],
        )
        self.assertEqual([int(row.split(" ")[0]) for row in rows[:-1]], [50, 51])

    def test_bundles_inside_bundles_are_read_a_few_deep_and_never_end_the_bridge(self):
        gain = osc_bridge.message("/track/1/gain", 0.5)
        pan = osc_bridge.message("/track/1/pan", 0.25)

        def nested(item, depth):
            for _ in range(depth):
                item = osc_bridge.bundle(0, item)
            return item

        self.assertEqual(osc_bridge.opened(nested(gain, 4)), [gain])
        self.assertEqual(osc_bridge.opened(nested(gain, 5)), [])
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sender:
            # A Mac sends no more than 9,216 bytes at once unless it is asked to.
            sender.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 65535)
            for packet in (nested(gain, 1200), nested(gain, 3000), nested(pan, 2)):
                sender.sendto(packet, ("127.0.0.1", self.port))
        osc_file = Path(self.controls + ".osc")
        self.assertTrue(
            until(lambda: osc_file.read_text().startswith("1 ")),
            osc_file.read_text(),
        )
        self.assertIsNone(self.bridge.poll())
        rows = osc_file.read_text().split("\n")
        self.assertEqual(
            rows, [f"1 {' '.join(map(str, pan))}", "."], "only the shallow one"
        )

    def test_osc_that_cannot_work_says_so_and_the_other_direction_goes_on(self):
        note = "n 9600 3000 61 0.5"
        # The test holds this port itself: the other bridge may not have bound its own yet.
        taken = str(self.peer.getsockname()[1])
        for inward, outward, told in (
            (taken, "", ["OSC input is off"]),
            ("70000", "", ["OSC input is off"]),
            ("nine", "", ["OSC input is off"]),
            ("0", "10.0.0.5", ["OSC output is off"]),
            ("0", "127.0.0.1:70000", ["OSC output is off"]),
            ("0", "nowhere.invalid:9", ["OSC output is off"]),
            (taken, "10.0.0.5", ["OSC input is off", "OSC output is off"]),
        ):
            heard = len(told)
            with (
                self.subTest(inward=inward, outward=outward),
                tempfile.TemporaryDirectory() as folder,
            ):
                controls = str(Path(folder) / "controls")
                Path(controls + ".notes.0").write_text(f"1\n{note}\n.")
                osc_bridge.whole_write(controls + ".at", "960\n")
                bridge = subprocess.Popen(
                    [sys.executable, HERE / "osc_bridge.py", controls],
                    env={**os.environ, "NOTES_OSC_PORT": inward}
                    | {"NOTES_OSC_TO": outward},
                )

                def words(heard=controls + ".osc"):
                    rows = osc_bridge.text(heard).split("\n")[:-1]
                    return [row.partition("!")[2] for row in rows if "!" in row]

                self.assertTrue(until(lambda n=heard: len(words()) == n), words())
                time.sleep(0.3)
                self.assertIsNone(bridge.poll(), "the bridge goes on")
                for said, start in zip(words(), told, strict=True):
                    self.assertTrue(said.startswith(start), said)
                Path(controls + ".at").write_text("-1\n")
                self.assertEqual(bridge.wait(5), 0)


def alive(pid):
    try:
        return "Z" not in Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1][:3]
    except OSError:
        return (
            subprocess.run(
                ["ps", "-p", str(pid)], stdout=subprocess.DEVNULL, check=False
            ).returncode
            == 0
        )


def until(met, seconds=8.0):
    """Whether `met` comes true within `seconds`."""
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if met():
            return True
        time.sleep(0.05)
    return bool(met())


class Player(unittest.TestCase):
    """note-player.sh, the renderer's own conductor, the chat adapter and the bridge together, as Studio starts them."""

    def setUp(self):
        self.server = HTTPServer(("127.0.0.1", 0), Asked)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        Asked.replies.clear()
        Asked.requests.clear()
        Asked.always = True
        self.folder = tempfile.TemporaryDirectory()
        self.live = Path(self.folder.name)
        self.controls = str(self.live / "controls")
        song = json.loads(
            (STUDIO / f"src/studio/test/render-clock{SUFFIX}").read_text()
        )
        lead = song["tracks"][1]
        lead["players"] = [
            {"model": "chat", "prompt": "first words", "seed": 0, "steps": 2}
            | {"low": 36, "high": 96, "voices": 1, "controls": []}
            | {"enabled": True, "target": 1}
        ]
        self.song = song | {"tracks": [lead]}
        (self.live / f"project{SUFFIX}").write_text(json.dumps(self.song))
        self.clock(0)
        self.publish(1, "")
        self.port = free_port()
        self.pids = set()
        self.player = self.start()

    def tearDown(self):
        Asked.answering.set()
        self.clock(-1)
        until(lambda: not self.left())
        for pid in self.left():
            # It may end by itself between being listed and being killed.
            with contextlib.suppress(ProcessLookupError):
                os.kill(pid, 9)
        self.player.kill()
        self.player.wait()
        Asked.always = False
        self.server.shutdown()
        self.server.server_close()
        self.folder.cleanup()

    def start(self, daw=DAW):
        environment = {
            **os.environ,
            "NOTE_PYTHON": sys.executable,
            "NOTES_CHAT_URL": f"http://127.0.0.1:{self.server.server_port}/v1",
            "NOTES_CHAT_MODEL": "stand-in",
            "NOTES_OSC_PORT": str(self.port),
            "NOTES_OSC_TO": "",
            "NOTE_ABANDONED_MS": "1000",
            "NOTE_POLL_SECONDS": "0.05",
            "NOTE_STALL_TICKS": "20",
        }
        return subprocess.Popen(
            ["/bin/sh", HERE / "note-player.sh", daw, self.live / f"project{SUFFIX}"]
            + [self.live, "0", "32", self.controls],
            env=environment,
        )

    def clock(self, frame):
        osc_bridge.whole_write(self.controls + ".at", f"{frame}\n")

    def publish(self, revision, song):
        """The live controls, as Studio writes them: the slot first, then the revision that names it."""
        slot = Path(f"{self.controls}.{revision % 2}")
        slot.write_text(f"{revision}\n0\n{song}")
        osc_bridge.whole_write(self.controls, f"{revision}\n")

    def state(self):
        try:
            return json.loads(Path(self.controls + ".notes.0.state").read_text())
        except (OSError, ValueError):
            return {}

    def left(self):
        """What this play started that still runs."""
        try:
            started = Path(self.controls + ".started").read_text().split()
        except OSError:
            started = []
        self.pids |= {int(pid) for pid in started}
        return [pid for pid in self.pids if alive(pid)]

    def wait_started(self):
        self.assertTrue(until(lambda: self.state().get("made", 0) >= 1))
        self.assertEqual(len(self.left()), 3)

    def test_a_song_slow_to_start_keeps_its_notes_and_osc_and_leaves_nothing_behind(
        self,
    ):
        self.wait_started()
        time.sleep(1.4)
        self.assertIsNone(self.player.poll())
        self.assertEqual(len(self.left()), 3)
        made = self.state()["made"]
        # The song starts: the model writes on, new words reach it, and another app is still heard.
        steered = json.loads(json.dumps(self.song))
        steered["tracks"][0]["players"][0]["prompt"] = "second words"
        self.publish(2, json.dumps(steered))
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sender:
            sender.sendto(
                osc_bridge.message("/track/1/gain", 0.5), ("127.0.0.1", self.port)
            )
        osc_file = Path(self.controls + ".osc")
        for bar in range(1, 5):
            self.clock(bar * 120000)
            if until(
                lambda: (
                    self.state().get("made", 0) > made
                    and "second words" in Asked.requests[-1]["messages"][-1]["content"]
                    and osc_file.read_text().startswith("1 47 ")
                ),
                1.0,
            ):
                break
        self.assertGreater(self.state()["made"], made)
        self.assertEqual(self.state()["state"], "playing")
        self.assertIn("second words", Asked.requests[-1]["messages"][-1]["content"])
        self.assertTrue(Path(self.controls + ".osc").read_text().startswith("1 47 "))
        self.clock(-1)
        self.assertEqual(self.player.wait(8), 0)
        self.assertEqual(self.left(), [])
        self.assertEqual(list(self.live.glob("notes.*")), [])

    def test_a_player_killed_before_the_song_starts_takes_its_models_with_it(self):
        self.wait_started()
        self.player.kill()
        self.player.wait()
        self.assertTrue(until(lambda: not self.left()), "still running")
        # A folder a cut-off play could not remove goes at the next.
        old = self.live / "notes.abc123"
        old.mkdir()
        self.player = self.start()
        self.assertTrue(until(lambda: not old.exists()))

    def test_a_conductor_that_cannot_start_says_so_and_is_not_started_again(self):
        self.assertTrue(until(lambda: self.state().get("made", 0) >= 1))
        self.player.kill()
        self.player.wait()
        self.assertTrue(until(lambda: not self.left()))
        # A renderer that lists the module, then fails as its conductor.
        tries = self.live / "tries"
        broken = self.live / "daw"
        broken.write_text(
            '#!/bin/sh\n[ "$5" = modules ] && { echo "0 chat"; exit; }\n'
            f'echo try >> "{tries}"\nexit 3\n'
        )
        broken.chmod(0o755)
        self.player = self.start(broken)
        self.assertTrue(until(lambda: self.state().get("state") == "fault"))
        self.assertIn("conductor", self.state()["fault"])
        time.sleep(0.3)
        self.assertEqual(tries.read_text(), "try\n")

    def test_a_model_that_never_answers_ends_with_the_song(self):
        self.assertTrue(until(lambda: self.state().get("made", 0) >= 1))
        Asked.answering.clear()
        asked = len(Asked.requests)
        for bar in range(1, 40):
            self.clock(bar * 120000)
            if until(lambda: len(Asked.requests) > asked, 0.2):
                break
        self.assertGreater(len(Asked.requests), asked, "the model waits for an answer")
        self.assertEqual(len(self.left()), 3)
        self.clock(-1)
        self.assertEqual(self.player.wait(15), 0)
        self.assertEqual(self.left(), [])
        self.assertEqual(list(self.live.glob("notes.*")), [])

    def test_a_song_that_stands_still_once_started_ends_the_notes_and_says_so(self):
        self.assertTrue(until(lambda: self.state().get("made", 0) >= 1))
        self.clock(960)
        self.assertEqual(self.player.wait(10), 0)
        self.assertEqual(self.state()["state"], "fault")
        self.assertIn("stood still for 1 second", self.state()["fault"])
        self.assertEqual(self.left(), [])


class Stopped(unittest.TestCase):
    """note-player.sh with a stand-in renderer and model that run until they are told to stop."""

    DAW = '#!/bin/sh\ncase $5 in modules) echo "0 chat" ;; *) exec cat ;; esac\n'
    PYTHON = (
        "#!/bin/sh\ncase $1 in *osc_bridge.py) exec sleep 60 ;; *) exec cat ;; esac\n"
    )

    def play(self, folder):
        folder.mkdir()
        (folder / "controls").write_text("1\n")
        (folder / "controls.at").write_text("0\n")
        return subprocess.Popen(
            ["/bin/sh", HERE / "note-player.sh", folder.parent / "daw"]
            + [folder / "project", folder, "0", "8", folder / "controls"],
            env=os.environ
            | {
                "NOTE_PYTHON": str(folder.parent / "python"),
                "NOTE_POLL_SECONDS": "0.02",
            },
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )

    def running(self, plays):
        """Every process of these plays, each of which is a process group."""
        table = subprocess.check_output(["ps", "-Ao", "pgid=,stat=,args="], text=True)
        groups = {str(play.pid) for play in plays}
        rows = [row.split(None, 2) for row in table.splitlines()]
        return [row for row in rows if row[0] in groups and row[1][0] != "Z"]

    def test_a_play_stopped_at_any_moment_leaves_nothing_running(self):
        chance = random.Random(7)
        with tempfile.TemporaryDirectory() as home:
            for name, text in (("daw", self.DAW), ("python", self.PYTHON)):
                (Path(home) / name).write_text(text)
                (Path(home) / name).chmod(0o755)
            for batch in range(16):
                now = time.monotonic()
                plays = [self.play(Path(home) / f"{batch}-{i}") for i in range(25)]
                stops = sorted(now + chance.uniform(0.02, 0.4) for _ in plays)
                for play, stop in zip(chance.sample(plays, 25), stops):
                    time.sleep(max(0, stop - time.monotonic()))
                    play.terminate()
                for play in plays:
                    play.wait()
                until(lambda active=plays: not self.running(active), 2)
                left = self.running(plays)
                for group in {row[0] for row in left}:
                    with contextlib.suppress(ProcessLookupError):
                        os.killpg(int(group), 9)
                self.assertEqual(left, [])


if __name__ == "__main__":
    unittest.main()
