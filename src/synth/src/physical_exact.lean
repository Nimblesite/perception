/-! Physical modelling formulas: the 60 dB decay, a string loop's tuning, the bow's friction on a string, a struck
    string's comb, a repeating exciter and the 2-D wave equation [SYNTH-MODULES-PHYSICALEXACT] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/PhysicalExact.lean.
Sources: [Jot and Chaigne, AES 90, paper 3030, 1991](https://aes2.org/publications/elibrary-page/?id=5663) (`decayGain`);
[Jaffe and Smith, CMJ 7(2), 1983](https://doi.org/10.2307/3680063) (`loopDelay`);
[McIntyre, Schumacher and Woodhouse, JASA 74(5), 1983](https://doi.org/10.1121/1.390157) (`bowDelta`, `bowInject`);
[Smith, Digital Waveguide Bowed-String](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html) (`bowDelta`, `bowInject`);
[Smith, Pick-Position Comb Filter](https://www.dsprelated.com/freebooks/pasp/Pick_Position_Comb_Filter.html) (`strikeDelay`);
[Courant, Friedrichs and Lewy, Math. Annalen 100, 1928](https://doi.org/10.1007/BF01448839) (`meshUpdate`);
[Bilbao, Numerical Sound Synthesis](https://www2.ph.ed.ac.uk/~sbilbao/nss.html) (`meshUpdate`).
`repeatAge` is our own design. -/
namespace synth.PhysicalExact

/-- Gain over `step` samples of a sound that falls 60 dB in `decay` seconds.
# Examples
```osprey
print "${PhysicalExact::decayGain (1.0, 0.0, 48000.0)}"
```
```output
1.0
```
-/
def decayGain (decay step sampleRate : Float) : Float := 10 ^ (-3 * step / (decay * sampleRate))

/-- Delay-line length that tunes a string loop: one period, less the loss filter's delay and the low-frequency delay of
the dispersion all-pass `(a + z⁻¹) / (1 + a z⁻¹)`.
# Examples
```osprey
print "${PhysicalExact::loopDelay (100.0, 48000.0, 0.5, 0.5)}"
```
```output
479.1666666666667
```
-/
def loopDelay (frequency sampleRate lossDelay allpassCoeff : Float) : Float :=
  sampleRate / frequency - lossDelay - (1 - allpassCoeff) / (1 + allpassCoeff)

/-- Relative velocity `velocity - (bridgeRefl + nutRefl)` across a bowed-string friction junction.
# Examples
```osprey
print "${PhysicalExact::bowDelta (1.0, 0.25, 0.25)}"
```
```output
0.5
```
-/
def bowDelta (velocity bridgeRefl nutRefl : Float) : Float :=
  velocity - (bridgeRefl + nutRefl)

/-- Wave leaving a bowed-string junction: incoming reflection plus friction-scaled relative velocity.
# Examples
```osprey
print "${PhysicalExact::bowInject (0.25, 0.5, 0.5)}"
```
```output
0.5
```
-/
def bowInject (reflection delta friction : Float) : Float :=
  reflection + delta * friction

/-- Pick-position comb delay in samples `position * sampleRate / frequency`.
# Examples
```osprey
print "${PhysicalExact::strikeDelay (0.5, 48000.0, 12000.0)}"
```
```output
2.0
```
-/
def strikeDelay (position sampleRate frequency : Float) : Float :=
  position * sampleRate / frequency

/-- Next sample age of a repeating exciter with exact period `interval`: wraps to `0` at `interval`.
# Examples
```osprey
print "${PhysicalExact::repeatAge (2.0, 4.0)} ${PhysicalExact::repeatAge (3.0, 4.0)}"
```
```output
3.0 0.0
```
-/
def repeatAge (age interval : Float) : Float :=
  if age + 1 >= interval then 0 else age + 1

/-- Explicit 5-point damped 2-D wave-equation update `(2u - (1 - sigma)uPrev + lambda^2 laplacian) / (1 + sigma)`.
# Examples
```osprey
print "${PhysicalExact::meshUpdate (0.5, 0.25, 0.5, 0.5, 0.0)}"
```
```output
0.875
```
-/
def meshUpdate (current previous laplacian courant damping : Float) : Float :=
  (2 * current - (1 - damping) * previous + courant * courant * laplacian) / (1 + damping)

end synth.PhysicalExact
