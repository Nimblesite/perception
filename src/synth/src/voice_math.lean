/-! A trapezoidal state-variable filter [SYNTH-MODULES-VOICEMATH] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the
compiler generates the Osprey from it. `k` is the book's `2R`.
Proofs: src/proofs/synth/exact/VoiceMath.lean.
Source: [Zavalishin, The Art of VA Filter Design, revision 2.1.2, 2020](https://www.discodsp.net/VAFilterDesign_2.1.2.pdf), §4.4, and (3.13) for the prewarping. -/
namespace synth.VoiceMath

/-- Prewarped integrator gain `tan (π fc / fs)`.
# Examples
```osprey
print "${VoiceMath::warped (12000.0, 48000.0)}"
```
```output
0.9999999999999999
```
-/
def warped (cutoff sampleRate : Float) : Float :=
  Float.sin (3.141592653589793 * cutoff / sampleRate) / Float.cos (3.141592653589793 * cutoff / sampleRate)

/-- Damping `k = 1 / Q`.
# Examples
```osprey
print "${VoiceMath::damping 0.5} ${VoiceMath::damping 2.0}"
```
```output
2.0 0.5
```
-/
def damping (resonance : Float) : Float := 1 / resonance

/-- First state-variable filter coefficient.
# Examples
```osprey
print "${VoiceMath::gainOne (1.0, 0.0)} ${VoiceMath::gainOne (1.0, 2.0)}"
```
```output
0.5 0.25
```
-/
def gainOne (g k : Float) : Float := 1 / (1 + g * (g + k))

/-- Second state-variable filter coefficient.
# Examples
```osprey
print "${VoiceMath::gainTwo (1.0, 2.0)} ${VoiceMath::gainTwo (2.0, 0.0)}"
```
```output
0.25 0.4
```
-/
def gainTwo (g k : Float) : Float := g * gainOne g k

/-- Third state-variable filter coefficient.
# Examples
```osprey
print "${VoiceMath::gainThree (1.0, 2.0)} ${VoiceMath::gainThree (2.0, 0.0)}"
```
```output
0.25 0.8
```
-/
def gainThree (g k : Float) : Float := g * g * gainOne g k

/-- The band-pass response, from the first two coefficients, both integrators and the input.
# Examples
```osprey
print "${VoiceMath::bandpass (0.5, 0.5, 0.25, 0.125, 0.5)}"
```
```output
0.3125
```
-/
def bandpass (a1 a2 one two input : Float) : Float := a1 * one + a2 * (input - two)

/-- The low-pass response, from the last two coefficients, both integrators and the input.
# Examples
```osprey
print "${VoiceMath::lowpass (0.5, 0.5, 0.25, 0.125, 0.5)}"
```
```output
0.4375
```
-/
def lowpass (a2 a3 one two input : Float) : Float := two + a2 * one + a3 * (input - two)

/-- The high-pass response: what the input has left once `k` times the band and the low are taken off.
# Examples
```osprey
print "${VoiceMath::highpass (0.5, 0.5, 0.25, 0.125)}"
```
```output
0.25
```
-/
def highpass (k input b l : Float) : Float := input - k * b - l

/-- What an integrator holds next: `2 v - s`.
# Examples
```osprey
print "${VoiceMath::integrated (0.75, 0.25)}"
```
```output
1.25
```
-/
def integrated (out held : Float) : Float := 2 * out - held

end synth.VoiceMath
