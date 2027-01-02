/-! Core engine DSP and block-rendering mathematics: degree-10 Maclaurin cosine polynomial and Lagrange remainder bound,
    closed-form oscillator phase ramp, fractional delay tap and waveguide/bow/wavetable
    block-kernel formulas, block-split meter accumulation, shaper/tail
    timings, stereo downmix, resampling playback step and 8-bit PCM normalization
    [SYNTH-MODULES-ENGINEMATH] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/EngineMath.lean.
Sources: [NIST DLMF §4.19, eq. (4.19.2)](https://dlmf.nist.gov/4.19) (`cosPoly10`, `cosPoly10TailBound`);
[Puckette, Periodic Signals](https://msp.ucsd.edu/techniques/latest/book-html/node14.html) (`rampPhase`);
[Puckette, The Wavetable Oscillator](https://msp.ucsd.edu/techniques/latest/book-html/node27.html) (`tableReadPos`, `tableLerpScaled`);
[Smith, PASP, Digital Waveguide Bowed-String](https://www.dsprelated.com/freebooks/pasp/Digital_Waveguide_Bowed_String.html) (`bowSectionDelay`);
[RIFF/WAVE specification](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html) (`pcmNorm8`).
The shaper latency sum, meter splitting and playback-rate scaling are our own design. -/
namespace synth.EngineMath

/-- Degree-10 Maclaurin polynomial for `cos(x)` on `[0, pi/2]` (NIST DLMF eq. 4.19.2).
# Examples
```osprey
print "${EngineMath::cosPoly10 0.0}"
```
```output
1.0
```
-/
def cosPoly10 (x : Float) : Float :=
  let x2 := x * x
  1 + x2 * (-0.5 + x2 * (1 / 24 + x2 * (-1 / 720 + x2 * (1 / 40320 - x2 * (1 / 3628800)))))

/-- Alternating-series Lagrange remainder bound `x^12 / 12!` for `cosPoly10` (below `6e-7` on `[0, pi/2]`).
# Examples
```osprey
print "${EngineMath::cosPoly10TailBound 0.0}"
```
```output
0.0
```
-/
def cosPoly10TailBound (x : Float) : Float :=
  let x2 := x * x
  let x4 := x2 * x2
  let x6 := x4 * x2
  x6 * x6 / 479001600

/-- Closed-form oscillator/LFO phase ramp `anchor + frames * step` (Puckette, Periodic Signals).
# Examples
```osprey
print "${EngineMath::rampPhase (0.25, 4.0, 0.125)}"
```
```output
0.75
```
-/
def rampPhase (anchor frames step : Float) : Float := anchor + frames * step

/-- Fractional delay-line read position `len - delay`.
# Examples
```osprey
print "${EngineMath::tapPosition (4.0, 1.5)}"
```
```output
2.5
```
-/
def tapPosition (len delay : Float) : Float := len - delay

/-- Bowed-string neck/bridge waveguide delay split `pos * loopD` (Smith, Bowed-String).
# Examples
```osprey
print "${EngineMath::bowSectionDelay (0.25, 100.0)}"
```
```output
25.0
```
-/
def bowSectionDelay (pos loopD : Float) : Float := pos * loopD

/-- Waveguide pickup tap delay `tuning * (1 - pickup)`.
# Examples
```osprey
print "${EngineMath::pickDelay (100.0, 0.25)}"
```
```output
75.0
```
-/
def pickDelay (tuning pickup : Float) : Float := tuning * (1 - pickup)

/-- Wavetable read coordinate `phase * size` (Puckette, Wavetable Oscillator).
# Examples
```osprey
print "${EngineMath::tableReadPos (0.25, 2048.0)}"
```
```output
512.0
```
-/
def tableReadPos (phase size : Float) : Float := phase * size

/-- Amplitude-scaled linear frame morph `amp * (a + frac * (b - a))`.
# Examples
```osprey
print "${EngineMath::tableLerpScaled (0.5, 2.0, 4.0, 0.5)}"
```
```output
1.5
```
-/
def tableLerpScaled (amp a b frac : Float) : Float := amp * (a + frac * (b - a))

/-- Sum of squared sample energies across two consecutive rendered blocks.
# Examples
```osprey
print "${EngineMath::mergedEnergy (0.25, 0.75)}"
```
```output
1.0
```
-/
def mergedEnergy (e1 e2 : Float) : Float := e1 + e2

/-- Combined peak magnitude across two consecutive rendered blocks.
# Examples
```osprey
print "${EngineMath::mergedPeak (0.25, 0.75)}"
```
```output
0.75
```
-/
def mergedPeak (p1 p2 : Float) : Float := max p1 p2

/-- Root-mean-square level `sqrt(energy / count)` over `count` samples.
# Examples
```osprey
print "${EngineMath::rmsFromEnergy (1.0, 4.0)}"
```
```output
0.5
```
-/
def rmsFromEnergy (energy count : Float) : Float := Float.sqrt (energy / count)

/-- Squared energy `x * x` of one audio sample.
# Examples
```osprey
print "${EngineMath::sampleEnergy (-0.5)}"
```
```output
0.25
```
-/
def sampleEnergy (x : Float) : Float := x * x

/-- Squared magnitude `re * re + im * im` of a complex resonator mode.
# Examples
```osprey
print "${EngineMath::modeEnergy (3.0, 4.0)}"
```
```output
25.0
```
-/
def modeEnergy (re im : Float) : Float := re * re + im * im

/-- Combined waveshaper latency summing active 2x oversampling FIR delay and ADAA half-sample delay.
# Examples
```osprey
print "${EngineMath::shaperLatency (1.0, 0.0, 15.0, 0.5)} ${EngineMath::shaperLatency (1.0, 1.0, 15.0, 0.5)}"
```
```output
15.0 15.5
```
-/
def shaperLatency (oversample antialias overDelay adaaDelay : Float) : Float :=
  let over := if oversample >= 0.5 then overDelay else 0
  let adaa := if antialias >= 0.5 then adaaDelay else 0
  over + adaa

/-- Decay tail scaled from seconds to samples at the declared graph rate.
# Examples
```osprey
print "${EngineMath::scaledTail (2.0, 48000.0)}"
```
```output
96000.0
```
-/
def scaledTail (duration factor : Float) : Float := duration * factor

/-- Stereo-to-mono downmix `(left + right) * 0.5`.
# Examples
```osprey
print "${EngineMath::monoDownmix (0.5, -0.5)}"
```
```output
0.0
```
-/
def monoDownmix (left right : Float) : Float := (left + right) * 0.5

/-- Source-sample advance per output sample `(sourceRate / outputRate) * (targetFreq / rootFreq)`.
# Examples
```osprey
print "${EngineMath::playbackStep (48000.0, 24000.0, 880.0, 440.0)}"
```
```output
4.0
```
-/
def playbackStep (sourceRate outputRate targetFreq rootFreq : Float) : Float :=
  (sourceRate / outputRate) * (targetFreq / rootFreq)

/-- Rescale a 48 kHz tail sample count to `rate`.
# Examples
```osprey
print "${EngineMath::tailAtRate (48000.0, 24000.0)}"
```
```output
24000.0
```
-/
def tailAtRate (samples rate : Float) : Float := samples * rate / 48000

/-- Unsigned 8-bit RIFF/WAVE offset-binary PCM decode `(word - 128) / 128`.
# Examples
```osprey
print "${EngineMath::pcmNorm8 128.0} ${EngineMath::pcmNorm8 0.0}"
```
```output
0.0 -1.0
```
-/
def pcmNorm8 (word : Float) : Float := (word - 128) / 128

end synth.EngineMath
