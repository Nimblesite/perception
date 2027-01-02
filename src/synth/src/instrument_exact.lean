/-! Instrument and voice-management formulas: TB-303 acid filter sweep and accent clamps, parametric drum
    exponential decay and kick pitch drop, 2-sample averaged FM operator self-feedback and phase modulation,
    polyphonic pitch bend, and equal-division
    microtonal cents and frequency conversion [SYNTH-MODULES-INSTRUMENTEXACT] [SYNTH-DSP-PROOFS-GENERATED].
    This file is the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/InstrumentExact.lean.
Sources: [Välimäki, Pekonen and Nam, JASA 131(1), 2012](https://doi.org/10.1121/1.3651227) (`AcidSynths`);
[Zavalishin, The Art of VA Filter Design, rev. 2.1.2, 2020](https://web.archive.org/web/20260201221722/https://www.native-instruments.com/fileadmin/ni_media/downloads/pdf/VAFilterDesign_2.1.2.pdf) (`AcidSynths`);
[Werner, Abel and Smith, DAFx-14, 2014](https://dafx14.fau.de/papers/dafx14_kurt_james_werner_a_physically_informed,_ci.pdf) (`drumDecay`, `kickPitch`);
[Chowning, JAES 21(7), 1973](https://aes.org/publications/elibrary-page/?id=1954) (`fmFeedbackPhase`, `fmOperatorOut`);
[MIDI 1.0 Detailed Specification](https://midi.org/midi-1-0-detailed-specification) (`polyBentNote`);
[Scala .scl format](https://www.huygens-fokker.org/scala/scl_format.html) (`edoStepCents`, `edoDegreeCents`, `centsFrequency`);
[Mathews et al., JASA 84(4), 1988](https://doi.org/10.1121/1.396622) (`edoDegreeCents`, `centsFrequency`).
The acid sweep/accent limits, parametric kick pitch drop and 2-sample FM feedback scale are our own design. -/
namespace synth.InstrumentExact

/-- Swept acid filter cutoff `cutoffHz * 2^((envMod * 4 + accentBoost * 2.5) * fEnv)` clamped to `[25, 0.42 * sampleRate]`.
# Examples
```osprey
print "${InstrumentExact::acidCutoff (350.0, 0.75, 0.0, 0.0, 48000.0)}"
```
```output
350.0
```
-/
def acidCutoff (cutoffHz envMod accentBoost fEnv sampleRate : Float) : Float := 
  min (sampleRate * 0.42) (max 25 (cutoffHz * 2 ^ ((envMod * 4 + accentBoost * 2.5) * fEnv)))

/-- Accented acid ladder resonance `resonance + accentBoost * 0.6` clamped to `[0, 3.95]`.
# Examples
```osprey
print "${InstrumentExact::acidResonance (2.8, 0.5)} ${InstrumentExact::acidResonance (3.8, 1.0)}"
```
```output
3.0999999999999996 3.95
```
-/
def acidResonance (resonance accentBoost : Float) : Float := min 3.95 (max 0 (resonance + accentBoost * 0.6))

/-- Exponential drum envelope decay `exp (-t / tau)`.
# Examples
```osprey
print "${InstrumentExact::drumDecay (0.0, 0.1)}"
```
```output
1.0
```
-/
def drumDecay (t tau : Float) : Float :=
  Float.exp (-t / tau)

/-- Instantaneous kick drum frequency sweeping exponentially from `pitchStartHz` down to `baseHz`.
# Examples
```osprey
print "${InstrumentExact::kickPitch (50.0, 180.0, 0.0, 0.03)}"
```
```output
180.0
```
-/
def kickPitch (baseHz pitchStartHz t pitchTau : Float) : Float :=
  baseHz + (pitchStartHz - baseHz) * drumDecay t pitchTau

/-- Two-sample averaged FM operator self-feedback phase modulation `feedback * pi * 0.5 * (prev + prev2)`.
# Examples
```osprey
print "${InstrumentExact::fmFeedbackPhase (0.0, 1.0, 1.0)} ${InstrumentExact::fmFeedbackPhase (1.0, 1.0, -1.0)}"
```
```output
0.0 0.0
```
-/
def fmFeedbackPhase (feedback prev prev2 : Float) : Float :=
  feedback * 3.141592653589793 * 0.5 * (prev + prev2)

/-- FM phase-modulation operator sine output `sin (2 * pi * phase + modRad)`.
# Examples
```osprey
print "${InstrumentExact::fmOperatorOut (0.0, 0.0)}"
```
```output
0.0
```
-/
def fmOperatorOut (phase modRad : Float) : Float :=
  Float.sin (6.283185307179586 * phase + modRad)

/-- Bent continuous MIDI note combining portamento `currentNote`, normalised wheel `pitchBend` and `bendRange`.
# Examples
```osprey
print "${InstrumentExact::polyBentNote (69.0, 0.5, 2.0)}"
```
```output
70.0
```
-/
def polyBentNote (currentNote pitchBend bendRange : Float) : Float :=
  currentNote + pitchBend * bendRange

/-- Step width `periodCents / steps` in cents of an equal division of `periodCents`.
# Examples
```osprey
print "${InstrumentExact::edoStepCents (1200.0, 12.0)}"
```
```output
100.0
```
-/
def edoStepCents (periodCents steps : Float) : Float :=
  periodCents / steps

/-- Scale degree `degree` in cents for an equal division of `periodCents` into `steps`.
# Examples
```osprey
print "${InstrumentExact::edoDegreeCents (12.0, 1200.0, 12.0)}"
```
```output
1200.0
```
-/
def edoDegreeCents (degree periodCents steps : Float) : Float :=
  degree * edoStepCents periodCents steps

/-- Frequency in Hz of an interval `cents` above `rootHz`: `rootHz * 2^(cents / 1200)`.
# Examples
```osprey
print "${InstrumentExact::centsFrequency (440.0, 0.0)} ${InstrumentExact::centsFrequency (440.0, 1200.0)}"
```
```output
440.0 880.0
```
-/
def centsFrequency (rootHz cents : Float) : Float := rootHz * 2 ^ (cents / 1200)

end synth.InstrumentExact
