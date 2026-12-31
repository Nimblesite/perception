# Block renderer accuracy [SYNTH-RENDER-BLOCK]

**Verdict: the block renderer (B) is the more correct output. The per-sample renderer's goldens (A) were never proven; they only recorded what the code did.** In all 16 cases B is closer to the exact signal, by 6 to 70 dB. For one case (pulse at 1000 Hz) B is bit-exact: zero error. Both renders have the same spectrum as the exact signal, with identical spurious (aliasing) floors. The only difference is floating-point rounding, 220 to 300 dB below full scale, and A has more of it.

## Explanatory models, not proofs of the renderer

These theorems are about handmade models ([`Explanatory.lean`](../../src/proofs/synth/Explanatory.lean)), marked `EXPLANATORY ONLY`. The verdict above rests on the measurement below, not on them. The renderer has also changed since this report: it keeps one phase anchor and a whole frame count, so `blockPhaseDrift` describes an older version.

| Model | What it says about the model |
|---|---|
| `accumulatorClosedForm` | In exact arithmetic, adding `step` to `start` `n` times gives `start + n*step`. A and B aim at one ideal phase, so every difference between them is rounding. |
| `accumulatedPhaseDrift` | A's `wrap(phase + step)` adds one rounding per sample. The bound after `n` samples is `n` roundings, so it grows with song length. |
| `blockPhaseDrift` | B's `wrap(start + i*step)`: a sample's error is the drift its block carried in plus one rounded product and one rounded sum, whatever `i` is. The bound grows once per block, not once per sample. |
| `blockPartitionExact` | Block size never changes the ideal signal: sample `i` of the block that starts `B` samples in is sample `B + i` of one long block. |
| `blockLoopIsScan` | B's state-threading loop equals the per-sample scan for any step function and any arithmetic. The filter and modal block kernels call the reference's own `VoiceMath` and coupled-form operations in the same order, which is why the outputs are expected to match; the theorem does not prove it of the code. |

The per-operation bounds (unit roundoff 2^-53, exact wrap by Sterbenz) are IEEE 754's correct rounding. A bit-level Z3 check on binary64 with real arithmetic did not finish within 10 minutes per query, so they are cited, not re-proved here.

## Measurement (`make _spectral-judge`)

`scripts/proof/spectral` renders each waveform through both renderers: 48 kHz, 24000 samples, 480-sample blocks. `analyse.py` builds the exact signal by applying the renderer's own polyBLEP shapes to the exact phase `k*f/48000` at 40 digits. It reports the error RMS, the worst error, SNR, the error spectrum's peak (Blackman window) and the spurious floor, the largest non-harmonic bin, for the reference, A and B.

| wave | Hz | A err RMS dBFS | B err RMS dBFS | A max | B max | A SNR dB | B SNR dB | A err peak bin dB | B err peak bin dB | spur floor ref / A / B dB |
|---|---|---|---|---|---|---|---|---|---|---|
| sine | 1000.0 | -241.4 | -294.2 | 2.09e-12 | 7.66e-15 | 238.4 | 291.2 | -239.6 | -294.6 | -125.1 / -125.1 / -125.1 |
| sine | 261.6255653 | -236.4 | -280.9 | 3.71e-12 | 2.36e-14 | 233.4 | 277.9 | -234.8 | -279.2 | -63.6 / -63.6 / -63.6 |
| sine | 440.0 | -246.8 | -267.0 | 1.11e-12 | 1.13e-13 | 243.8 | 264.0 | -245.1 | -265.3 | -125.1 / -125.1 / -125.1 |
| sine | 7040.0 | -236.7 | -242.9 | 3.57e-12 | 1.77e-12 | 233.7 | 239.9 | -235.0 | -241.2 | -125.1 / -125.1 / -125.1 |
| triangle | 1000.0 | -242.5 | -295.3 | 1.33e-12 | 4.77e-15 | 237.7 | 290.5 | -241.5 | -297.0 | -126.9 / -126.9 / -126.9 |
| triangle | 261.6255653 | -237.3 | -281.7 | 2.37e-12 | 1.53e-14 | 232.5 | 277.0 | -236.6 | -280.9 | -65.4 / -65.4 / -65.4 |
| triangle | 440.0 | -247.8 | -267.9 | 7.11e-13 | 7.23e-14 | 243.0 | 263.2 | -246.9 | -267.1 | -79.4 / -79.4 / -79.4 |
| triangle | 7040.0 | -239.0 | -245.2 | 2.27e-12 | 1.14e-12 | 233.6 | 239.7 | -237.4 | -243.6 | -49.4 / -49.4 / -49.4 |
| saw | 1000.0 | -231.6 | -301.3 | 3.12e-11 | 2.39e-15 | 226.5 | 296.3 | -243.5 | -299.1 | -129.0 / -129.0 / -129.0 |
| saw | 261.6255653 | -222.4 | -266.9 | 2.07e-10 | 1.22e-12 | 217.6 | 262.1 | -238.5 | -283.0 | -51.3 / -51.3 / -51.3 |
| saw | 440.0 | -235.2 | -255.3 | 3.65e-11 | 3.65e-12 | 230.3 | 250.4 | -249.0 | -269.1 | -46.7 / -46.7 / -46.7 |
| saw | 7040.0 | -238.1 | -244.3 | 6.59e-12 | 3.25e-12 | 231.4 | 237.5 | -239.5 | -245.7 | -27.2 / -27.2 / -27.2 |
| pulse | 1000.0 | -228.5 | -inf | 3.19e-11 | 0.00e+00 | 228.3 | 3043.6 | -237.5 | -inf | -123.0 / -123.0 / -123.0 |
| pulse | 261.6255653 | -219.4 | -263.9 | 2.09e-10 | 1.23e-12 | 219.4 | 263.8 | -232.6 | -277.0 | -46.1 / -46.1 / -46.1 |
| pulse | 440.0 | -232.1 | -252.3 | 3.78e-11 | 3.68e-12 | 232.1 | 252.2 | -243.0 | -263.1 | -40.7 / -40.7 / -40.7 |
| pulse | 7040.0 | -234.1 | -240.2 | 7.73e-12 | 3.80e-12 | 232.7 | 238.8 | -233.5 | -239.7 | -31.5 / -31.5 / -31.5 |

Reading the table:
- **Error and SNR:** B wins every row. A's per-sample drift reaches 2e-10 on the 261.63 Hz saw and pulse within half a second, and keeps growing with song length (GLM judge, 60 s at 20 kHz: A 1.1e-10, B 1.5e-14).
- **Spectrum:** the spurious floors of reference, A and B agree to 0.1 dB in every row. Aliasing comes from polyBLEP and is identical in all three, so neither renderer adds audible spectral content. Both error spectra lie at -230 to -300 dB, far below any audible or 24-bit level, and B's is lower in every row.
- **Rule:** a golden is an oracle only once proven. When a render changes, run `make _spectral-judge` (or extend it to the changed processor) and keep the output closer to the exact signal. Regenerate the golden from that output.
