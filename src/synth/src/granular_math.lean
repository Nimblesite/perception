/-! Granular synthesis mathematics: uniform draws, clipped parameter spreads, the attack-sustain-release share of a grain, bounded gaps
    between onsets and the windows of four overlapping grains [SYNTH-MODULES-GRANULARMATH] [SYNTH-DSP-PROOFS-GENERATED]. This file is
    the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/GranularMath.lean.
Sources: [Park and Miller, CACM 31(10), 1988](https://doi.org/10.1145/63039.63042) (`uniformDraw`);
[Truax, CMJ 12(2), 1988](https://doi.org/10.2307/3679938) (`clippedLow`, `clippedHigh`, `capGap`);
[Harris, Proc. IEEE 66(1), eq. (27a), 1978](https://doi.org/10.1109/PROC.1978.10837) (`grainWindowGain`, `grainComplementGain`).
The sustain share and the limits of the gap between onsets are our own design. -/
namespace synth.GranularMath

/-- Uniform draw in `[low, high]` from a Park-Miller state `seed` in `[1, 2147483646]`.
# Examples
```osprey
print "${GranularMath::uniformDraw (0.0, 10.0, 1073741824.0)}"
```
```output
5.0
```
-/
def uniformDraw (low high seed : Float) : Float :=
  low + (high - low) * ((seed - 1) / 2147483646)

/-- Lower endpoint of a symmetric spread around `center`, clipped at `low`.
# Examples
```osprey
print "${GranularMath::clippedLow (0.1, 0.2, 0.0)} ${GranularMath::clippedLow (0.5, 0.2, 0.0)}"
```
```output
0.0 0.3
```
-/
def clippedLow (center width low : Float) : Float := max low (center - width)

/-- Upper endpoint of a symmetric spread around `center`, clipped at `high`.
# Examples
```osprey
print "${GranularMath::clippedHigh (0.9, 0.2, 1.0)} ${GranularMath::clippedHigh (0.5, 0.25, 1.0)}"
```
```output
1.0 0.75
```
-/
def clippedHigh (center width high : Float) : Float := min high (center + width)

/-- Sustain fraction remaining after `attack` and `release` in an ASR grain window.
# Examples
```osprey
print "${GranularMath::asrSustain (0.25, 0.25)}"
```
```output
0.5
```
-/
def asrSustain (attack release : Float) : Float :=
  1 - attack - release

/-- Censor a raw inter-onset gap into `[1, maximum]`.
# Examples
```osprey
print "${GranularMath::capGap (0.0, 400.0)} ${GranularMath::capGap (900.0, 400.0)}"
```
```output
1.0 400.0
```
-/
def capGap (raw maximum : Float) : Float := min maximum (max 1 raw)

/-- Half-scaled Hann window `0.25 - 0.25 cos(2pi phase) = 0.5 sin^2(pi phase)` for the first half of a 4-grain overlap-add cycle.
# Examples
```osprey
print "${GranularMath::grainWindowGain 0.0} ${GranularMath::grainWindowGain 0.5}"
```
```output
0.0 0.5
```
-/
def grainWindowGain (phase : Float) : Float :=
  0.25 - 0.25 * Float.cos (6.283185307179586 * phase)

/-- Complementary half-scaled Hann window `0.25 + 0.25 cos(2pi phase) = 0.5 cos^2(pi phase)` half a cycle later.
# Examples
```osprey
print "${GranularMath::grainComplementGain 0.0} ${GranularMath::grainComplementGain 0.5}"
```
```output
0.5 0.0
```
-/
def grainComplementGain (phase : Float) : Float :=
  0.25 + 0.25 * Float.cos (6.283185307179586 * phase)

end synth.GranularMath
