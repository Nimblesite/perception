/-! Channel vocoder band spacing, octave formant shift, full-wave rectification calibration and band summation
[SYNTH-MODULES-VOCODERMATH] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the Osprey
from it.
Proofs: src/proofs/synth/exact/VocoderMath.lean.
Sources: [Dudley, The Carrier Nature of Speech, BSTJ 19(4), 495-515, 1940](https://archive.org/details/bstj19-4-495)
(channel vocoder band multiplication and summation, appendix, eq. (4)). Equal-ratio geometric band spacing, octave
formant shifting and the pi/2 full-wave sine calibration are our own design. -/
namespace synth.VocoderMath

/-- Centre frequency (Hz) of band `k` in a geometric filterbank spanning `lowHz` to `highHz` across `denom` intervals.
# Examples
```osprey
print "${VocoderMath::bandFrequency (100.0, 800.0, 0.0, 3.0)} ${VocoderMath::bandFrequency (100.0, 800.0, 3.0, 3.0)}"
```
```output
100.0 799.9999999999998
```
-/
def bandFrequency (lowHz highHz k denom : Float) : Float :=
  lowHz * Float.exp (k / denom * Float.log (highHz / lowHz))

/-- Synthesis band frequency (Hz) shifted by `octaves` octaves relative to analysis band `hz`.
# Examples
```osprey
print "${VocoderMath::formantFrequency (500.0, 0.0)} ${VocoderMath::formantFrequency (500.0, 1.0)}"
```
```output
500.0 1000.0
```
-/
def formantFrequency (hz octaves : Float) : Float :=
  hz * Float.exp (octaves * Float.log 2)

/-- Full-wave rectified modulator band calibrated by `pi / 2` so a unit sine averages to unity.
# Examples
```osprey
print "${VocoderMath::rectified 0.0} ${VocoderMath::rectified (-1.0)}"
```
```output
0.0 1.5707963267948966
```
-/
def rectified (sample : Float) : Float :=
  Float.abs sample * 1.5707963267948966

/-- One synthesis band's contribution: carrier band output scaled by the modulator band envelope.
# Examples
```osprey
print "${VocoderMath::bandContribution (0.5, 0.0)} ${VocoderMath::bandContribution (0.5, 0.4)}"
```
```output
0.0 0.2
```
-/
def bandContribution (carrier envelope : Float) : Float :=
  carrier * envelope

/-- Wet vocoder output combining the summed synthesis bands with high-passed modulator sibilance.
# Examples
```osprey
print "${VocoderMath::wetSample (0.25, 0.0, 0.8)} ${VocoderMath::wetSample (0.25, 0.5, 0.8)}"
```
```output
0.25 0.65
```
-/
def wetSample (bandSum sibilanceMix sibilance : Float) : Float :=
  bandSum + sibilanceMix * sibilance

end synth.VocoderMath
