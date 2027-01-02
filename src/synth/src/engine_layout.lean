/-! Whole-number layout formulas of the engine: RIFF/WAVE sizes, 32-bit words, interleaved places, buffer sizes, event
    times, latency waits and snapshot counts [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-DSP-PROOFS-GENERATED].
This file is the code: the compiler generates the Osprey from it, on 64-bit whole numbers.
Proofs: src/proofs/synth/exact/EngineLayout.lean.
Sources: [RIFF/WAVE specification](https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html) (`riffSize8`, `riffSizeFloat32`, `wavByteRate`, `waveChunkEnd`, `waveRiffPayload`);
[MIDI 1.0 Detailed Specification](https://midi.org/midi-1-0-detailed-specification) (`noteOffOffset`, `stepOnset`, `clampedGate`).
The rest is our own design. -/
namespace synth.EngineLayout

/-- 8-bit mono RIFF payload byte size `count + pad + 36` (RIFF/WAVE specification).
# Examples
```osprey
print "${EngineLayout::riffSize8 (2, 0)} ${EngineLayout::riffSize8 (3, 1)}"
```
```output
38 40
```
-/
def riffSize8 (count pad : Int64) : Int64 := count + pad + 36

/-- IEEE float32 WAVEFORMATEX + fact chunk RIFF payload byte size `50 + count * 4`.
# Examples
```osprey
print "${EngineLayout::riffSizeFloat32 1} ${EngineLayout::riffSizeFloat32 2}"
```
```output
54 58
```
-/
def riffSizeFloat32 (count : Int64) : Int64 := 50 + count * 4

/-- RIFF/WAVE byte rate `rate * (channels * sampleBytes)`.
# Examples
```osprey
print "${EngineLayout::wavByteRate (48000, 2, 4)}"
```
```output
384000
```
-/
def wavByteRate (rate channels sampleBytes : Int64) : Int64 := rate * (channels * sampleBytes)

/-- End byte offset of a word-padded RIFF chunk `start + size + pad`.
# Examples
```osprey
print "${EngineLayout::waveChunkEnd (20, 16, 0)}"
```
```output
36
```
-/
def waveChunkEnd (start size pad : Int64) : Int64 := start + size + pad

/-- Expected RIFF payload byte count `total - 8` from total file length.
# Examples
```osprey
print "${EngineLayout::waveRiffPayload 44}"
```
```output
36
```
-/
def waveRiffPayload (total : Int64) : Int64 := total - 8

/-- Reinterpret unsigned 32-bit word `[0, 2^32 - 1]` as signed two's complement `[-2^31, 2^31 - 1]`.
# Examples
```osprey
print "${EngineLayout::signed32 4294967295} ${EngineLayout::signed32 5}"
```
```output
-1 5
```
-/
def signed32 (bits : Int64) : Int64 := if bits >= 2147483648 then bits - 4294967296 else bits

/-- Decoded VST worker request transport byte budget: 12 B/packet + 24 B/note + 16 B/param + 4 B/sample.
# Examples
```osprey
print "${EngineLayout::packetBytes (1, 1, 1, 1)}"
```
```output
56
```
-/
def packetBytes (packets notes params samples : Int64) : Int64 :=
  packets * 12 + notes * 24 + params * 16 + samples * 4

/-- Re-time an event offset relative to window origin `first`.
# Examples
```osprey
print "${EngineLayout::windowOffset (5, 2)}"
```
```output
3
```
-/
def windowOffset (offset first : Int64) : Int64 := offset - first

/-- Worker transport block frame count capped at 256 frames per packet.
# Examples
```osprey
print "${EngineLayout::chunkCap256 64} ${EngineLayout::chunkCap256 512}"
```
```output
64 256
```
-/
def chunkCap256 (remaining : Int64) : Int64 := min remaining 256

/-- MIDI note-off sample offset `onset + gate` (MIDI 1.0).
# Examples
```osprey
print "${EngineLayout::noteOffOffset (100, 48)}"
```
```output
148
```
-/
def noteOffOffset (onset gate : Int64) : Int64 := onset + gate

/-- Formula melody step start offset `index * step`.
# Examples
```osprey
print "${EngineLayout::stepOnset (3, 6000)}"
```
```output
18000
```
-/
def stepOnset (index step : Int64) : Int64 := index * step

/-- Gate cut to its step length `min gate step` so consecutive steps never overlap.
# Examples
```osprey
print "${EngineLayout::clampedGate (8000, 6000)}"
```
```output
6000
```
-/
def clampedGate (gate step : Int64) : Int64 := min gate step

/-- Flat buffer index `frame * channels + channel` in an interleaved multichannel clip.
# Examples
```osprey
print "${EngineLayout::interleavedSlot (2, 4, 3)}"
```
```output
11
```
-/
def interleavedSlot (frame channels channel : Int64) : Int64 := frame * channels + channel

/-- Streaming limiter packed state size `27 + 3 * lookahead` floats.
# Examples
```osprey
print "${EngineLayout::limiterStorageLen 48}"
```
```output
171
```
-/
def limiterStorageLen (lookahead : Int64) : Int64 := 27 + 3 * lookahead

/-- Spectral FFT stream persistent storage `size * 5 + 4` floats.
# Examples
```osprey
print "${EngineLayout::spectralStorageLen 256}"
```
```output
1284
```
-/
def spectralStorageLen (size : Int64) : Int64 := size * 5 + 4

/-- Delay added to an earlier parallel path so both meet at `max target arrival`.
# Examples
```osprey
print "${EngineLayout::alignWait (512, 128)} ${EngineLayout::alignWait (128, 128)}"
```
```output
384 0
```
-/
def alignWait (target arrival : Int64) : Int64 := max target arrival - arrival

/-- Distance to the next 128-frame host automation grid boundary from `rem = first % 128`.
# Examples
```osprey
print "${EngineLayout::gridAlign128 0} ${EngineLayout::gridAlign128 30}"
```
```output
0 98
```
-/
def gridAlign128 (rem : Int64) : Int64 := if rem == 0 then 0 else 128 - rem

/-- Publications skipped since last read in a single-slot coalescing snapshot buffer.
# Examples
```osprey
print "${EngineLayout::coalescedSkipped (2, 0)} ${EngineLayout::coalescedSkipped (1, 1)}"
```
```output
1 0
```
-/
def coalescedSkipped (published delivered : Int64) : Int64 :=
  if published > delivered then published - delivered - 1 else 0

/-- Remaining release-tail frames after rendering `min count remaining` frames.
# Examples
```osprey
print "${EngineLayout::releaseNext (100, 64)} ${EngineLayout::releaseNext (32, 64)}"
```
```output
36 0
```
-/
def releaseNext (remaining count : Int64) : Int64 := remaining - min count remaining

/-- Positive channel/count floor `max 1 count` preventing zero divisors in frame counts.
# Examples
```osprey
print "${EngineLayout::atLeastOne 0} ${EngineLayout::atLeastOne 2}"
```
```output
1 2
```
-/
def atLeastOne (count : Int64) : Int64 := max 1 count

end synth.EngineLayout
