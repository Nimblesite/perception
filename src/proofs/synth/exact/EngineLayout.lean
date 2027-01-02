import Order
import Formula_engine_layout
/- Theorems for src/synth/src/engine_layout.lean, whose formulas the engine runs on 64-bit whole numbers.
   They hold in every ordered field, so for every whole number too, as long as no result passes 64 bits.
   Sources:
   - RIFF/WAVE specification (payload sizes, byte rate, word-padded chunks).
   - MIDI 1.0 Detailed Specification (note-on and note-off order). -/
open Field Exact Elementary
namespace Exact.synth.EngineLayout
variable {R : Type} [Elementary R]

private theorem p256_pos : (0 : R) < 256 := by
  have p16 : (0 : R) < 16 := by rw [show (16 : R) = 4 * 4 by ring]; exact mul_pos four_pos four_pos
  rw [show (256 : R) = 16 * 16 by ring]; exact mul_pos p16 p16

private theorem p128_pos : (0 : R) < 128 := by
  have p8 : (0 : R) < 8 := by rw [show (8 : R) = 2 * 4 by ring]; exact mul_pos two_pos four_pos
  rw [show (128 : R) = 8 * 8 * 2 by ring]; exact mul_pos (mul_pos p8 p8) two_pos

private theorem p2_31_pos : (0 : R) < 2147483648 := by
  have p65536 : (0 : R) < 65536 := by rw [show (65536 : R) = 256 * 256 by ring]; exact mul_pos p256_pos p256_pos
  have p32768 : (0 : R) < 32768 := by rw [show (32768 : R) = 256 * 128 by ring]; exact mul_pos p256_pos p128_pos
  rw [show (2147483648 : R) = 65536 * 32768 by ring]; exact mul_pos p65536 p32768

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-WAVEFILES] [SYNTH-MODULES-WAVEIMPORT]
    RIFF/WAVE specification: 8-bit RIFF payload equals total file size minus 8 (`count + pad + 44 - 8`), float32
    WAVEFORMATEX + fact payload equals `50 + 4 * count` (`58 + 4 * count - 8`), byte rate scales linearly in rate,
    channels and sample width, and chunk traversal advances monotonically. -/
theorem waveFileHeaderSizesExact (count pad rate channels sampleBytes start size : R)
    (hc : 0 ≤ count) (hp : 0 ≤ pad) (hs : 0 ≤ size) :
    riffSize8 count pad = waveRiffPayload (count + pad + 44) ∧
    riffSize8 (0 : R) 0 = 36 ∧ riffSize8 (1 : R) 1 = 38 ∧
    riffSizeFloat32 count = waveRiffPayload (58 + count * 4) ∧
    riffSizeFloat32 (0 : R) = 50 ∧ riffSizeFloat32 (1 : R) = 54 ∧
    wavByteRate rate channels sampleBytes = rate * channels * sampleBytes ∧
    wavByteRate (48000 : R) 2 4 = 384000 ∧
    start ≤ waveChunkEnd start size pad ∧
    waveChunkEnd start 0 0 = start ∧
    waveChunkEnd start 16 1 = start + 17 ∧
    waveRiffPayload (count + 8) = count ∧
    0 ≤ riffSize8 count pad ∧ 50 ≤ riffSizeFloat32 count := by
  have h36 : (0 : R) ≤ 36 := by rw [show (36 : R) = 6 * 6 by ring]; exact square_nonneg 6
  unfold riffSize8 riffSizeFloat32 wavByteRate waveChunkEnd waveRiffPayload
  exact ⟨by ring, by ring, by ring, by ring, by ring, by ring, by ring, by ring,
    le_by (add_nonneg hs hp) (by ring), by ring, by ring, by ring,
    add_nonneg (add_nonneg hc hp) h36, le_by (mul_nonneg _ _ hc (le_of_lt four_pos)) (by ring)⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-PCMWORDS]
    Two's complement: a 32-bit word `[0, 2^32 - 1]` reads as the one number in `[-2^31, 2^31 - 1]` that differs from it
    by `0` or by `2^32`; `2^31`, the first word past the top, is the lowest number. -/
theorem signed32IsTwosComplement (bits : R) (hb0 : 0 ≤ bits) (hb1 : bits < 4294967296) :
    -2147483648 ≤ signed32 bits ∧ signed32 bits < 2147483648 ∧
    (signed32 bits = bits ∨ signed32 bits = bits - 4294967296) ∧
    signed32 (2147483648 : R) = -2147483648 := by
  have h2_31 := p2_31_pos (R := R)
  have edge : signed32 (2147483648 : R) = -2147483648 := by
    unfold signed32; rw [if_pos (le_refl (2147483648 : R))]; ring
  unfold signed32 at *
  by_cases hhi : bits ≥ 2147483648
  · rw [if_pos hhi]
    exact ⟨le_by (sub_nonneg hhi) (by ring), lt_by (add_pos (sub_pos hb1) (le_of_lt h2_31)) (by ring), Or.inr rfl, edge⟩
  · rw [if_neg hhi]
    exact ⟨le_by (add_nonneg hb0 (le_of_lt h2_31)) (by ring), lt_of_not_le _ _ hhi, Or.inl rfl, edge⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-HOSTPACKETS]
    Worker transport: `packetBytes` matches the exact 12/24/16/4-byte wire widths, `windowOffset` undoes
    origin shift and preserves event order, and `chunkCap256` stays in `[1, 256]` without overshooting `remaining`. -/
theorem hostPacketTransportAndWindowOrder (packets notes params samples first rel o1 o2 remaining : R)
    (hp : 0 ≤ packets) (hn : 0 ≤ notes) (hm : 0 ≤ params) (hs : 0 ≤ samples)
    (ho : o1 ≤ o2) (hr : 1 ≤ remaining) :
    0 ≤ packetBytes packets notes params samples ∧
    packetBytes (1 : R) 0 0 0 = 12 ∧ packetBytes (0 : R) 1 0 0 = 24 ∧
    packetBytes (0 : R) 0 1 0 = 16 ∧ packetBytes (0 : R) 0 0 1 = 4 ∧
    windowOffset (first + rel) first = rel ∧
    windowOffset o1 first ≤ windowOffset o2 first ∧
    1 ≤ chunkCap256 remaining ∧ chunkCap256 remaining ≤ 256 ∧ chunkCap256 remaining ≤ remaining ∧
    chunkCap256 (64 : R) = 64 ∧ chunkCap256 (300 : R) = 256 := by
  have p12 : (0 : R) ≤ 12 := by rw [show (12 : R) = 3 * 4 by ring]; exact mul_nonneg _ _ (le_of_lt three_pos) (le_of_lt four_pos)
  have p16 : (0 : R) ≤ 16 := by rw [show (16 : R) = 4 * 4 by ring]; exact square_nonneg 4
  have p24 : (0 : R) ≤ 24 := by rw [show (24 : R) = 2 * 12 by ring]; exact mul_nonneg _ _ (le_of_lt two_pos) p12
  have p255 : (0 : R) ≤ 255 := by
    rw [show (255 : R) = 15 * 15 + 5 * 5 + 2 * 2 + 1 by ring]
    exact add_nonneg (add_nonneg (add_nonneg (square_nonneg 15) (square_nonneg 5)) (square_nonneg 2)) zero_le_one
  have p192 : (0 : R) ≤ 192 := by rw [show (192 : R) = 12 * 16 by ring]; exact mul_nonneg _ _ p12 p16
  have p44 : (0 : R) ≤ 44 := by rw [show (44 : R) = 6 * 6 + 2 * 2 + 2 * 2 by ring]; exact add_nonneg (add_nonneg (square_nonneg 6) (square_nonneg 2)) (square_nonneg 2)
  have h1_256 : (1 : R) ≤ 256 := le_by p255 (by ring)
  have h64 : (64 : R) ≤ 256 := le_by p192 (by ring)
  have h300 : (256 : R) ≤ 300 := le_by p44 (by ring)
  unfold packetBytes windowOffset chunkCap256
  exact ⟨add_nonneg (add_nonneg (add_nonneg (mul_nonneg _ _ hp p12) (mul_nonneg _ _ hn p24))
      (mul_nonneg _ _ hm p16)) (mul_nonneg _ _ hs (le_of_lt four_pos)),
    by ring, by ring, by ring, by ring, by ring,
    le_by (sub_nonneg ho) (by ring),
    le_min_of hr h1_256, min_le_r _ _, min_le_l _ _,
    min_eq_l h64, min_eq_r h300⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-MIDICLIPS]
    MIDI 1.0 event ordering: every positive gate places note-off strictly after note-on, and clamping each step's gate
    to `step` guarantees step `i`'s note-off lands at or before step `i + 1`'s note-on with zero overlap. -/
theorem midiEventsStayOrdered (onset gate idx step : R) (hg : 0 < gate) (hs : 0 < step) :
    onset < noteOffOffset onset gate ∧
    noteOffOffset onset 0 = onset ∧
    stepOnset 0 step = 0 ∧
    stepOnset (idx + 1) step = stepOnset idx step + step ∧
    0 < clampedGate gate step ∧
    clampedGate gate step ≤ gate ∧ clampedGate gate step ≤ step ∧
    noteOffOffset (stepOnset idx step) (clampedGate gate step) ≤ stepOnset (idx + 1) step := by
  have hc_pos : 0 < clampedGate gate step := by
    unfold clampedGate
    show 0 < if gate ≤ step then gate else step
    by_cases h : gate ≤ step
    · rw [if_pos h]; exact hg
    · rw [if_neg h]; exact hs
  have hc_step : clampedGate gate step ≤ step := min_le_r _ _
  unfold noteOffOffset stepOnset
  exact ⟨lt_by hg (by ring), by ring, by ring, by ring, hc_pos, min_le_l _ _, hc_step,
    le_by (sub_nonneg hc_step) (by ring)⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-CLIPINPUTS] [SYNTH-MODULES-CLIPLAYOUTS] [SYNTH-MODULES-GRAPHLOOPS]
    [SYNTH-MODULES-EFFECTKERNELS] [SYNTH-MODULES-SPECTRALKERNELS]
    Interleaved sample places stay within `[0, frames * channels)` for every valid `(frame, channel)`, and the next
    frame starts after the last channel of this one. Limiter and spectral storage hold their fixed fields and grow by
    `3` and `5` floats per unit. -/
theorem interleavedLayoutAndKernelStorage (frame frames channels channel lookahead size : R)
    (hf0 : 0 ≤ frame) (hf1 : frame + 1 ≤ frames) (hc0 : 0 ≤ channel) (hc1 : channel < channels)
    (hl : 1 ≤ lookahead) (hs : 1 ≤ size) :
    0 ≤ interleavedSlot frame channels channel ∧
    interleavedSlot frame channels channel < frames * channels ∧
    interleavedSlot frame channels channel < interleavedSlot (frame + 1) channels 0 ∧
    interleavedSlot 0 channels channel = channel ∧
    30 ≤ limiterStorageLen lookahead ∧ limiterStorageLen (lookahead + 1) = limiterStorageLen lookahead + 3 ∧
    limiterStorageLen (1 : R) = 30 ∧
    9 ≤ spectralStorageLen size ∧ spectralStorageLen (size + 1) = spectralStorageLen size + 5 ∧
    spectralStorageLen (1 : R) = 9 := by
  have hch_pos : 0 < channels := le_lt hc0 hc1
  have p3 : (0 : R) ≤ 3 := le_of_lt three_pos
  have p5 : (0 : R) ≤ 5 := nat_nonneg 5
  unfold interleavedSlot limiterStorageLen spectralStorageLen
  exact ⟨add_nonneg (mul_nonneg _ _ hf0 (le_of_lt hch_pos)) hc0,
    lt_by (add_pos (sub_pos hc1) (mul_nonneg _ _ (sub_nonneg hf1) (le_of_lt hch_pos))) (by ring),
    lt_by (sub_pos hc1) (by ring), by ring,
    le_by (mul_nonneg _ _ p3 (sub_nonneg hl)) (by ring), by ring, by ring,
    le_by (mul_nonneg _ _ p5 (sub_nonneg hs)) (by ring), by ring, by ring⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-HOSTED] [SYNTH-MODULES-HOSTMODULATION]
    Latency compensation wait is non-negative and aligns every arrival to `max target arrival`, while the 128-frame
    automation grid alignment stays in `[0, 127]` and completes every positive remainder to `128`. -/
theorem latencyCompensationAlignsPaths (target arrival rem : R) (hr0 : 0 ≤ rem) (hr1 : rem < 128) :
    0 ≤ alignWait target arrival ∧
    arrival + alignWait target arrival = max target arrival ∧
    alignWait target target = 0 ∧
    (arrival ≤ target → alignWait target arrival = target - arrival) ∧
    gridAlign128 (0 : R) = 0 ∧
    (0 < rem → rem + gridAlign128 rem = 128) ∧
    0 ≤ gridAlign128 rem ∧ gridAlign128 rem < 128 := by
  have h128 := p128_pos (R := R)
  have hg : 0 ≤ gridAlign128 rem ∧ gridAlign128 rem < 128 := by
    unfold gridAlign128
    by_cases hz : (rem == 0) = true
    · rw [if_pos hz]; exact ⟨le_refl 0, h128⟩
    · rw [if_neg hz]
      have rne : rem ≠ 0 := fun e => hz ((beq_iff rem 0).2 e)
      have rpos : 0 < rem := lt_of_le_ne hr0 rne.symm
      exact ⟨sub_nonneg (le_of_lt hr1), lt_by rpos (by ring)⟩
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, hg.1, hg.2⟩
  · unfold alignWait; exact sub_nonneg (le_max_r _ _)
  · unfold alignWait; ring
  · unfold alignWait; rw [max_eq_l (le_refl target)]; ring
  · intro h; unfold alignWait; rw [max_eq_l h]
  · unfold gridAlign128; rw [if_pos ((beq_iff (0 : R) 0).2 rfl)]
  · intro rpos; unfold gridAlign128
    have hnz : ¬ ((rem == 0) = true) := fun k => ne_of_lt rpos ((beq_iff rem 0).1 k)
    rw [if_neg hnz]; ring

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-SNAPSHOTSLOTS] [SYNTH-MODULES-LIFECYCLES]
    Snapshot coalescing skips `0` when caught up or one publication ahead and `published - delivered - 1` otherwise,
    while release-tail stepping never underflows below `0` and reaches `0` once `count ≥ remaining`. -/
theorem snapshotCoalescingAndLifecycleTail (published delivered remaining count : R)
    (hr : 0 ≤ remaining) (hc : 0 ≤ count) :
    coalescedSkipped delivered delivered = 0 ∧
    coalescedSkipped (delivered + 1) delivered = 0 ∧
    (delivered < published → coalescedSkipped published delivered + 1 = published - delivered) ∧
    (delivered + 1 ≤ published → 0 ≤ coalescedSkipped published delivered) ∧
    0 ≤ releaseNext remaining count ∧ releaseNext remaining count ≤ remaining ∧
    (count ≤ remaining → releaseNext remaining count = remaining - count) ∧
    (remaining ≤ count → releaseNext remaining count = 0) := by
  have h01 : delivered < delivered + 1 := lt_by one_pos (by ring)
  unfold coalescedSkipped releaseNext
  refine ⟨by rw [if_neg (fun k => not_le_of_lt _ _ k (le_refl delivered))],
    by rw [if_pos h01]; ring,
    fun h => by rw [if_pos h]; ring,
    fun h => by rw [if_pos (lt_le h01 h)]; exact le_by (sub_nonneg h) (by ring),
    sub_nonneg (min_le_r _ _),
    le_by (le_min_of hc hr) (by ring),
    fun h => by rw [min_eq_l h],
    fun h => by rw [min_eq_r h]; ring⟩

/-- [SYNTH-MODULES-ENGINELAYOUT] [SYNTH-MODULES-RESOURCES]
    The resource channel floor stays at least `1`, so nothing divides by zero, and keeps every count `≥ 1`. -/
theorem countFloorIsPositive (count : R) :
    1 ≤ atLeastOne count ∧
    (count ≤ 1 → atLeastOne count = 1) ∧
    (1 ≤ count → atLeastOne count = count) := by
  unfold atLeastOne
  exact ⟨le_max_l _ _, fun h => max_eq_l h, fun h => max_eq_r h⟩

end Exact.synth.EngineLayout
