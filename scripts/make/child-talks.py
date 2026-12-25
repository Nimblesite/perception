"""[PROMPT-CHILD] Runs the shell text Studio keeps its long-lived children with, as the app's host runs it: in a process group
of its own, over only when both output pipes close. Reads the text from the Osprey sources, so what is tested is what ships."""

import os
import re
import select
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

SOURCES = Path(__file__).resolve().parents[2] / "src/studio/src"
PATIENCE = 5.0


def literal(file, name, known):
    """The Osprey string `name` is bound to, with the bindings in `known` put in."""
    text = (SOURCES / file).read_text(encoding="utf-8")
    found = re.search(
        rf'^\s*(?:export )?{name} = "((?:[^"\\]|\\.)*)"$', text, re.MULTILINE
    )
    if found is None:
        sys.exit(f"{file} binds no string {name}")
    body = re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m[1], m[1]), found[1])
    for key, value in known.items():
        body = body.replace(f"${{{key}}}", value)
    return body


FEEDING = literal("child_talk.ospml", "feeding", {})
SPEAKING = literal("child_talk.ospml", "speaking", {"feeding": FEEDING})
BRIDGE = literal("child_talk.ospml", "bridge", {"feeding": FEEDING})
DIAL = literal("agent_wire.ospml", "command", {"messageLimit": "8388608"})


def talk(folder, command, *arguments):
    folder.mkdir()
    (folder / "heard").touch()
    line = [
        "/bin/sh",
        "-c",
        SPEAKING + command,
        "perception",
        str(folder),
        *map(str, arguments),
    ]
    return subprocess.Popen(
        line, stdin=subprocess.DEVNULL, stdout=-1, stderr=-1, start_new_session=True
    )


def say(folder, number, text):
    (folder / str(number)).write_text(text, encoding="utf-8")
    (folder / f"{number}.ready").touch()


def ended(child):
    """Status and errors once the host would hear of the end; a child that keeps the pipes open fails here."""
    try:
        _, errors = child.communicate(timeout=PATIENCE)
    except subprocess.TimeoutExpired:
        os.killpg(child.pid, signal.SIGKILL)
        sys.exit("the host is never told that the child ended")
    return child.returncode, errors.decode()


def until(check, what):
    end = time.monotonic() + PATIENCE
    while not check():
        if time.monotonic() > end:
            sys.exit(f"never happened: {what}")
        time.sleep(0.02)


def key_file(room):
    echo = room / "wire"
    echo.write_text(
        '#!/bin/sh\nprintf "%s\\n" "$*" "$WEBSOCAT_BASIC_AUTH"\ncat\n', encoding="utf-8"
    )
    echo.chmod(0o755)
    status, errors = ended(
        talk(room / "missing", DIAL, echo, "ws://127.0.0.1:1/", room / "no key", "")
    )
    assert (
        status == 1
        and errors.strip() == f"Could not read the key file {room / 'no key'}."
    ), (status, errors)
    (room / "key").write_text("secret\n", encoding="utf-8")
    for name, header, shown in (
        ("plain", "", "\nsecret\n"),
        ("named", "X-Key:", "-H=X-Key: secret"),
    ):
        child = talk(room / name, DIAL, echo, "ws://127.0.0.1:1/", room / "key", header)
        say(room / name, 1, "hello\n")
        heard = room / name / "heard"
        until(
            lambda heard=heard: "hello" in heard.read_text(encoding="utf-8"),
            "the agent hears what is said",
        )
        assert shown in heard.read_text(encoding="utf-8"), heard.read_text(
            encoding="utf-8"
        )
        for file in (room / name).iterdir():
            file.unlink()
        (room / name).rmdir()
        ended(child)


def failing(room):
    for name, command, wanted in (
        ("status", "exit 7", 7),
        ("absent", '"$d/none" < "$d/say"', 127),
        ("fine", "true", 0),
    ):
        assert ended(talk(room / name, command))[0] == wanted, name


def server(door):
    line = ["/bin/sh", "-c", BRIDGE, "perception", str(door)]
    return subprocess.Popen(
        line, stdin=-1, stdout=-1, stderr=-1, text=True, start_new_session=True
    )


def asked(door, bridge, line):
    """The lane the line was passed on by."""
    bridge.stdin.write(line + "\n")
    bridge.stdin.flush()

    def lines():
        return (door / "heard").read_text(encoding="utf-8").splitlines()

    until(
        lambda: any(one.endswith(" " + line) for one in lines()), f"Studio hears {line}"
    )
    return next(one for one in lines() if one.endswith(" " + line)).split(" ", 1)[0]


def told(bridge):
    ready, _, _ = select.select([bridge.stdout], [], [], PATIENCE)
    return bridge.stdout.readline() if ready else "nothing"


def servers(room):
    door = room / "door"
    door.mkdir()
    (door / "heard").touch()
    first = server(door)
    # Backslashes, runs of spaces and edges of a line reach Studio as they were said.
    lane = asked(door, first, r'{"id":1, "a":"C:\\new\tb"  }  ')
    say(door / lane, 1, "one\n")
    assert told(first) == "one\n"
    second = server(door)
    other = asked(door, second, '{"id":1}')
    assert other != lane
    say(door / other, 1, "two\n")
    say(door / lane, 2, "three\n")
    assert (told(second), told(first)) == ("two\n", "three\n")
    first.stdin.close()
    assert first.wait(PATIENCE) == 0
    third = server(door)
    say(door / asked(door, third, '{"id":9}'), 1, "four\n")
    assert told(third) == "four\n"
    # A server deletes each message just after passing it on; `rm` fails on a file that goes while it looks.
    until(
        lambda: not list(door.glob("*/[0-9]*")), "the servers clear what they passed on"
    )
    subprocess.run(["rm", "-r", str(door)], check=True)
    for bridge in (second, third):
        bridge.wait(PATIENCE)


with tempfile.TemporaryDirectory() as place:
    for journey in (key_file, failing, servers):
        spot = Path(place) / journey.__name__
        spot.mkdir()
        journey(spot)
        print(f"ok: {journey.__name__}")
