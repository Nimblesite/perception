#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS] Replay the EXPLANATORY ONLY models and the algebra steps, then derive the production FFT, spectral-frame and
# waveshaper theorems from src/synth and src/studio, in the Osprey kernel built for gc, arc and wasm32.
# Run by `make _synth-proofs` with the released compiler in OSPREY_BIN; every theorem must PASS with no axioms.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
out="$root/target/proof/production-fft"
tools="$root/src/proofs/synth"
source="$root/src/synth/src/ffts.ospml"
math="${source%/*}/spectral_math.ospml"
arrange="$root/src/studio/src/arrange_math.ospml"
table="${source%/*}/table_math.ospml"
waves="${source%/*}/wavetables.ospml"
frames="${source%/*}/spectral_frames.ospml"
strike="${source%/*}/strike_combs.ospml"
allpass="${source%/*}/allpasses.ospml"
shaper="${source%/*}/waveshapers.ospml"
interpolation="${source%/*}/interpolation.ospml"
phase="${source%/*}/phase_operators.ospml"
phase_math="${source%/*}/phase_math.ospml"
grain="${source%/*}/grain_windows.ospml"
grain_math="${source%/*}/grain_math.ospml"
streams="${source%/*}/spectral_streams.ospml"
checker="$out/kernel/check-batch"
: "${OSPREY_BIN:?the released compiler, set by synth-proofs in scripts/make/perception.mk}"
mkdir -p "$out"
wasm_runner=$(bash "$root/scripts/proof/proof-kernel.sh" "$OSPREY_BIN" "$out/kernel")
reflector="$out/reflect/release/synth-proof-reflect"
cargo build --quiet --release --locked --manifest-path "$tools/reflect/Cargo.toml" --target-dir "$out/reflect"
reflect() {
    local file
    local bodies=()
    for file in "${source%/*}/ranges.ospml" "${source%/*}/delay_lines.ospml" "${source%/*}/fit_math.ospml" "${arrange%/*}/dial_math.ospml" "${arrange%/*}/canvas_geometry.ospml" "${arrange%/*}/timeline_geometry.ospml" "${source%/*}/voice_math.ospml" "${source%/*}/physical_math.ospml" "${source%/*}/dynamics_math.ospml" "${source%/*}/wave_math.ospml" "${source%/*}/eq_math.ospml" "$arrange" "$table" "$waves" "$math" "$source" "$frames" "$strike" "$allpass" "${source%/*}/nonlinear_math.ospml" "$shaper" "$interpolation" "$phase_math" "$phase" "$grain_math" "$grain" "$streams"; do
        if [[ "$file" == "${1:-}" ]]; then file="$out/mutant.ospml"; fi
        bodies+=("$file")
    done
    "$reflector" "${bodies[@]}" > "$out/bodies"
    awk -v body="$out/bodies" '/^-- INSERT PRODUCTION BODIES$/ {while ((getline line < body) > 0) print line; next} {print}' \
        "$tools/ProductionFft.lean.in" > "$out/ProductionFft.lean"
    cat "$tools/ProductionSpectral.lean.in" "$tools/ProductionTransform.lean.in" "$tools/ProductionWaveshaper.lean.in" "$tools/ProductionDsp.lean.in" "$tools/ProductionControl.lean.in" "$tools/ProductionDynamics.lean.in" "$tools/ProductionAudio.lean.in" >> "$out/ProductionFft.lean"
}
cd "$tools"
lake build lean4export
lean_path=$(lake env printenv LEAN_PATH)
exporter=$(lake env which lean4export)
lean_bin=$(lake env which lean)
lean() { LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" "$@"; }
cp "$tools/Synthesis.lean" "$out/Synthesis.lean"
lean -o "$out/Synthesis.olean" "$out/Synthesis.lean"
cp "$tools/Explanatory.lean" "$out/Explanatory.lean"
lean -o "$out/Explanatory.olean" "$out/Explanatory.lean"
reflect
lean -o "$out/ProductionFft.olean" "$out/ProductionFft.lean"
check_export() {
    local backend=$1 file=$2 name=$3
    if [[ "$backend" == wasm ]]; then
        # The division lemma for the supported FFT sizes exceeds Node's default Wasm call stack.
        printf '%s\t%s\n' "$file" "$name" | node --stack-size=4096 "$wasm_runner" "$checker.wasm" "$out"
    else
        printf '%s\t%s\n' "$out/$file" "$name" | "$checker.$backend"
    fi
}
# Every theorem of a module replays in the three kernels, printed under what it counts as.
replay() {
    local label=$1 module=$2 theorem=$3 backend result name="$2.$3"
    LEAN_PATH="$out:$lean_path" "$exporter" "$module" -- "$name" > "$out/$theorem.ndjson"
    for backend in gc arc wasm; do
        result=$(check_export "$backend" "$theorem.ndjson" "$name")
        echo "$label$backend $result"
        test "$result" = "PASS $name | axioms: none"
    done
}
# [SYNTH-DSP-PROOFS-EXPLANATORY] A handmade model says so, and says how it differs from the code and why it cannot
# generate it. An unmarked theorem in that file is a step another one uses.
marked=$(python3 -I "$root/scripts/proof/explanatory.py" "$tools/Explanatory.lean")
for theorem in $marked; do replay "EXPLANATORY ONLY " Explanatory "$theorem"; done
while IFS= read -r theorem; do
    [ -z "$theorem" ] || replay "STEP " Synthesis "$theorem"
done < <(sed -n 's/^theorem \([A-Za-z0-9]*\).*/\1/p' "$tools/Synthesis.lean")
for theorem in validatedTransformSchedule mixSuperposition mixPower panEqualPower panHardLeft negativeFrameRejected advertisedSizesAccepted shaperSymmetricInterval hardClipPositiveInterval tanhUpperPlateau upperClipRails wavefolderPair rotationComponents rotationUnitPower realSamplesConjugate addedDftBin grainAsrBoundarySamples grainAsrInterior windowedModulation windowedZeroIndex supportedTransformDepths transformSchedule overlapNecessary hannEnergyEighth hannEnergyQuarter delayPropagation delayFullTraversal heardTimeClamped dialMovement canvasGrabOffset macroLow macroHigh macroMonotone macroInRange envelopeSustain envelopeReleased stridedQuartet additiveSample additivePeriod rotationArithmetic butterflyHalves combinedCorrect quartetCorrect conjugateComponents conjugateTwice combinedDftBins scaledComponents scaledDftBin rotationConjugate strikeDifference strikePeriodicNull allpassStateStep allpassFactoredStep allpassTransfer allpassSteadyMagnitude shaperBypass shaperMidpoint shaperQuotient shaperIntervalAverage shaperCurvePair shaperPrimitiveOffset shaperConstantSegment interpolationEndpoints interpolationInterior interpolationWeights interpolationConstant wavePulseZeroIndices phasePulse wavePulseSegments grainHannEndpoints grainHannInterior grainHannBoundarySamples overlapNormalization overlapReconstructs svfConservation svfBandpassCircuit svfLowpassCircuit svfIntegratorEquilibrium svfIntegratorInvolution householderInvolution householderEnergyPreserving schroederAllpassClosedForm dampEndpointsAndDc dcBlockRejectsDc hilbertZeroCoeff shiftedQuadratureAxes coupledEnergyDecay lossDcAndBrightness waveguideDelayIdentity compressorBelowKnee compressorAboveKnee compressorLowerKneeJoin compressorUpperKneeJoin compressorMakeupUnity dynamicsEndpoints monoDownmixIdentities mixerLinearity playbackRateUnity panGainStereoLeft eqBellUnity eqAllPassMirror eqNotchSymmetric eqBandPassZeros eqFirstOrderComplementary eqTiltUnity timelineLaneStep timelineMeterEndpoints eqFlatUnity onePoleEquilibrium balanceCentreUnity excerptShiftInvariant heardSecondsStalled builtInVoiceSustain passBeatAndRangeEnd rangesWithinBounds rangesWithinOrZero rangesAudioRate rangesFinite fitClipBounds fitNormaliseRoundtrip fitLogarithmicEndpoints eqSecondOrderZeros dynamicsMeanSquareEquilibrium timelineRollBounds dynamicsExpansionGate dynamicsSmoothedDetector dynamicsParallelBlend dynamicsLimiterRequired dynamicsMovingAverageSteady dynamicsLimiterCeilingGuard dynamicsInstantCoefficient dynamicsProgrammedAndHeld dynamicsTapStepAndMac eqTdf2SteadyState spectralBandGain spectralFormantAndEnvelope spectralLogBlendEndpoints spectralPeakOffsetSymmetry spectralPolarOrthogonal tableNyquistFadeGuard tableCountGainFade tableStiffRatioAndTilt tableParityAndPeakSafe tableSquareEvenZerosAndOctave eqShelfUnity eqResponseDcAndNyquist eqAlphaAndAmplitude waveshaperZeroAndLowerRails nonlinearDcCoeffUnity physicalPitchInBandGuard physicalDecayAndOmega waveSecondsExact spectralDonorWeightBounds spectralBinAndHopAdvance grainEqualPowerPan grainDensityGuard grainUniformEndpoints grainSpreadClamps grainWeightedAndPlaced phaseCarrierPolarity phaseModulatedPassAndAverage phaseInstantaneousZero; do replay "" ProductionFft "$theorem"; done

# Feed real source edits through the same parser. A syntax/translation error
# is an infrastructure failure; only rejection at the named theorem counts.
reject_edit() {
    local theorem=$1 rewrite=$2 input=${3:-$source}
    sed "$rewrite" "$input" > "$out/mutant.ospml"
    if cmp -s "$input" "$out/mutant.ospml"; then
        echo "mutation did not change $input" >&2
        return 1
    fi
    reflect "$input"
    if lean "$out/ProductionFft.lean" > "$out/rejected.log" 2>&1; then
        echo "accepted broken production $theorem" >&2
        return 1
    fi
    local start end
    start=$(grep -n "^theorem $theorem " "$out/ProductionFft.lean" | cut -d: -f1)
    end=$(awk -v start="$start" 'NR > start && /^(theorem |end )/ {print NR; exit}' "$out/ProductionFft.lean")
    awk -F: -v start="$start" -v end="$end" '/ProductionFft.lean:[0-9]+:[0-9]+: error:/ && $2 >= start && $2 < end { rejected=1 } END {exit !rejected}' "$out/rejected.log"
    echo "REJECT $theorem production mutation"
}
reject_edit negativeFrameRejected 's/listContains sizes size/listContains sizes 64/'
reject_edit advertisedSizesAccepted 's/listContains sizes size/listContains [] size/'
reject_edit shaperSymmetricInterval 's/x \* x \* x \* x \/ 12.0/x * x * x \/ 12.0/' "${source%/*}/nonlinear_math.ospml"
reject_edit hardClipPositiveInterval 's/false => a - 0.5/false => a * 0.5/' "${source%/*}/nonlinear_math.ospml"
reject_edit tanhUpperPlateau 's/clamped (x, (-20.0), 20.0)/clamped (x, (-20.0), x)/' "${source%/*}/nonlinear_math.ospml"
reject_edit upperClipRails 's/match x >= 1.0/match x <= 1.0/' "${source%/*}/nonlinear_math.ospml"
reject_edit wavefolderPair 's/0.6366197723675814/0.6366197723675815/' "${source%/*}/nonlinear_math.ospml"
reject_edit rotationComponents 's/re \* re + im \* im/re * re - im * im/' "$math"
reject_edit rotationComponents 's/unitised (im, magnitude/unitised (re, magnitude/' "$math"
reject_edit realSamplesConjugate 's/im = 0.0 - value.im/im = value.im/'
reject_edit butterflyHalves 's/im = e.im + SpectralMath::productIm/im = e.im - SpectralMath::productIm/'
reject_edit grainAsrBoundarySamples 's/age >= duration - 1.0/age > duration - 1.0/' "$grain_math"
reject_edit grainAsrInterior 's/floatDiv (duration - 1.0 - age, release/floatDiv (duration - 1.0 - age, attack/' "$grain_math"
reject_edit phasePulse 's/sin (3.141592653589793 \* t)/cos (3.141592653589793 * t)/' "$phase_math"
reject_edit windowedModulation 's/6.283185307179586 \* ratio \* phase/6.283185307179586 * phase * ratio/' "$phase_math"
reject_edit supportedTransformDepths 's/2048, 4096]/2048, 2048]/'
reject_edit transformSchedule 's/step = satAdd stride stride/step = satAdd stride 1/'
reject_edit transformSchedule 's/combined (evens, odds, size, sign)/combined (odds, evens, size, sign)/'
reject_edit hannEnergyQuarter 's/0.5 - 0.5 [*] cos/0.5 - 1.0 * cos/' "$math"
reject_edit delayPropagation 's/listAppend rest sample/listPrepend rest sample/' "${source%/*}/delay_lines.ospml"
reject_edit heardTimeClamped 's/floatDiv (returned, rate), floatDiv (accepted, rate)/floatDiv (accepted, rate), floatDiv (returned, rate)/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit dialMovement 's/abs (y - startY) >= 2.0/abs (y - startY) >= 1.0/' "${arrange%/*}/dial_math.ospml"
reject_edit canvasGrabOffset 's/= pointer - centre/= centre - pointer/' "${arrange%/*}/canvas_geometry.ospml"
reject_edit macroLow 's/low + (high - low) [*] pow (amount, exponent)/high + (high - low) * pow (amount, exponent)/' "${source%/*}/fit_math.ospml"
reject_edit macroHigh 's/low + (high - low) [*] pow/low + (low - high) * pow/' "${source%/*}/fit_math.ospml"
reject_edit macroMonotone 's/pow (amount, exponent)/pow (exponent, amount)/' "${source%/*}/fit_math.ospml"
reject_edit envelopeReleased 's/frame >= gate + release/frame >= gate + attack/' "$arrange"
reject_edit mixSuperposition 's/existing + gain [*] sample/existing + sample/' "$arrange"
reject_edit mixPower 's/existing + gain [*] sample/existing + gain * gain * sample/' "$arrange"
reject_edit panEqualPower 's/panRight pan = sin (0.7853981633974483/panRight pan = sin (0.7853981633974484/' "$arrange"
reject_edit panHardLeft 's/panLeft pan = cos (0.7853981633974483 [*] (pan + 1.0))/panLeft pan = cos (0.7853981633974483 * (pan - 1.0))/' "$arrange"
reject_edit envelopeSustain 's/attack [*] sampleRate, release [*] sampleRate/release * sampleRate, attack * sampleRate/' "$arrange"
reject_edit stridedQuartet 's/third = satAdd second stride/third = satAdd first stride/'
reject_edit stridedQuartet 's/quartet (a, b, c, d, sign))/quartet (a, c, b, d, sign))/'
reject_edit additiveSample 's/number [*] position + phase/number * phase + position/' "$table"
reject_edit additiveSample 's/h.amplitude, toFloat h.number, h.phase/h.phase, toFloat h.number, h.amplitude/' "$waves"
reject_edit rotationArithmetic 's/ar [*] br - ai [*] bi/ar * br + ai * bi/' "$math"
reject_edit rotationArithmetic 's/ar [*] bi + ai [*] br/ar * br + ai * bi/' "$math"
reject_edit rotationArithmetic 's/floatDiv (sign [*] 6.283185307179586 [*] index, size)/floatDiv (sign * 6.283185307179586 * size, index)/' "$math"
reject_edit combinedCorrect 's/=> upperBin (e, o,/=> lowerBin (e, o,/'
reject_edit combinedCorrect 's/toFloat k, toFloat size/toFloat 0, toFloat size/'
reject_edit quartetCorrect 's/re = a.re - evenRe + differenceRe/re = a.re + evenRe - sumRe/'
reject_edit conjugateComponents 's/im = 0.0 - value.im/im = value.im/'
reject_edit scaledComponents 's/im = value.im [*] gain/im = value.re * gain/' "$frames"
reject_edit strikeDifference 's/delay config + 1.0/delay config + 0.0/' "$strike"
reject_edit allpassStateStep 's/held.input - coefficient/held.input + coefficient/' "$allpass"
reject_edit allpassStateStep 's/input = input, output = value/input = held.input, output = value/' "$allpass"
reject_edit shaperMidpoint 's/current + previous/current - previous/' "$shaper"
reject_edit shaperCurvePair 's/HardCurve => NonlinearMath::hardIntegral/HardCurve => NonlinearMath::cubicIntegral/' "$shaper"
reject_edit interpolationEndpoints 's/true => b$/true => a/' "$interpolation"
reject_edit wavePulseSegments 's@phase / breakpoint, first@phase / breakpoint, second@' "$phase"
reject_edit wavePulseSegments 's/breakpoint), second/breakpoint), first/' "$phase"
reject_edit grainHannInterior 's/last = duration - 1.0/last = duration/' "$grain"
reject_edit overlapNormalization 's/8.0 [*] hop/4.0 * hop/' "$streams"
reject_edit overlapReconstructs 's/sum + value [*] scale/sum - value * scale/' "$streams"
reject_edit svfConservation 's/input - k [*] b - l/input - k * b + l/' "${source%/*}/voice_math.ospml"
reject_edit svfBandpassCircuit 's/g [*] g [*] gainOne/g * gainOne/' "${source%/*}/voice_math.ospml"
reject_edit svfLowpassCircuit 's/two + a2 [*] one + a3/two + a2 * one - a3/' "${source%/*}/voice_math.ospml"
reject_edit svfIntegratorEquilibrium 's/2.0 [*] out - held/2.0 * out + held/' "${source%/*}/voice_math.ospml"
reject_edit householderInvolution 's/value - floatDiv (2.0 [*] sum, count)/value - floatDiv (1.0 * sum, count)/' "${source%/*}/nonlinear_math.ospml"
reject_edit householderEnergyPreserving 's/value - floatDiv (2.0 [*] sum, count)/value + floatDiv (2.0 * sum, count)/' "${source%/*}/nonlinear_math.ospml"
reject_edit schroederAllpassClosedForm 's/delayed - gain [*] internal/delayed + gain * internal/' "${source%/*}/nonlinear_math.ospml"
reject_edit dampEndpointsAndDc 's/(1.0 - damping) [*] input + damping [*] previous/(1.0 - damping) * input - damping * previous/' "${source%/*}/nonlinear_math.ospml"
reject_edit dcBlockRejectsDc 's/input - previousInput + coefficient/input + previousInput + coefficient/' "${source%/*}/nonlinear_math.ospml"
reject_edit hilbertZeroCoeff 's/coefficient [*] coefficient [*] (input + olderOutput) - olderInput/coefficient * coefficient * (input + olderOutput) + olderInput/' "${source%/*}/nonlinear_math.ospml"
reject_edit shiftedQuadratureAxes 's/inPhase [*] cos (6.283185307179586 [*] phase) + quadrature/inPhase * cos (6.283185307179586 * phase) - quadrature/' "${source%/*}/nonlinear_math.ospml"
reject_edit coupledEnergyDecay 's/cosine [*] real - sine [*] imag/cosine * real + sine * imag/' "${source%/*}/physical_math.ospml"
reject_edit lossDcAndBrightness 's/0.5 [*] (1.0 - brightness)/0.5 * (1.0 + brightness)/' "${source%/*}/physical_math.ospml"
reject_edit waveguideDelayIdentity 's/floatDiv (1.0 - a, 1.0 + a)/floatDiv (1.0 - a, 2.0 + a)/' "${source%/*}/physical_math.ospml"
reject_edit compressorBelowKnee 's/2.0 [*] over < (-1.0) [*] knee/2.0 * over > (-1.0) * knee/' "${source%/*}/dynamics_math.ospml"
reject_edit compressorUpperKneeJoin 's/2.0 [*] knee/4.0 * knee/' "${source%/*}/dynamics_math.ospml"
reject_edit compressorMakeupUnity 's/(-1.0) [*] reduction/1.0 * reduction/' "${source%/*}/dynamics_math.ospml"
reject_edit monoDownmixIdentities 's/(left + right) [*] 0.5/(left - right) * 0.5/' "${source%/*}/wave_math.ospml"
reject_edit mixerLinearity 's/first [*] firstGain + second [*] secondGain/first * firstGain - second * secondGain/' "${source%/*}/wave_math.ospml"
reject_edit playbackRateUnity 's/floatDiv (sourceRate, outputRate) [*] floatDiv (targetFrequency, rootFrequency)/floatDiv (sourceRate, outputRate) + floatDiv (targetFrequency, rootFrequency)/' "${source%/*}/wave_math.ospml"
reject_edit panGainStereoLeft 's/distance >= 1.0/distance <= 1.0/' "${source%/*}/wave_math.ospml"
reject_edit eqBellUnity 's/1.0 + al [*] a/1.0 - al * a/' "${source%/*}/eq_math.ospml"
reject_edit eqAllPassMirror 's/1.0 - al, -2.0 [*] cos w, 1.0 + al/1.0 + al, -2.0 * cos w, 1.0 + al/' "${source%/*}/eq_math.ospml"
reject_edit eqBandPassZeros 's/-1.0 [*] al/1.0 * al/' "${source%/*}/eq_math.ospml"
reject_edit eqFirstOrderComplementary 's/normalised (1.0, -1.0, 0.0/normalised (1.0, 1.0, 0.0/' "${source%/*}/eq_math.ospml"
reject_edit eqTiltUnity 's/a [*] k + 1.0, 1.0 - a [*] k/a * k + 1.0, a * k - 1.0/' "${source%/*}/eq_math.ospml"
reject_edit timelineLaneStep 's/origin + index [*] height/origin - index * height/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit timelineMeterEndpoints 's/FitMath::clip (floatDiv (value, full), 0.0, 1.0) [*] width/FitMath::clip (floatDiv (value, full), 0.0, 1.0) * full/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit eqFlatUnity 's/treble [*] input + (mid - treble) [*] band/treble * input - (mid - treble) * band/' "$arrange"
reject_edit onePoleEquilibrium 's/input + coefficient [*] (previous - input)/input + coefficient * (previous + input)/' "$arrange"
reject_edit balanceCentreUnity 's/panLeft pan \/ panLeft 0.0/panLeft pan * panLeft 0.0/' "$arrange"
reject_edit excerptShiftInvariant 's/start >= first/start > first/' "$arrange"
reject_edit heardSecondsStalled 's/FitMath::clip (clock + elapsed, floatDiv (returned, rate), floatDiv (accepted, rate))/FitMath::clip (clock + elapsed, floatDiv (returned, rate), clock + elapsed)/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit builtInVoiceSustain 's/0.5 [*] velocity [*] gated/0.25 * velocity * gated/' "$arrange"
reject_edit passBeatAndRangeEnd 's/finish > start/finish >= start/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit rangesWithinBounds 's/value >= low && value <= high/value >= low || value <= high/' "${source%/*}/ranges.ospml"
reject_edit rangesWithinOrZero 's/value == 0.0 || within/value == 0.0 \&\& within/' "${source%/*}/ranges.ospml"
reject_edit rangesAudioRate 's/within (rate, 8000.0, 384000.0)/within (rate, 8000.0, 192000.0)/' "${source%/*}/ranges.ospml"
reject_edit rangesFinite 's/value == value && abs value <= 1000000.0/value == value || abs value <= 1000000.0/' "${source%/*}/ranges.ospml"
reject_edit fitClipBounds 's/match value < low/match value > low/' "${source%/*}/fit_math.ospml"
reject_edit fitNormaliseRoundtrip 's/low + value [*] (high - low)/low + value * (low - high)/' "${source%/*}/fit_math.ospml"
reject_edit fitLogarithmicEndpoints 's/low [*] pow (floatDiv (high, low), control)/high * pow (floatDiv (high, low), control)/' "${source%/*}/fit_math.ospml"
reject_edit eqSecondOrderZeros 's/(1.0 - c) \/ 2.0, 1.0 - c, (1.0 - c) \/ 2.0/(1.0 - c) \/ 2.0, 1.0 + c, (1.0 - c) \/ 2.0/' "${source%/*}/eq_math.ospml"
reject_edit dynamicsMeanSquareEquilibrium 's/alpha [*] previous + (1.0 - alpha) [*] sample [*] sample/alpha * previous - (1.0 - alpha) * sample * sample/' "${source%/*}/dynamics_math.ospml"
reject_edit timelineRollBounds 's/76.0 + FitMath::clip/76.0 - FitMath::clip/' "${arrange%/*}/timeline_geometry.ospml"
reject_edit dynamicsExpansionGate 's/(level - threshold) [*] (ratio - 1.0)/(level - threshold) * (ratio + 1.0)/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsSmoothedDetector 's/attack [*] previous + (1.0 - attack) [*] target/attack * previous - (1.0 - attack) * target/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsParallelBlend 's/dry + (wet - dry) [*] mix/dry + (dry - wet) * mix/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsLimiterRequired 's/match peak <= ceiling/match peak >= ceiling/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsMovingAverageSteady 's/previous + floatDiv (entering - leaving, window)/previous - floatDiv (entering - leaving, window)/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsLimiterCeilingGuard 's/match sample > ceiling/match sample < ceiling/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsInstantCoefficient 's/match seconds <= 0.0/match seconds >= 0.0/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsProgrammedAndHeld 's/match one < other/match one > other/' "${source%/*}/dynamics_math.ospml"
reject_edit dynamicsTapStepAndMac 's/index [*] phases + phase/index * phases - phase/' "${source%/*}/dynamics_math.ospml"
reject_edit eqTdf2SteadyState 's/s\.b1 [*] x - s\.a1 [*] y + second/s.b1 * x + s.a1 * y + second/' "${source%/*}/eq_math.ospml"
reject_edit spectralBandGain 's/frequency < low - width || frequency > high + width/frequency < low - width \&\& frequency > high + width/' "$math"
reject_edit spectralFormantAndEnvelope 's/match floatDiv (wanted, current) > 16.0/match floatDiv (wanted, current) < 16.0/' "$math"
reject_edit spectralLogBlendEndpoints 's/(1.0 - amount) [*] ln (a + 0.000000001) + amount [*] ln (b + 0.000000001)/(1.0 - amount) * ln (a + 0.000000001) - amount * ln (b + 0.000000001)/' "$math"
reject_edit spectralPeakOffsetSymmetry 's/0.5 [*] (a - c)/0.5 * (a + c)/' "$math"
reject_edit spectralPolarOrthogonal 's/export polarRe (level, phase) = level [*] cos phase/export polarRe (level, phase) = level * sin phase/' "$math"
reject_edit tableNyquistFadeGuard 's/match edge >= 0.45/match edge <= 0.45/' "$table"
reject_edit tableCountGainFade 's/match count - index >= 1.0/match count - index <= 1.0/' "$table"
reject_edit tableStiffRatioAndTilt 's/1.0 + inharmonicity [*] number [*] number/1.0 - inharmonicity * number * number/' "$table"
reject_edit tableParityAndPeakSafe 's/match gains <= 1.0/match gains >= 1.0/' "$table"
reject_edit tableSquareEvenZerosAndOctave 's/1.0 - cos (3.141592653589793 [*] number)/1.0 + cos (3.141592653589793 * number)/' "$table"
reject_edit eqShelfUnity 's/a [*] ((a + 1.0) - side [*] (a - 1.0) [*] c + r)/a * ((a + 1.0) - side * (a - 1.0) * c - r)/' "${source%/*}/eq_math.ospml"
reject_edit eqResponseDcAndNyquist 's/c0 + c1 [*] cos w + c2 [*] cos (2.0 [*] w)/c0 + c1 * cos w - c2 * cos (2.0 * w)/' "${source%/*}/eq_math.ospml"
reject_edit eqAlphaAndAmplitude 's/floatDiv (sin w, 2.0 [*] q)/floatDiv (cos w, 2.0 * q)/' "${source%/*}/eq_math.ospml"
reject_edit waveshaperZeroAndLowerRails 's/match x <= (-1.0)/match x >= (-1.0)/' "${source%/*}/nonlinear_math.ospml"
reject_edit nonlinearDcCoeffUnity 's/exp (floatDiv ((-6.283185307179586) [*] cutoff, sampleRate))/exp (floatDiv ((-6.283185307179586) + cutoff, sampleRate))/' "${source%/*}/nonlinear_math.ospml"
reject_edit physicalPitchInBandGuard 's/frequency < sampleRate [*] nyquistShare/frequency <= sampleRate * nyquistShare/' "${source%/*}/physical_math.ospml"
reject_edit physicalDecayAndOmega 's/floatDiv ((-3.0) [*] step, decay [*] sampleRate)/floatDiv ((-3.0) + step, decay * sampleRate)/' "${source%/*}/physical_math.ospml"
reject_edit waveSecondsExact 's/export seconds (frames, rate) = floatDiv (frames, rate)/export seconds (frames, rate) = floatDiv (rate, frames)/' "${source%/*}/wave_math.ospml"
reject_edit spectralDonorWeightBounds 's/match amount <= 0.4/match amount >= 0.4/' "$math"
reject_edit spectralBinAndHopAdvance 's/floatDiv (index [*] sampleRate, size)/floatDiv (index + sampleRate, size)/' "$math"
reject_edit grainEqualPowerPan 's/export leftGain pan = cos/export leftGain pan = sin/' "$grain_math"
reject_edit grainDensityGuard 's/match frames <= 0.0/match frames >= 0.0/' "$grain_math"
reject_edit grainUniformEndpoints 's/low + (high - low) [*]/low + (low - high) */' "$grain_math"
reject_edit grainSpreadClamps 's/match center - spread < low/match center - spread > low/' "$grain_math"
reject_edit grainWeightedAndPlaced 's/sample [*] amplitude [*] envelope/sample * amplitude + envelope/' "$grain_math"
reject_edit phaseCarrierPolarity 's/(-1.0) [*] cos (6.283185307179586 [*] shaped)/1.0 * cos (6.283185307179586 * shaped)/' "$phase_math"
reject_edit phaseModulatedPassAndAverage 's/feedback [*] (previous + older) \/ 2.0/feedback * (previous - older) \/ 2.0/' "$phase_math"
reject_edit phaseInstantaneousZero 's/frequency + spread [*] modulation/frequency + spread + modulation/' "$phase_math"
# A source helper must never be silently interpreted as a primitive or as a
# similarly named function from another module.
reject_binding() {
    local expected=$1
    if "$reflector" "$out/mutant.ospml" >"$out/scope.log" 2>&1; then
        echo "accepted invalid proof mapping: $expected" >&2
        return 1
    fi
    grep -Fqx "Error: \"$expected\"" "$out/scope.log"
    echo "REJECT $expected"
}
awk '{print} /^module PhaseMath$/ {print "    sin t = cos t"}' "$phase_math" > "$out/mutant.ospml"
reject_binding "module declaration shadows a reflected primitive: PhaseMath.sin"
awk '{sub(/cos \(/, "window ("); print} /^module GrainWindows$/ {print "    window t = sin t"}' "$grain" > "$out/mutant.ospml"
reject_binding "unreflected local call GrainWindows.window"
reflect

# Replay an unchanged proof certificate against a different, well-typed
# production operation. The Osprey kernel itself must reject the stale proof.
node --input-type=module - "$out" <<'JS'
import fs from "node:fs";
const dir = process.argv[2];
const rows = fs.readFileSync(dir + "/combinedCorrect.ndjson", "utf8").trimEnd().split("\n").map(JSON.parse);
const namespace = rows.find(r => r.str?.pre === 0 && r.str.str === "ProductionFft").in;
const prefix = rows.find(r => r.str?.pre === namespace && r.str.str === "Ffts").in;
function definition(name) {
    const id = rows.find(r => r.str?.pre === prefix && r.str.str === name).in;
    return rows.find(r => r.def?.name === id).def;
}
const add = definition("lowerBin"), subtract = definition("upperBin");
if (add.type !== subtract.type || add.value === subtract.value) throw Error("expected distinct butterfly operations of the same type");
subtract.value = add.value;
fs.writeFileSync(dir + "/stale.ndjson", rows.map(r => JSON.stringify(r)).join("\n") + "\n");
JS
name=ProductionFft.combinedCorrect
for backend in gc arc wasm; do
    result=$(check_export "$backend" stale.ndjson "$name")
    [[ "$result" == "FAIL $name: kernel: type mismatch:"* ]] || { echo "$result" >&2; exit 1; }
    echo "$backend REJECT stale production butterfly proof"
done
