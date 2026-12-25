"""The note adapters' protocol and the OSC bridge, run as Studio runs them [LIVE-NOTES-MODELS] [DAW-OSC-PEERS].

A small server answers in the chat model's place with bars written here, so what is checked is the adapter, not a model.
"""

import json
import os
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
BAR = {
    "line1": ["C4", "-", "G4", ".", "C5", "-", "-", "-"],
    "loud": [9, 3, 6, 6],
    "moves": {"cutoff": [0, 50, 100, 20]},
}


class Asked(BaseHTTPRequestHandler):
    replies, requests = [], []

    def do_POST(self):
        self.requests.append(
            json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        )
        body = json.dumps(
            {"choices": [{"message": {"content": self.replies.pop(0)}}]}
        ).encode()
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)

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
        self.tell(
            event="shape", steps=2, low=60, high=72, voices=1, controls=["cutoff"]
        )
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


class Bridge(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.controls = str(Path(self.folder.name) / "controls")
        self.peer = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.peer.bind(("127.0.0.1", 0))
        self.peer.settimeout(0.01)
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.bind(("127.0.0.1", 0))
            self.port = probe.getsockname()[1]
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
        time.sleep(0.3)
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

    def test_the_newest_value_of_each_address_waits_and_malformed_packets_do_not(self):
        time.sleep(0.3)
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
        time.sleep(0.3)
        rows = Path(self.controls + ".osc").read_text().split("\n")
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


if __name__ == "__main__":
    unittest.main()
