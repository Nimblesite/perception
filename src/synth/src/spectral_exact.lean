/-! Spectral and analysis formulas: real-FFT split/join inverse butterflies, equal-tempered semitone/cent pitch ratio,
    WOLA squared-Hann overlap-add normalization, temporal magnitude smearing, peak-locked neighbour phase offset,
    log-magnitude partial morphing and unpaired fades, YIN cumulative mean normalized difference (eq. 8), autotune
    scale-pull shift, tempo lag/prior scoring, percussive onset energy term, contiguous octave-band boundaries,
    ITU-R BS.1770 absolute/relative loudness gates, and bounded corrective mix-advice EQ deltas
    [SYNTH-MODULES-SPECTRALEXACT] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the compiler generates the
    Osprey from it.
Proofs: src/proofs/synth/exact/SpectralExact.lean.
Sources: [Cooley and Tukey, Math. Comp. 19(90), 1965](https://doi.org/10.1090/S0025-5718-1965-0178586-1) (`realFftSplitRe`, `realFftSplitIm`, `realFftJoinRe`, `realFftJoinIm`);
[Allen and Rabiner, Proc. IEEE 65(11), 1977](https://doi.org/10.1109/PROC.1977.10770) (`wolaScale`, `smearLevel`);
[Harris, Proc. IEEE 66(1), eq. (27a), 1978](https://doi.org/10.1109/PROC.1978.10837) (`wolaScale`);
[Laroche and Dolson, WASPAA 1999](https://www.ee.columbia.edu/~dpwe/papers/LaroD99-pvoc.pdf) (`lockedNeighborPhase`);
[Serra and Smith, CMJ 14(4), 1990](https://doi.org/10.2307/3680788) (`partialMorph`);
[Tellman, Haken and Holloway, JAES 43(9), 1995](https://www.aes.org/e-lib/browse.cfm?elib=7935) (`partialMorph`, `fadeOutWeight`, `fadeInWeight`);
[de Cheveigne and Kawahara, JASA 111(4), eq. (8), 2002](https://doi.org/10.1121/1.1458024) (`yinCmndf`);
[Ellis, JNMR 36(1), 2007](https://doi.org/10.1080/09298210701653344) (`tempoFromLag`, `tempoPriorGain`);
[Bello et al., IEEE TSAP 13(5), 2005](https://doi.org/10.1109/TSA.2005.851998) (`onsetEnergyTerm`);
[Welch, IEEE TAE 15(2), 1967](https://doi.org/10.1109/TAU.1967.1161901) (`octaveLower`, `octaveUpper`);
[ITU-R BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en) (`absGatePass`, `relGateThreshold`, `relGatePass`);
[EBU Tech 3341](https://tech.ebu.ch/docs/tech/tech3341.pdf) (`absGatePass`, `relGateThreshold`, `relGatePass`).
The temporal smear, autotune strength pull, 120 BPM tempo prior weight, combined amplitude/difference onset energy
and ±6 dB mix-advice clamp are our own design. -/
namespace synth.SpectralExact

/-- Real part of unpacking a half-size complex FFT bin pair `(a, conj b)` into a real-FFT bin at twiddle `(c, s)`.
# Examples
```osprey
print "${SpectralExact::realFftSplitRe (2.0, 0.0, 2.0, 0.0, 1.0, 0.0)}"
```
```output
2.0
```
-/
def realFftSplitRe (aRe aIm bRe bIm c s : Float) : Float :=
  let oddRe := 0.5 * (aIm - bIm)
  let oddIm := -0.5 * (aRe - bRe)
  0.5 * (aRe + bRe) + (oddRe * c - oddIm * s)

/-- Imaginary part of unpacking a half-size complex FFT bin pair `(a, conj b)` into a real-FFT bin at twiddle `(c, s)`.
# Examples
```osprey
print "${SpectralExact::realFftSplitIm (2.0, 0.0, 2.0, 0.0, 1.0, 0.0)}"
```
```output
0.0
```
-/
def realFftSplitIm (aRe aIm bRe bIm c s : Float) : Float :=
  let oddRe := 0.5 * (aIm - bIm)
  let oddIm := -0.5 * (aRe - bRe)
  0.5 * (aIm + bIm) + (oddRe * s + oddIm * c)

/-- Real part of repacking real-FFT bin pair `(x, conj y)` back into the half-size inverse complex FFT bin.
# Examples
```osprey
print "${SpectralExact::realFftJoinRe (2.0, 0.0, 2.0, 0.0, 1.0, 0.0)}"
```
```output
2.0
```
-/
def realFftJoinRe (xRe xIm yRe yIm c s : Float) : Float :=
  let dRe := 0.5 * (xRe - yRe)
  let dIm := 0.5 * (xIm - yIm)
  0.5 * (xRe + yRe) - (dRe * s + dIm * c)

/-- Imaginary part of repacking real-FFT bin pair `(x, conj y)` back into the half-size inverse complex FFT bin.
# Examples
```osprey
print "${SpectralExact::realFftJoinIm (2.0, 0.0, 2.0, 0.0, 1.0, 0.0)}"
```
```output
0.0
```
-/
def realFftJoinIm (xRe xIm yRe yIm c s : Float) : Float :=
  let dRe := 0.5 * (xRe - yRe)
  let dIm := 0.5 * (xIm - yIm)
  0.5 * (xIm + yIm) + (dRe * c - dIm * s)

/-- Equal-tempered pitch ratio `2^((semitones + cents / 100) / 12)`.
# Examples
```osprey
print "${SpectralExact::pitchShiftRatio (0.0, 0.0)} ${SpectralExact::pitchShiftRatio (12.0, 0.0)}"
```
```output
1.0 2.0
```
-/
def pitchShiftRatio (semitones cents : Float) : Float := 2 ^ ((semitones + cents / 100) / 12)

/-- Weighted overlap-add normalization `8 * hop / (3 * size)` for Hann analysis and synthesis windows.
# Examples
```osprey
print "${SpectralExact::wolaScale (64.0, 16.0)}"
```
```output
0.6666666666666666
```
-/
def wolaScale (size hop : Float) : Float :=
  8 * hop / (3 * size)

/-- One-pole temporal magnitude smear `current + (held - current) * amount`.
# Examples
```osprey
print "${SpectralExact::smearLevel (1.0, 0.0, 0.5)}"
```
```output
0.5
```
-/
def smearLevel (current held amount : Float) : Float :=
  current + (held - current) * amount

/-- Identity phase locking (Laroche & Dolson 1999): shifted synthesis phase keeping the neighbour's offset from its peak.
# Examples
```osprey
print "${SpectralExact::lockedNeighborPhase (1.0, 0.5, 0.25)}"
```
```output
1.25
```
-/
def lockedNeighborPhase (peakSynth neighborAnal peakAnal : Float) : Float :=
  peakSynth + (neighborAnal - peakAnal)

/-- Log-domain partial morph between `main` and `side` at `amount` in `[0, 1]`.
# Examples
```osprey
print "${SpectralExact::partialMorph (1.0, 4.0, 0.0)}"
```
```output
1.0
```
-/
def partialMorph (main side amount : Float) : Float :=
  Float.exp ((1 - amount) * Float.log (main + 0.000000001) + amount * Float.log (side + 0.000000001)) - 0.000000001

/-- Linear fade-out gain for an unpaired main partial as `amount` moves from `0` to `1`.
# Examples
```osprey
print "${SpectralExact::fadeOutWeight (1.0, 0.25)}"
```
```output
0.75
```
-/
def fadeOutWeight (level amount : Float) : Float :=
  level * (1 - amount)

/-- Linear fade-in gain for an unpaired side partial as `amount` moves from `0` to `1`.
# Examples
```osprey
print "${SpectralExact::fadeInWeight (1.0, 0.25)}"
```
```output
0.25
```
-/
def fadeInWeight (level amount : Float) : Float :=
  level * amount

/-- YIN cumulative mean normalized difference function, eq. (8): `diff * tau / runSum` for `runSum > 0`.
# Examples
```osprey
print "${SpectralExact::yinCmndf (0.0, 4.0, 10.0)} ${SpectralExact::yinCmndf (2.0, 3.0, 6.0)}"
```
```output
0.0 1.0
```
-/
def yinCmndf (diff tau runSum : Float) : Float :=
  diff * tau / runSum

/-- Autotune pitch shift in semitones pulling `detectedMidi` toward `targetMidi` by `strength` in `[0, 1]`.
# Examples
```osprey
print "${SpectralExact::autotuneShift (60.0, 62.0, 0.5)}"
```
```output
1.0
```
-/
def autotuneShift (detectedMidi targetMidi strength : Float) : Float :=
  (targetMidi - detectedMidi) * strength

/-- Tempo in BPM from frame rate `fps` and autocorrelation `lag`.
# Examples
```osprey
print "${SpectralExact::tempoFromLag (2.0, 1.0)}"
```
```output
120.0
```
-/
def tempoFromLag (fps lag : Float) : Float :=
  60 * fps / lag

/-- Log-Gaussian tempo prior peaking at 120 BPM (`1.08`) and staying in `[1, 1.08]`.
# Examples
```osprey
print "${SpectralExact::tempoPriorGain 120.0}"
```
```output
1.08
```
-/
def tempoPriorGain (bpm : Float) : Float :=
  let ratio := Float.log (bpm / 120) / 0.5
  1 + 0.08 * Float.exp (-0.5 * ratio * ratio)

/-- Per-sample percussive onset energy combining amplitude energy and first-difference energy.
# Examples
```osprey
print "${SpectralExact::onsetEnergyTerm (1.0, 0.0)} ${SpectralExact::onsetEnergyTerm (1.0, 1.0)}"
```
```output
1.0 0.5
```
-/
def onsetEnergyTerm (sample prevSample : Float) : Float :=
  0.5 * sample * sample + 0.5 * (sample - prevSample) * (sample - prevSample)

/-- Lower edge `centre / sqrt 2` of the octave band centred at `centre`.
# Examples
```osprey
print "${SpectralExact::octaveLower 1000.0}"
```
```output
707.1067811865474
```
-/
def octaveLower (centre : Float) : Float :=
  centre / Float.sqrt 2

/-- Upper edge `centre * sqrt 2` of the octave band centred at `centre`.
# Examples
```osprey
print "${SpectralExact::octaveUpper 1000.0}"
```
```output
1414.213562373095
```
-/
def octaveUpper (centre : Float) : Float :=
  centre * Float.sqrt 2

/-- ITU-R BS.1770 absolute loudness gate: `1` iff block loudness exceeds `-70 LUFS`, else `0`.
# Examples
```osprey
print "${SpectralExact::absGatePass (-60.0)} ${SpectralExact::absGatePass (-70.0)}"
```
```output
1.0 0.0
```
-/
def absGatePass (lufs : Float) : Float :=
  if lufs > -70 then 1 else 0

/-- ITU-R BS.1770 relative gate threshold: `10 LU` below the absolute-gated mean loudness.
# Examples
```osprey
print "${SpectralExact::relGateThreshold (-14.0)}"
```
```output
-24.0
```
-/
def relGateThreshold (meanLufs : Float) : Float :=
  meanLufs - 10

/-- ITU-R BS.1770 relative loudness gate: `1` iff block loudness exceeds `relGateThreshold meanLufs`, else `0`.
# Examples
```osprey
print "${SpectralExact::relGatePass (-20.0, -14.0)} ${SpectralExact::relGatePass (-24.0, -14.0)}"
```
```output
1.0 0.0
```
-/
def relGatePass (lufs meanLufs : Float) : Float :=
  if lufs > relGateThreshold meanLufs then 1 else 0

/-- Corrective EQ delta `-0.5 * ((actual - refDb) - wantOffset)` clamped to `[-6, 6]` dB.
# Examples
```osprey
print "${SpectralExact::mixEqDelta (4.0, 0.0, 0.0)} ${SpectralExact::mixEqDelta (0.0, 0.0, 0.0)}"
```
```output
-2.0 -0.0
```
-/
def mixEqDelta (actual refDb wantOffset : Float) : Float := 
  min 6 (max (-6) (-0.5 * ((actual - refDb) - wantOffset)))

end synth.SpectralExact
