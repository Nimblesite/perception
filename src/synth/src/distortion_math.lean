/-! Nonlinear waveshaping, half-band resampling, wavefolder gate, sample hold, ring modulation, feedback, rotary drive,
biased saturation and analog console stage formulas [SYNTH-MODULES-DISTORTIONMATH] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/DistortionMath.lean.
Sources: [Parker, Zavalishin and Le Bivic, DAFx-16, §2, eq. (8)](https://dafx16.vutbr.cz/dafxpapers/20-DAFx-16_paper_41-PN.pdf);
[Harris, Proc. IEEE 66(1), 1978, eq. (32)](https://doi.org/10.1109/PROC.1978.10837);
[Puckette, Theory and Technique of Electronic Music, §5.2](https://msp.ucsd.edu/techniques/latest/book-html/node77.html).
The wavefolder gate, sample hold, phaser feedback, rotary drive, biased saturation and console stages are our own design. -/
namespace synth.DistortionMath

/-- First-order antiderivative antialiasing quotient `(F(x[n]) - F(x[n-1])) / (x[n] - x[n-1])` (Parker 2016, eq. 8).
# Examples
```osprey
print "${DistortionMath::adaaQuotient (4.0, 1.0, 2.0, 1.0)}"
```
```output
3.0
```
-/
def adaaQuotient (fCur fPrev cur prev : Float) : Float := (fCur - fPrev) / (cur - prev)

/-- Lowpass-gate opening from vactrol level and offset, bounded to `[0, 1]`.
# Examples
```osprey
print "${DistortionMath::lpgGate (0.5, 0.0)} ${DistortionMath::lpgGate (0.5, 1.0)}"
```
```output
0.5 1.0
```
-/
def lpgGate (vactrol offset : Float) : Float := min 1 (max 0 (offset + (1 - offset) * vactrol))

/-- Zero-order sample hold value: keeps `held` while `accum < downsample`, latches `fresh` once reached.
# Examples
```osprey
print "${DistortionMath::holdValue (0.25, 0.75, 1.0, 2.0)} ${DistortionMath::holdValue (0.25, 0.75, 2.0, 2.0)}"
```
```output
0.25 0.75
```
-/
def holdValue (held fresh accum downsample : Float) : Float := if accum < downsample then held else fresh

/-- Zero-order sample hold counter: increments while waiting, wraps by `downsample` on latch.
# Examples
```osprey
print "${DistortionMath::holdCounter (1.0, 2.0)} ${DistortionMath::holdCounter (2.0, 2.0)}"
```
```output
2.0 1.0
```
-/
def holdCounter (accum downsample : Float) : Float := if accum < downsample then accum + 1 else accum - downsample + 1

/-- Three-term Blackman window `0.42 - 0.5 cos(p) + 0.08 cos(2p)` (Harris 1978, eq. 32).
# Examples
```osprey
print "${DistortionMath::blackmanWindow 3.141592653589793}"
```
```output
0.9999999999999999
```
-/
def blackmanWindow (phase : Float) : Float := 0.42 - 0.5 * Float.cos phase + 0.08 * Float.cos (2 * phase)

/-- Windowed ideal half-band low-pass impulse response at offset `t` from the centre tap.
# Examples
```osprey
print "${DistortionMath::halfbandKernel (1.0, 0.0)}"
```
```output
0.5
```
-/
def halfbandKernel (window offset : Float) : Float :=
  if offset == 0 then 0.5 * window else window * Float.sin (1.5707963267948966 * offset) / (3.141592653589793 * offset)

/-- Audio-rate ring modulation product `carrier * modulator` (Puckette, §5.2).
# Examples
```osprey
print "${DistortionMath::ringMod (0.5, 0.5)}"
```
```output
0.25
```
-/
def ringMod (carrier modulator : Float) : Float := carrier * modulator

/-- Single-line delay feedback `feedback * wet` for chorus and flanger stages.
# Examples
```osprey
print "${DistortionMath::chorusFeedback (0.5, 0.4)}"
```
```output
0.2
```
-/
def chorusFeedback (wet feedback : Float) : Float := feedback * wet

/-- Soft-saturated allpass phaser input `dry + feedback * saturated`.
# Examples
```osprey
print "${DistortionMath::phaserInput (0.5, 0.5, 0.4)}"
```
```output
0.7
```
-/
def phaserInput (dry saturated feedback : Float) : Float := dry + feedback * saturated

/-- Rotary cabinet overdrive gain compensation `sat / (1 + drive * 0.5)`, bypassed verbatim when `drive <= 0`.
# Examples
```osprey
print "${DistortionMath::rotorDrive (0.5, 0.0, 0.0)} ${DistortionMath::rotorDrive (0.5, 1.0, 2.0)}"
```
```output
0.5 0.5
```
-/
def rotorDrive (mono sat drive : Float) : Float := if drive <= 0 then mono else sat / (1 + drive * 0.5)

/-- DC-compensated asymmetric saturation `(satBiased - satBias) / gain` shared by tube and tape stages.
# Examples
```osprey
print "${DistortionMath::biasedSaturate (0.5, 0.5, 2.0)}"
```
```output
0.0
```
-/
def biasedSaturate (satBiased satBias gain : Float) : Float := (satBiased - satBias) / gain

/-- Symmetric supply-rail clamp, bypassed verbatim when `limit <= 0`.
# Examples
```osprey
print "${DistortionMath::railBound (2.0, 0.0)} ${DistortionMath::railBound (2.0, 1.0)}"
```
```output
2.0 1.0
```
-/
def railBound (x limit : Float) : Float := if limit <= 0 then x else min limit (max (-limit) x)

/-- Op-amp slew-rate limiter, bypassed verbatim when `maxStep <= 0`.
# Examples
```osprey
print "${DistortionMath::slewStep (0.0, 2.0, 0.0)} ${DistortionMath::slewStep (0.0, 2.0, 0.5)}"
```
```output
2.0 0.5
```
-/
def slewStep (prev x maxStep : Float) : Float :=
  if maxStep <= 0 then x else prev + min maxStep (max (-maxStep) (x - prev))

end synth.DistortionMath
