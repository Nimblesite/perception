#!/usr/bin/env python3
"""[SYNTH-HOST-VST] Reproducible bounded SDK/worker build; never installs plug-ins."""

import argparse
import pathlib
import subprocess
import struct
import math
import json
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[4]
SDK = ROOT / "target/vst3sdk"
BUILD = ROOT / "target/vst-worker"
REVISION = "3cdf9ca5d1f5b1b21e0a86832aa4abe55607bd96"
SOURCE = "https://github.com/steinbergmedia/vst3sdk.git"


def run(*args, timeout=180):
    subprocess.run(args, cwd=ROOT, check=True, timeout=timeout)


def sdk():
    SDK.parent.mkdir(parents=True, exist_ok=True)
    if not SDK.exists():
        run("git", "clone", "--filter=blob:none", "--no-checkout", SOURCE, str(SDK))
        run("git", "-C", str(SDK), "checkout", "--detach", REVISION)
    actual = subprocess.check_output(
        ["git", "-C", str(SDK), "rev-parse", "HEAD"], text=True, timeout=10
    ).strip()
    if actual != REVISION:
        raise RuntimeError(
            f"SDK revision mismatch: expected {REVISION}, found {actual}"
        )
    dirty = subprocess.check_output(
        ["git", "-C", str(SDK), "status", "--porcelain", "--untracked-files=no"],
        text=True,
        timeout=10,
    )
    if dirty.strip():
        raise RuntimeError("Pinned SDK checkout has modified tracked files")
    run(
        "git",
        "-C",
        str(SDK),
        "submodule",
        "update",
        "--init",
        "--depth",
        "1",
        "base",
        "cmake",
        "pluginterfaces",
        "public.sdk",
    )


def packet(frames, inputs=(), events=(), parameters=()):
    return (
        struct.pack("<III", frames, len(events), len(parameters))
        + b"".join(struct.pack("<IIIIIf", *event) for event in events)
        + b"".join(struct.pack("<IId", *parameter) for parameter in parameters)
        + struct.pack(f"<{len(inputs)}f", *inputs)
    )


def streamed(bundle, identifier, payload, valid=True, mode="stream"):
    if mode == "stream-text":
        payload = payload.hex().encode()
    result = subprocess.run(
        [str(BUILD / "osprey-vst-worker"), mode, str(bundle), identifier],
        input=payload,
        capture_output=True,
        timeout=15,
    )
    if not valid:
        assert result.returncode != 0 and b"vst.failure" in result.stderr, result
        return []
    assert result.returncode == 0, result.stderr.decode(errors="replace")
    output = (
        bytes.fromhex(result.stdout.decode())
        if mode == "stream-text"
        else result.stdout
    )
    return decoded_audio(output)


def decoded_audio(output):
    magic, inputs, outputs, notes = struct.unpack_from("<4sIII", output)
    assert magic == b"OSV1" and outputs == 2 and inputs <= 2 and notes <= 1
    position, blocks = 16, []
    while position < len(output):
        frames, latency = struct.unpack_from("<II", output, position)
        assert 0 < frames <= 256 and latency < 480000
        position += 8
        values = struct.unpack_from(f"<{frames * outputs}f", output, position)
        assert all(math.isfinite(value) and abs(value) <= 1000000 for value in values)
        blocks.append(values)
        position += frames * outputs * 4
    assert position == len(output)
    return blocks


def session_audio(bundle, identifier, packets):
    """Each response must arrive before stdin closes; one plug-in owns every transaction."""
    with (
        subprocess.Popen(
            [
                str(BUILD / "osprey-vst-worker"),
                "stream-session",
                str(bundle),
                identifier,
            ],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        ) as child,
        ThreadPoolExecutor(max_workers=1) as reader,
    ):
        try:
            blocks = []
            for payload in packets:
                child.stdin.write(payload.hex().encode() + b"\n")
                child.stdin.flush()
                response = reader.submit(
                    child.stdout.readline, 4 * 1024 * 1024 + 1
                ).result(timeout=5)
                assert response.endswith(b"\n") and len(response) <= 4 * 1024 * 1024, (
                    "Incomplete or excessive session response"
                )
                blocks.extend(decoded_audio(bytes.fromhex(response.decode())))
            child.stdin.close()
            assert child.wait(timeout=5) == 0, child.stderr.read().decode(
                errors="replace"
            )
            return blocks
        finally:
            if child.poll() is None:
                child.kill()
                child.wait(timeout=5)


def stream_tests():
    effect = BUILD / "VST3/Release/adelay.vst3"
    instrument = BUILD / "VST3/Release/mda-vst3.vst3"
    delay_id, synth_id = (
        "0CDBB66985D548A9BFD8371909D24BB3",
        "5653544D44416A6D6461206A78313000",
    )
    inspected = subprocess.run(
        [str(BUILD / "osprey-vst-worker"), "describe", str(effect), delay_id],
        capture_output=True,
        text=True,
        timeout=15,
        check=True,
    )
    descriptor = json.loads(inspected.stdout)
    assert (
        descriptor["id"] == delay_id
        and descriptor["inputs"] == 2
        and descriptor["outputs"] == 2
    )
    assert descriptor["notes"] is False and descriptor["name"] == "ADelay"
    delay = next(p for p in descriptor["parameters"] if p["id"] == 100)
    assert (
        delay["name"] == "Delay"
        and delay["initial"] == 1.0
        and delay["automatable"] is True
    )
    # ADelay documents a one-sample minimum; impulses cross the block boundary.
    samples = [0.25, -0.125] + [0.0] * 508 + [0.5, -0.25]
    audio = streamed(
        effect,
        delay_id,
        packet(256, samples, parameters=[(100, 0, 0.0)]) + packet(128, [0.0] * 256),
    )
    assert len(audio) == 2 and list(audio[0]) == [0.0, 0.0] + samples[:-2]
    assert list(audio[1]) == [0.5, -0.25] + [0.0] * 254
    text_audio = streamed(
        effect,
        delay_id,
        packet(256, samples, parameters=[(100, 0, 0.0)]) + packet(128, [0.0] * 256),
        mode="stream-text",
    )
    assert text_audio == audio
    assert (
        session_audio(
            effect,
            delay_id,
            [
                packet(256, samples, parameters=[(100, 0, 0.0)]),
                packet(128, [0.0] * 256),
            ],
        )
        == audio
    )
    dense_parameters = [(100, 0, 0.0)] * 1024
    assert (
        len(
            streamed(
                effect, delay_id, packet(256, [0.0] * 512, parameters=dense_parameters)
            )
        )
        == 1
    )
    streamed(
        effect,
        delay_id,
        packet(256, [0.0] * 512, parameters=dense_parameters + [(100, 0, 0.0)]),
        False,
    )
    streamed(instrument, synth_id, packet(256) * 129, False, "stream-text")
    # One instance retains the held note through many blocks, then receives its note-off.
    note = (1, 17, 60, 0, 42, 0.8)
    release = (2, 0, 60, 0, 42, 0.0)
    payload = (
        packet(256, events=[note], parameters=[(18, 0, 0.0)])
        + packet(256) * 20
        + packet(256, events=[release])
        + packet(256) * 100
    )
    voice = streamed(instrument, synth_id, payload)
    assert len(voice) == 122 and max(map(abs, voice[10])) > 0.001
    assert not any(voice[0][:34]) and max(map(abs, voice[-1])) == 0
    held = streamed(
        instrument,
        synth_id,
        packet(256, events=[note], parameters=[(18, 0, 0.0)]) + packet(256) * 121,
    )
    assert max(map(abs, held[-1])) > 0.001
    transactions = (
        [packet(256, events=[note], parameters=[(18, 0, 0.0)])]
        + [packet(256)] * 20
        + [packet(256, events=[release])]
        + [packet(256)] * 140
    )
    continued = session_audio(instrument, synth_id, transactions)
    assert continued == streamed(instrument, synth_id, b"".join(transactions))
    for invalid in (
        b"\n",
        b"0\n",
        b"GG\n",
        packet(256).hex().encode(),
        b"00" * (1024 * 1024 + 1) + b"\n",
    ):
        result = subprocess.run(
            [
                str(BUILD / "osprey-vst-worker"),
                "stream-session",
                str(instrument),
                synth_id,
            ],
            input=invalid,
            capture_output=True,
            timeout=15,
        )
        assert (
            result.returncode != 0
            and b"vst.failure" in result.stderr
            and not result.stdout
        )
    assert max(map(abs, continued[10])) > 0.001 and max(map(abs, continued[-1])) == 0
    chord = [(1, 0, 48 + i % 24, 0, i, 0.5) for i in range(128)]
    assert len(streamed(instrument, synth_id, packet(256, events=chord))) == 1
    for invalid in (
        packet(0),
        packet(257),
        b"short",
        packet(256, events=[(1, 256, 60, 0, 42, 0.8)]),
        packet(256, events=[(1, 0, 128, 0, 42, 0.8)]),
        packet(256, parameters=[(0, 0, float("nan"))]),
        packet(256, events=chord + [note]),
        packet(256, events=[note, (2, 0, 60, 0, 42, 0.0)]),
        packet(256, parameters=[(18, 20, 0.5), (18, 0, 0.5)]),
        packet(256, parameters=[(999999, 0, 0.5)]),
    ):
        streamed(instrument, synth_id, invalid, False)
    streamed(effect, delay_id, packet(256, [float("nan")] + [0.0] * 511), False)
    print(
        "Persistent VST audio, note lifecycle, automation and malformed-frame journeys passed"
    )


def device_tests():
    """Exercise the actual output queue and reject malformed PCM before enqueueing."""

    def wave(frames, channels=2, sample=0.01):
        audio = struct.pack(f"<{frames * channels}f", *([sample] * frames * channels))
        return (
            b"RIFF"
            + struct.pack("<I", 50 + len(audio))
            + b"WAVEfmt "
            + struct.pack(
                "<IHHIIHHH",
                18,
                3,
                channels,
                48000,
                48000 * channels * 4,
                channels * 4,
                32,
                0,
            )
            + b"fact"
            + struct.pack("<II", 4, frames)
            + b"data"
            + struct.pack("<I", len(audio))
            + audio
        )

    with (
        subprocess.Popen(
            [str(BUILD / "osprey-vst-worker"), "audio-device"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        ) as child,
        ThreadPoolExecutor(max_workers=1) as reader,
    ):

        def exchange(command):
            child.stdin.write(command + b"\n")
            child.stdin.flush()
            return json.loads(
                reader.submit(child.stdout.readline, 4096).result(timeout=5)
            )

        try:
            for index, payload in enumerate([wave(2048), wave(2048), wave(2048)]):
                receipt = exchange(payload.hex().encode())
                assert (
                    receipt["status"] == 0
                    and receipt["acceptedFrames"] == (index + 1) * 2048
                ), receipt
                assert receipt["queuedFrames"] <= 6144 and receipt["channels"] == 2, (
                    receipt
                )
            deadline = time.monotonic() + 3
            receipt = exchange(b"!status")
            while receipt["emptyCallbacks"] == 0 and time.monotonic() < deadline:
                time.sleep(0.01)
                receipt = exchange(b"!status")
            assert receipt["emptyCallbacks"] > 0 and receipt["queuedFrames"] == 0, (
                receipt
            )
            receipt = exchange(wave(256).hex().encode())
            assert receipt["acceptedFrames"] == 6400, receipt
            receipt = exchange(b"!drain")
            assert receipt["returnedFrames"] == 6400 and receipt["queuedFrames"] == 0, (
                receipt
            )
            assert receipt["running"] is False, receipt
        finally:
            child.kill()
            child.wait(timeout=5)
        assert b"audio.queue_empty" in child.stderr.read(), (
            "Queue starvation needs a structured backend diagnostic"
        )
    for payload in [
        b"short",
        wave(1, sample=float("nan")),
        wave(1, sample=float("inf")),
        wave(1, sample=1.01),
        wave(0),
        wave(8193),
        wave(1, 3),
        wave(1) + b"trailing",
    ]:
        result = subprocess.run(
            [str(BUILD / "osprey-vst-worker"), "audio-device"],
            input=payload.hex().encode() + b"\n",
            capture_output=True,
            timeout=5,
        )
        assert (
            result.returncode != 0
            and b"audio.failure" in result.stderr
            and not result.stdout
        ), result
    print(
        "Actual audio queue: ordered buffers, drain, diagnostics and malformed PCM rejection passed"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--device-test", action="store_true")
    parser.add_argument("--test", action="store_true")
    parser.add_argument("--live-latency", action="store_true")
    parser.add_argument("--stream-test", action="store_true")
    args = parser.parse_args()
    if args.device_test:
        device_tests()
        return
    if args.stream_test:
        stream_tests()
        return
    sdk()
    run(
        "cmake",
        "-S",
        str(pathlib.Path(__file__).parent),
        "-B",
        str(BUILD),
        f"-DVST3_SDK={SDK}",
        "-DCMAKE_BUILD_TYPE=Release",
    )
    targets = (
        ["osprey-vst-worker", "adelay", "mda-vst3"]
        if args.test or args.live_latency
        else ["osprey-vst-worker"]
    )
    run(
        "cmake",
        "--build",
        str(BUILD),
        "--parallel",
        "4",
        "--target",
        *targets,
        timeout=600,
    )
    if args.test or args.live_latency:
        # [DAW-TRANSPORT-LIVE-LATENCY] The 20 ms live-latency journey is deferred work, out of CI: run it with --live-latency.
        label = ("-L" if args.live_latency else "-LE", "live-latency")
        run(
            "ctest",
            "--test-dir",
            str(BUILD),
            "--output-on-failure",
            *label,
            timeout=120,
        )


if __name__ == "__main__":
    main()
