"""[DAW-OSC-PEERS] OSC between Perception Studio and other apps while a song plays, until Osprey has UDP (osprey#461).

  osc_bridge.py <controls>

In: UDP on this machine only (NOTES_OSC_PORT, 9000 unset). The newest message for every address waits in <controls>.osc
for Studio, which checks it as it checks any edit; nothing here changes the song. What stops OSC from working waits there
too, after a "!", and Studio says it.
Out: with NOTES_OSC_TO=host:port, every note and control move the AI notes modules play, as a bundle sent before it is
due and stamped with the time it sounds: /track/<n>/note pitch velocity seconds, /track/<n>/instrument/<control> value.
"""

import glob
import os
import re
import socket
import struct
import sys
import time

RATE = 48000
LEAD = 0.25
ADDRESSES = 256
EPOCH = 2208988800  # NTP counts from 1900.
DEEPEST = 4


def padded(raw):
    return raw + b"\0" * (4 - len(raw) % 4)


def message(address, *values):
    kinds = "," + "".join("i" if isinstance(v, int) else "f" for v in values)
    return (
        padded(address.encode())
        + padded(kinds.encode())
        + b"".join(struct.pack(">i" if isinstance(v, int) else ">f", v) for v in values)
    )


def bundle(at, item):
    whole = int(at)
    return (
        b"#bundle\0"
        + struct.pack(">II", whole + EPOCH, int((at - whole) * 2**32))
        + struct.pack(">i", len(item))
        + item
    )


def opened(packet, depth=0):
    """A packet's messages, bundles opened in place; a malformed bundle, or one more than a few deep, gives none."""
    if not packet.startswith(b"#bundle\0"):
        return [packet] if packet.startswith(b"/") and len(packet) % 4 == 0 else []
    if depth == DEEPEST:
        return []
    found, at = [], 16
    while at + 4 <= len(packet):
        size = struct.unpack(">i", packet[at : at + 4])[0]
        if size <= 0 or at + 4 + size > len(packet):
            return []
        found += opened(packet[at + 4 : at + 4 + size], depth + 1)
        at += 4 + size
    return found


def whole_write(path, text):
    with open(path + ".new", "w", encoding="ascii") as file:
        file.write(text)
    os.replace(path + ".new", path)


def text(path):
    try:
        with open(path, encoding="utf-8") as file:
            return file.read()
    except OSError:
        return ""


def clocked(path):
    """What the renderer's clock says and when it was written, so reading it late moves nothing."""
    try:
        with open(path, encoding="ascii") as file:
            return file.read().strip(), os.fstat(file.fileno()).st_mtime
    except OSError:
        return "", 0.0


class Inbox:
    way = "input"

    def __init__(self, controls):
        self.path, self.serial, self.waiting = controls + ".osc", 0, {}
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.socket.setblocking(False)
        self.socket.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 20)
        port = os.environ.get("NOTES_OSC_PORT") or "9000"
        try:
            self.socket.bind(("127.0.0.1", int(port)))
            whole_write(self.path, ".")
        except (OSError, OverflowError, ValueError) as why:
            self.trouble(f"OSC input is off, port {port}: {why}")

    def trouble(self, words):
        self.serial += 1
        plain = " ".join(words.encode("ascii", "replace").decode().split())
        self.waiting[words] = (self.serial, f"!{plain}")
        self.write()

    def write(self):
        rows = [f"{serial} {row}" for serial, row in sorted(self.waiting.values())]
        whole_write(self.path, "\n".join([*rows, "."]))

    def read(self):
        before = self.serial
        for _ in range(1024):
            try:
                packet = self.socket.recv(65507)
            except OSError:
                break
            for one in opened(packet):
                address = one[: one.find(b"\0")]
                if address in self.waiting or len(self.waiting) < ADDRESSES:
                    self.serial += 1
                    self.waiting[address] = (self.serial, " ".join(map(str, one)))
        if self.serial != before:
            self.write()


def located(peer):
    """The IPv4 address of host:port, or why there is none."""
    host, _, port = peer.rpartition(":")
    if not host or not port.isdigit() or not 0 < int(port) < 65536:
        raise ValueError("it must be host:port")
    return socket.getaddrinfo(host, int(port), socket.AF_INET)[0][4]


class Outbox:
    way = "output"

    def __init__(self, controls, peer):
        self.controls, self.peer, self.sent, self.began, self.clock = (
            controls,
            located(peer),
            {},
            None,
            -1,
        )
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

    def read(self):
        clock, written = clocked(self.controls + ".at")
        # Until the first block has played the clock reads 0, however long the start takes.
        if not clock.isdigit() or clock == "0":
            return
        frame = int(clock)
        if frame != self.clock:
            # The renderer's clock steps a block at a time, so the earliest start it implies is the truest one.
            start = written - frame / RATE
            self.began = (
                start
                if self.began is None or frame < self.clock
                else min(self.began, start)
            )
            self.clock = frame
        for path in glob.glob(glob.escape(self.controls) + ".notes.*"):
            track = path.rpartition(".")[2]
            if track.isdigit():
                self.track(int(track), text(path))

    def track(self, track, plan):
        lines = plan.split("\n")
        if lines[-1] != ".":
            return
        now, last = time.time(), self.sent.get(track, -1)
        for line in lines[1:-1]:
            due = int(line.split(" ")[1])
            at = self.began + due / RATE
            if last < due and at - now <= LEAD:
                self.sent[track] = max(self.sent.get(track, -1), due)
                if at >= now - LEAD:
                    self.socket.sendto(
                        bundle(at, self.packed(track + 1, line.split(" "))), self.peer
                    )

    @staticmethod
    def packed(track, row):
        if row[0] == "n":
            return message(
                f"/track/{track}/note", int(row[3]), float(row[4]), int(row[2]) / RATE
            )
        return message(
            f"/track/{track}/instrument/{re.sub(r'[^a-z0-9-]', '-', row[2])}",
            float(row[3]),
        )


def main(controls):
    peer = os.environ.get("NOTES_OSC_TO", "")
    inbox = Inbox(controls)
    boxes = [inbox]
    try:
        boxes += [Outbox(controls, peer)] if peer else []
    except (OSError, ValueError) as why:
        inbox.trouble(f"OSC output is off, NOTES_OSC_TO {peer}: {why}")
    parent = os.getppid()
    while text(controls + ".at").strip() != "-1" and os.getppid() == parent:
        for box in list(boxes):
            try:
                box.read()
            except OSError as why:
                boxes.remove(box)
                inbox.trouble(f"OSC {box.way} stopped: {why}")
        time.sleep(0.01)


if __name__ == "__main__":
    main(sys.argv[1])
