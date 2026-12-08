"""[SYNTH-RENDER-BLOCK] Judge per-sample (A) and block (B) renders against the EXACT signal.

The reference uses the renderer's own polyBLEP shapes on the exact phase k * f / rate at 40 digits, so it
differs from either render only by floating-point rounding. Prints a markdown table: error RMS, worst error,
SNR, the error spectrum's peak and the spurious floor (largest non-harmonic bin) of reference, A and B.
Usage: analyse.py renders.txt   (lines "A|B <wave> <hertz> <sample>", from scripts/proof/spectral)
"""

import math
import sys

import mpmath as mp
import numpy as np

mp.mp.dps = 40
RATE = 48000
NAMES = {0: "sine", 1: "triangle", 2: "saw", 3: "pulse"}
HALF = mp.mpf("0.5")


def blep(p, s):
    if p < s:
        x = p / s
        return x + x - x * x - 1
    if p > 1 - s:
        x = (p - 1) / s
        return x * x + x + x + 1
    return mp.mpf(0)


def blamp(p, s):
    if p < s:
        return (1 - p / s) ** 3 / 3
    if p > 1 - s:
        return (1 + (p - 1) / s) ** 3 / 3
    return mp.mpf(0)


def frac(x):
    return x - mp.floor(x)


def shape(wave, p, s):
    if wave == 0:
        return mp.sin(2 * mp.pi * p)
    if wave == 1:
        return 1 - 4 * abs(p - HALF) + 4 * s * (blamp(p, s) - blamp(frac(p - HALF), s))
    if wave == 2:
        return 2 * p - 1 - blep(p, s)
    return (1 if p < HALF else -1) + blep(p, s) - blep(frac(p - HALF), s)


def db(x):
    return 20 * math.log10(x) if x > 0 else -math.inf


def rms(e):
    return math.sqrt(float(np.mean(e * e)))


def snr(ref, e):
    return 10 * math.log10(float(np.sum(ref * ref)) / max(float(np.sum(e * e)), 1e-300))


def spectrum(x):
    window = np.blackman(len(x))
    return np.abs(np.fft.rfft(x * window)) / (np.sum(window) / 2)


def spurious(x, hertz):
    """The largest bin more than 4 bins from every harmonic of `hertz`, in dB."""
    bins = np.arange(len(x) // 2 + 1)
    f0 = hertz * len(x) / RATE
    harmonic = np.zeros_like(bins, dtype=bool)
    for h in range(1, int(RATE / 2 / hertz) + 1):
        harmonic |= np.abs(bins - h * f0) <= 4
    return db(float(np.max(spectrum(x)[~harmonic & (bins > 4)])))


def read(path):
    runs = {}
    with open(path, encoding="utf-8") as lines:
        for line in lines:
            t = line.split()
            if len(t) == 4 and t[0] in ("A", "B"):
                runs.setdefault((t[0], float(t[1]), t[2]), []).append(float(t[3]))
    return runs


def row(wave, hertz, a, b):
    n = min(len(a), len(b))
    step = mp.mpf(hertz) / RATE
    ref = np.array([float(shape(int(wave), frac(k * step), step)) for k in range(n)])
    ea, eb = np.array(a[:n]) - ref, np.array(b[:n]) - ref
    f = float(hertz)
    cells = [
        NAMES[int(wave)],
        hertz,
        f"{db(rms(ea)):.1f}",
        f"{db(rms(eb)):.1f}",
        f"{np.max(np.abs(ea)):.2e}",
        f"{np.max(np.abs(eb)):.2e}",
        f"{snr(ref, ea):.1f}",
        f"{snr(ref, eb):.1f}",
        f"{db(float(np.max(spectrum(ea)))):.1f}",
        f"{db(float(np.max(spectrum(eb)))):.1f}",
        f"{spurious(ref, f):.1f} / {spurious(np.array(a[:n]), f):.1f} / {spurious(np.array(b[:n]), f):.1f}",
    ]
    return "| " + " | ".join(cells) + " |"


def main():
    runs = read(sys.argv[1])
    print(
        "| wave | Hz | A err RMS dBFS | B err RMS dBFS | A max | B max | A SNR dB | B SNR dB"
        " | A err peak bin dB | B err peak bin dB | spur floor ref / A / B dB |"
    )
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for (path, wave, hertz), a in sorted(runs.items()):
        if path == "A":
            print(row(wave, hertz, a, runs[("B", wave, hertz)]))


main()
