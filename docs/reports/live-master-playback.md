# Live Master playback profile

[DAW-TRANSPORT-LIVE] [DAW-TRANSPORT-OVERLOAD] [SYNTH-RENDER-BLOCK]

On December 9, 2026, pressing Play on the stock *Broken Circuitry: Reassembly* arrangement delivered nonzero stereo Master samples for nine bars while the macOS device queue repeatedly ran empty. A later 4,096-frame GC build passed on the stock song; the saved arrangement still starved the device in a repeat run.

| Live Play run | Device frames returned | Lowest RMS across both channels and all sixteenth notes | Empty callbacks |
| --- | ---: | ---: | ---: |
| Stock arrangement, ARC, 160-frame interactive packets | 1,293,093 | 0.005316 | 2,542 |
| Saved arrangement, experimental GC build, 2,048-frame packets and revised DSP/encoder | 1,293,093 | 0.011434 | 619 |
| Stock arrangement, GC, 4,096-frame packets, paired modal scans | 1,293,093 | 0.005316 | 0 |
| Saved arrangement, same GC executable, 4,096-frame packets | 1,293,093 | 0.011434 | 145 |

These runs used Osprey 0.38.0 on macOS arm64 with an Audient iD4 output. The device received 48 kHz stereo float32. At 97.5 BPM in 4/4 the nine measured bars occupy 22.15 seconds. The returned frame count includes the release tail. Track gain settings differed between the two runs and other processes shared the CPU. The table records failures, not a controlled comparison of renderer speeds.

## Reproduce and inspect the capture

Run `make _daw-master-test` on macOS. The FerroUI self-test presses Studio’s Play button and waits for playback to stop. A tee records the PCM passed to the actual audio-device worker and its replies. The test requires both channels to exceed RMS 0.001 in every sixteenth note, sufficient frames for all nine bars, matching submitted and returned frame counts, successful drain, and zero empty callbacks. The evidence is in `target/pr-validation/vst-spectrum-*/`, including `Live-Master.wav` and `audio-device.*.out`. This capture measures the digital Master at the device boundary. The physical speaker output was not recorded.

The macOS Studio CI job runs this same test. GitHub requires its named status for every merge to main, including when the branch must be brought up to date. [Merge ruleset](https://github.com/Nimblesite/perception/rules/29089601)

## Sampled stacks and compiler reproduction

A 2 ms sampling profile of the experimental GC renderer during device playback captured 1,297 samples. The main thread traversed the playback graph, graph delay channels, list builders, and the stereo encoder. One stack contained 509 consecutive calls to the same WaveFiles.encodeStereoLoop symbol. Separate captures before and after the modal and waveguide changes matched across all 2,586,186 float32 words for the saved arrangement.

The reduced encoder benchmark emitted a native recursive call on arm64. At 131,072 frames both GC and ARC executables exited 71 with stack exhaustion. A bulk-map control printed the expected 2,097,152 characters in both modes. The live packets in this profile were 2,048 frames and the renderer completed the run. The large-input reproduction establishes stack growth independently of the observed queue underruns. The upstream issue includes both source programs, the complete emitted LLVM IR, its checksum, the compiler commands, and the native call instruction. [Osprey critical issue 507](https://github.com/Nimblesite/osprey/issues/507)

## Formal checks

The proof kernel accepted waveguideHistoryTap, stereoPacketSplit and stereoFrameAt with zero axioms on GC, ARC and WASM. These prove equivalence of the FIFO history tap at every sample, preservation of stereo words under arbitrary packet splits, and the positions of each frame’s left and right words in the serialization model. Scheduling deadlines and device delivery require the live measurement above.


The passing stock capture has PCM SHA-256 `7b78b99d34787b5df3545a8a6dff4f2ef673d4b5d592b42aa774246ff7000b12`, identical to the original failing stock capture. An independent exact-arithmetic check decoded each float32 word as an integer multiple of 2⁻¹⁴⁹. In all 288 channel-windows, one million times the sum of the squared integers exceeded the frame count times 2²⁹⁸. The minimum RMS on the left was 0.00623916 and on the right 0.00531584. Neither channel had two consecutive zero samples anywhere in those nine bars. The differing device receipts demonstrate why a correct waveform alone cannot certify uninterrupted playback.

## Device recovery after an intentional stall

A separate device-only reproduction fed 4,096-frame packets from the verified stock Master WAV directly to the production AudioQueue worker. The first 45 packets played with zero empty callbacks. After a deliberate two-second producer pause, the worker reported 184,320 frames returned and an empty queue. The next 125 precomputed packets contained 10.667 seconds of audio, yet the final drain arrived 9.025 seconds after the pause. The worker reported 35 empty callbacks, including new ones after the producer resumed. This rules out nine or more seconds of expensive synthesis as an explanation for that run: the samples were already available. It also establishes that a returned-frame receipt after starvation can advance faster than real time. The experiment did not measure the analog waveform.

## Installed Studio and device timing

The stock arrangement passed the unchanged nine-bar gate from the rebuilt bundle. Play on a copy of the saved project also passed on the installed renderer, FerroUI host and device worker. Each returned all 1,293,093 submitted stereo frames with zero empty callbacks. The minimum sixteenth-note RMS was 0.005316 on stock and 0.011434 on saved. Two earlier saved runs using the same application scheduling policy also passed. The saved PCM SHA-256 was `a980a4e544f7080a780d7acfec0db1e8302e6906100dc8593741549779400c36`. The baseline hosted macOS job had 1,132 empty callbacks. [Failing CI run and artifacts](https://github.com/Nimblesite/perception/actions/runs/48265993927/job/148174014085)

Rendering the same 26.94 seconds of saved audio took 7.622 CPU seconds after the graph and Hilbert changes, down from 16.111, with all 2,586,186 sample words unchanged. The device primes two 4,096-frame packets (171 ms of audio). The uninterrupted device-only control took 11.059 seconds to drain 11.008 seconds of queued samples, with zero empty callbacks.

A separate 4,481,289-frame run from saved beat 12 first starved near beat 120 of the run and finished with 64 empty callbacks. This longer failure occurred even though nine bars passed. Splitting the final two packets removes a distinct 265-frame tail hazard. The Osprey kernel verified the balanced packet sizes and frame conservation for a quotient and its one-bit remainder on GC, ARC and WASM with zero axioms. An exhaustive integer check covered all 4,095 tail lengths in the split branch.

The 32 MiB GC setting reduced collections during a dense four-beat render from 1,344 to 275, user CPU time from 2.84 s to 2.33 s, and increased peak RSS from 47.7 MB to 98.6 MB. It applies only to the macOS live renderer. With that setting, an extended Play capture from saved beat 12 returned all 4,481,289 frames with zero empty callbacks. Every measured beat had signal on both channels (minimum RMS 0.009848 left, 0.004079 right). Applying the stock song’s sixteenth-note floor to this different start position failed in the opening rest. The unchanged CI gate starts at beat zero. The extended capture’s PCM SHA-256 was `0faa2e9427769530236c3c9da171793771b2ba910ccae7644ddb9242112068ff`.

A later installed 4,096-frame build passed stock but recorded 16 empty callbacks on saved, beginning by packet ten. The 8,192-frame build passed the unchanged saved nine-bar test three consecutive times under concurrent load. Each run returned 1,293,093 frames with minimum sixteenth-note RMS 0.011434 and zero empty callbacks. This buys device headroom at a cost of 341 ms of priming audio. All four interactive loop-switch tests passed, including a torn control update and switching after the marker. The packet proof now covers arbitrary lower and upper bounds and replayed with zero axioms on all three backends. Exhaustive arithmetic checked all 8,191 candidate tail lengths for this packet size. [Device recovery reproducer](https://github.com/Nimblesite/perception/issues/19)

### Final installed capture and silence controls

The installed 8,192-frame renderer played the saved project from beat 12 through the end. The Audient iD4 worker accepted and returned all 4,481,289 frames (93.36 s) with zero empty callbacks. The full PCM SHA-256 matched the 4,096-frame capture above. Both channels carried signal in every one of the 148 measured beats. The stock nine-bar test also passed on the installed app.

For two negative controls, a renderer wrapper preserved the packet headers, frame count, opposite channel and device handshake, and zeroed the selected float32 channel starting at beat four. The unchanged test failed at beat four and correctly named channel 0 on the first run and channel 1 on the second. The hosted macOS gate previously failed with 1,132 underruns and subsequently passed with zero. [Hosted passing job](https://github.com/Nimblesite/perception/actions/runs/48269446522/job/148185817674) · [PR evidence](https://github.com/Nimblesite/perception/pull/18#issuecomment-7546582460)

## Release-candidate device underrun

The required macOS gate rejected commit `7953b67`. Its 1,293,093 stereo frames matched the passing stock capture byte for byte (PCM SHA-256 `7b78b99d34787b5df3545a8a6dff4f2ef673d4b5d592b42aa774246ff7000b12`). The quietest sixteenth-note window had RMS 0.00531584148. The same commit passed locally with zero empty callbacks. [Hosted failure](https://github.com/Nimblesite/perception/actions/runs/48284780100/job/148238798944) · [Master WAV and 159 receipts](https://github.com/Nimblesite/perception/actions/runs/48284780100/artifacts/16273573246)

| Device receipt, zero-based | Accepted frames | Returned frames | Queued frames | Empty callbacks |
| --- | ---: | ---: | ---: | ---: |
| 27 | 229,376 | 196,608 | 32,768 | 0 |
| 28 | 237,568 | 229,376 | 8,192 | 1 |
| 29 | 245,760 | 229,376 | 16,384 | 1 |
| 158 (drained) | 1,293,093 | 1,293,093 | 0 | 1 |

All four queued packets returned between receipts 27 and 28. This places the underrun 4.779 seconds into the audio, well before the final packet. The receipts give frame counts without wall-clock timestamps. On the local GC producer with a 32 MiB heap and immediate control acknowledgments, packet 28 took 49.9 ms. Packets 24–31 ranged from 33.0 to 85.6 ms. These measurements leave the cause of the hosted gap open.

A controlled test used the production GC renderer and the real AudioQueue worker for the first 12 beats. A relay held device receipt 27 for 760 ms while the worker continued to play. On `7953b67` receipt 28 showed exactly the hosted failure signature: 229,376 returned, 8,192 queued, one empty callback. On `803c4d0` the identical stall yielded 204,800 returned, 32,768 queued, zero empty callbacks at receipt 28. Both runs drained all 586,229 frames. This experiment demonstrates a sufficient cause of the observed underrun. The hosted artifacts do not timestamp the producer, worker and relay separately.

Studio now grants one credit when its device pipeline opens so that synthesis of the next packet can overlap acceptance of the preceding one. Only device receipts replenish that credit, and only receipts update the playback clock. The added pipeline journey withholds the third receipt until the fourth packet arrives. The previous pipeline waited indefinitely. The new one finished with the expected 1,280-frame receipt and propagated renderer and device failures in the existing controls. The unchanged nine-bar Play gate also passed on the rebuilt app, returning 1,293,093 frames at minimum RMS 0.00531584148 with zero empty callbacks.
