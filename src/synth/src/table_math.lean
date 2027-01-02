/-! Formulas of the wavetables and the additive partials [SYNTH-MODULES-TABLEMATH] [SYNTH-ADVANCED-TABLES]. This file is the
code: the compiler generates the Osprey from it. Tables are built from harmonics, so each level holds exactly the harmonics
it was given; reading between its samples is linear interpolation, with the error the package README gives.
Proofs: src/proofs/synth/exact/TableMath.lean.
Sources: a stiff string's partials are equation (1) of [Fletcher, Blackham and Stratton, JASA 34(6), 1962](https://doi.org/10.1121/1.1918192);
a harmonic is a term of the Fourier series in [Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html);
the classic spectra are his [sawtooth](https://msp.ucsd.edu/techniques/latest/book-html/node189.html) and
[square and triangle](https://msp.ucsd.edu/techniques/latest/book-html/node191.html) series at twice the height.
The fade below half the rate, the count fade, tilt, parity, decay, normalising and the octave control are our own design. -/
namespace synth.TableMath

/-- One term of the Fourier series: a harmonic of a periodic table at `position`, a share of its cycle.
# Examples
```osprey
print "${TableMath::harmonic (0.5, 1.0, 0.0, 0.25)} ${TableMath::harmonic (0.5, 1.0, 0.0, 0.0)}"
```
```output
0.5 0.0
```
-/
def harmonic (amplitude number phase position : Float) : Float :=
  amplitude * Float.sin (6.283185307179586 * (number * position + phase))

/-- The highest whole harmonic below `0.45` of the sample rate at this fundamental.
# Examples
```osprey
print "${TableMath::harmonicLimit (440.0, 48000.0)} ${TableMath::harmonicLimit (0.0, 48000.0)}"
```
```output
49.0 1048576.0
```
-/
def harmonicLimit (frequency sampleRate : Float) : Float :=
  if frequency == 0 then 1048576 else Float.floor (0.45 * sampleRate / Float.abs frequency)

/-- Partial gain near the upper limit: 1 below 0.4 of the rate, 0 from 0.45.
# Examples
```osprey
print "${TableMath::nyquistFade (1000.0, 48000.0)} ${TableMath::nyquistFade (21600.0, 48000.0)}"
```
```output
1.0 0.0
```
-/
def nyquistFade (frequency sampleRate : Float) : Float :=
  if 0.45 <= Float.abs frequency / sampleRate then 0
  else if Float.abs frequency / sampleRate <= 0.4 then 1
  else (0.45 - Float.abs frequency / sampleRate) / 0.05

/-- A fractional partial count: partial `index` (from zero) fades in continuously.
# Examples
```osprey
print "${TableMath::countGain (2.5, 1.0)} ${TableMath::countGain (2.5, 2.0)} ${TableMath::countGain (2.5, 3.0)}"
```
```output
1.0 0.5 0.0
```
-/
def countGain (count index : Float) : Float :=
  if 1 <= count - index then 1 else if count - index <= 0 then 0 else count - index

/-- Equation (1): the ratio of 1-based partial `number` of a stiff string to the fundamental, with an optional stretch exponent.
# Examples
```osprey
print "${TableMath::stiffRatio (2.0, 0.0, 1.0)} ${TableMath::stiffRatio (2.0, 0.1, 1.0)}"
```
```output
2.0 2.3664319132398464
```
-/
def stiffRatio (number inharmonicity stretch : Float) : Float :=
  number ^ stretch * Float.sqrt (1 + inharmonicity * number * number)

/-- Spectral tilt: amplitude `number ^ -slope`.
# Examples
```osprey
print "${TableMath::tilt (2.0, 1.0)} ${TableMath::tilt (4.0, 0.5)}"
```
```output
0.5 0.5
```
-/
def tilt (number slope : Float) : Float := number ^ (-1 * slope)

/-- Odd/even balance: +1 removes even partials, -1 removes odd partials, 0 keeps both.
# Examples
```osprey
print "${TableMath::parity (1.0, 1.0)} ${TableMath::parity (2.0, 1.0)}"
```
```output
1.0 0.0
```
-/
def parity (number balance : Float) : Float :=
  if 0 <= balance then 1 - balance * (0.5 + 0.5 * Float.cos (3.141592653589793 * number))
  else 1 + balance * (1 - (0.5 + 0.5 * Float.cos (3.141592653589793 * number)))

/-- Partial `number` reaches -60 dB after `decay / (1 + damping (number - 1))` seconds.
# Examples
```osprey
print "${TableMath::partialDecay (48000.0, 1.0, 0.0, 1.0, 48000.0)} ${TableMath::partialDecay (48000.0, 1.0, 1.0, 2.0, 48000.0)}"
```
```output
0.001 1e-06
```
-/
def partialDecay (age decay damping number sampleRate : Float) : Float :=
  10 ^ (-3 * age * (1 + damping * (number - 1)) / (decay * sampleRate))

/-- Peak-safe normalisation: divide by the summed gains only when they exceed one.
# Examples
```osprey
print "${TableMath::normalised (0.5, 0.5, 1.0)} ${TableMath::normalised (0.5, 2.0, 1.0)}"
```
```output
0.5 0.25
```
-/
def normalised (sum gains amplitude : Float) : Float :=
  if gains <= 1 then amplitude * sum else amplitude * sum / gains

/-- The spectrum of a sine: its first harmonic alone.
# Examples
```osprey
print "${TableMath::sineAmplitude 1.0} ${TableMath::sineAmplitude 2.0}"
```
```output
1.0 0.0
```
-/
def sineAmplitude (number : Float) : Float := if number == 1 then 1 else 0

/-- The Fourier coefficient of harmonic `number` of a sawtooth falling from 1 to -1.
# Examples
```osprey
print "${TableMath::sawAmplitude 1.0} ${TableMath::sawAmplitude 2.0}"
```
```output
0.6366197723675814 0.3183098861837907
```
-/
def sawAmplitude (number : Float) : Float := 0.6366197723675814 / number

/-- The Fourier coefficient of harmonic `number` of a square wave: exactly zero for an even one.
# Examples
```osprey
print "${TableMath::squareAmplitude 1.0} ${TableMath::squareAmplitude 2.0}"
```
```output
1.2732395447351628 0.0
```
-/
def squareAmplitude (number : Float) : Float :=
  0.6366197723675814 * (1 - Float.cos (3.141592653589793 * number)) / number

/-- The Fourier coefficient of harmonic `number` of a triangle wave, a quarter of a cycle after its peak.
# Examples
```osprey
print "${TableMath::triangleAmplitude 1.0} ${TableMath::triangleAmplitude 3.0}"
```
```output
0.8105694691387022 -0.09006327434874468
```
-/
def triangleAmplitude (number : Float) : Float :=
  0.8105694691387022 * Float.cos (1.5707963267948966 * (number - 1)) / (number * number)

/-- Return the larger input.
# Examples
```osprey
print "${TableMath::larger (0.25, 0.5)}"
```
```output
0.5
```
-/
def larger (one other : Float) : Float := if other < one then one else other

/-- Exponential pitch control: a normalised control maps to ±`octaves` around the base (0.5 = unchanged).
# Examples
```osprey
print "${TableMath::octaveScale (0.0, 1.0)} ${TableMath::octaveScale (0.5, 1.0)} ${TableMath::octaveScale (1.0, 1.0)}"
```
```output
0.5 1.0 2.0
```
-/
def octaveScale (control octaves : Float) : Float := 2 ^ (octaves * (2 * control - 1))

end synth.TableMath
