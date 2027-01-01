# Oscillators and instruments [SYNTH-ADVANCED-PHASE] [SYNTH-ADVANCED-TABLES]

Phase shaping, wavetables and additive partials, and the instruments built on them.

↑ [All synth modules](README.md)

### PhaseMath [SYNTH-MODULES-PHASEMATH]

The formulas that bend an oscillator's phase: a window that closes at both ends of a cycle, phase distortion around a breakpoint, and wave pulses. Mixing an operator's last two samples for feedback, and changing its frequency in a straight line, are our own design.

- **Papers:** [Smart 2025](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf), eqs. (1) and (3)–(9): the carrier, ramp, window, windowed modulation, phase distortion, wave pulse and the two-segment operator
- **Definition:** [phase_math.lean](../../../../src/synth/src/phase_math.lean), which generates the Osprey: `carrier` is eq. (1), `window` (5), `windowedPhase` (6), `distorted` (7), `pulse` (8) and `wavePulse` (9); `modulated` and `instantaneous` are our own
- **Proof:** `carrierIsSquaredWindow`, `distortsAroundTheBreakpoint`, `segmentDrivesBoth`, `pulseIsBoundedModulation`, `pulsesKeepTheirSegments`, `feedbackIsTheMean`, `sweepIsCentred` in [PhaseMath.lean](../../../../src/proofs/synth/exact/PhaseMath.lean): for every phase and breakpoint, a distorted cycle runs from 0 through ½ to 1 and mirrors, a pulse is silent at both ends and never exceeds its index, and each pulse sounds in its own segment alone; leaves out floating-point rounding and aliasing
- **Test:** [phase_journeys.ospml](../../../../src/synth/tests/phase_journeys.ospml)

### PhaseOperators [SYNTH-MODULES-PHASEOPERATORS]

One operator: a ramp is shaped (plain, distorted, windowed or with two wave pulses), takes phase modulation and feedback, and drives a cosine. It can restart on a sync edge and can run at twice the rate. Sync, feedback and the allowed ranges are our own design. It is not band-limited, so breakpoints near 0 or 1 and large indices alias.

- **Card:** PhaseOperator
- **Papers:** [Smart 2025](https://www.dafx.de/paper-archive/2025/DAFx25_paper_48.pdf), eqs. (1) and (3)–(9): the operator and its four shapes
- **Definition:** [phase_operators.ospml](../../../../src/synth/src/phase_operators.ospml): `shaped` picks eq. (6), (7) or (9) from `PhaseMath`, and `next` runs the ramp of eq. (3) and the carrier of eq. (1)
- **Proof:** `distortsAroundTheBreakpoint`, `pulsesKeepTheirSegments` in [PhaseMath.lean](../../../../src/proofs/synth/exact/PhaseMath.lean): the distorted and the two-pulse shape, for every phase; leaves out the running ramp, sync and the half-band filter, which have tests only
- **Test:** [phase_journeys.ospml](../../../../src/synth/tests/phase_journeys.ospml)
