# Synth package: GPU synthesis [SYNTH-GPU]

**Synthesis and analysis MUST run on the GPU wherever it makes sense.** Use Osprey's built-in [GPU computation](https://www.ospreylang.dev/spec/0034-gpucomputation/) and nothing else: no Metal, OpenCL, CUDA or C++ code here. New DSP work says in its spec or commit which row below it falls under.

## When it makes sense [SYNTH-GPU-FIT]

| Move it | Leave it on the CPU |
| --- | --- |
| Each output is computed alone: a tap sum, a bin, a lag, a partial, a table entry, a fitting candidate | Each sample needs the one before it: recursive filters, waveguides, feedback delays and reverbs, compressors, limiters |
| Thousands of outputs per launch: offline render, export, analysis, table and kernel building | A block so small that one launch costs more than the work |

Work with feedback can still move when voices, tracks or candidates run side by side. Measure before ruling it out.

## Rules [SYNTH-GPU-RULES]

- **One formula.** The kernel calls the same pure function as the CPU path, so the proofs still speak about it. ❌ a second copy of the maths.
- **Failures are handled.** A kernel the device refuses performs `GpuBackend`. Handle it, run the CPU path and log that it happened. ❌ a crash, silence or an unreported fallback.
- **The sound is judged, not assumed.** Device samples are 32-bit. Judge changed output against the exact signal; Play and Render of one project use the same path and stay identical.
- **Measured.** Compare with the CPU code that ships today, including the copy to and from the device, and record size, device and time. Slower means it stays on the CPU.
- **Live audio never waits.** A launch that can miss the block deadline is prepared ahead of the audio callback.

## What Osprey 0.49 gives us [SYNTH-GPU-SURFACE]

`OSPREY_GPU` picks `host`, `auto`, `metal` or `opencl`. The default is `host`, which is the CPU, so an app that never sets it gets no GPU.

| Fact | Effect here |
| --- | --- |
| `gpuMap`, `gpuZipWith`, `gpuMatMul` have a device form; `gpuScan` and `gpuFilter` do not | Shape work as maps and matrix products |
| A `range` fold inside a kernel compiles for the device | Tap sums, lag sums and partial sums fit |
| `sin` on `float32` has no device form; 64-bit `sin` runs in slow software arithmetic | Sines come from a table or a bounded polynomial |
| Buffers stay on the device between launches | Chain kernels before reading back |

One run of each kernel on an Apple M4 Max with 0.49.0, on a heavily loaded machine. These are stand-alone kernels against the same direct sum on the CPU, **not** against our shipped FFT code:

| Kernel | CPU | Metal |
| --- | --- | --- |
| 512-tap FIR over 64 samples (first launch, includes start-up) | 1 ms | 18 ms |
| 512-tap FIR over 48,000 samples | 1,700 ms | 2 ms |
| 64-term `tanh` bank over 48,000 samples | 10 ms | 1 ms |
| Spectrum of 200 frames of 2,048 samples, 1,024 bins, by matrix product | 578 ms | 11 ms |
| 64-partial additive voice, 512 samples, each launch read back (mean of 200) | 3.5 ms | 0.3 ms |
| 64-partial additive voice, 64 samples, each launch read back (mean of 200) | 0.4 ms | 0.3 ms |
| 64-partial additive voice, 48,000 samples, one value read back (mean of 10) | 318 ms | 0.6 ms |

The additive rows gave the same printed samples on both devices. The first launch cost 63 to 561 ms, so start the device before Play. Both columns run the same new 32-bit kernel; the shipped 64-bit `PartialBanks::block` is not measured yet, and it decides whether this moves.

`floor` on `float32` has no device form either. The kernel counts phase in whole steps, 2^32 to a turn, which wraps exactly and does not drift. Its trial sine is off by about 0.1%, too coarse to ship: use a polynomial with a stated error bound.

## Opportunities [SYNTH-GPU-OPPORTUNITIES]

| Code | Parallel work |
| --- | --- |
| `PitchTrackers`, used by `AutoTune` | One squared-difference sum per lag |
| `Spectra`, `MixAnalysis`, track analysis | Every frame and bin at once |
| `Convolvers`, `LinearPhaseEqs` | Tap sums or partition products; must beat the FFT version |
| `Fitting`, envelope matching [DAW-MIDI-ENVELOPES-MATCH] | Many candidates scored at once |
| `PartialBanks`, `Wavetables` | One sum of partials per sample or table entry |
| `Oversamplers`, `Loudness` true peak | Interpolation filters over whole blocks |
| Offline voices and tracks | Independent signals side by side |

Delivery: [plan](../../plans/synth/advanced.md#gpu-synthesis-synth-gpu).
