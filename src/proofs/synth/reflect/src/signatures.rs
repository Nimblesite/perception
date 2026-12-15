type Signature = (&'static str, &'static [&'static str], &'static str);

/// Each production module the proof reads, with the signature of every function it proves.
const SIGNATURES: &[(&str, &[Signature])] = &[
    (
        "CanvasGeometry",
        &[("offset", &["α", "α"], "α"), ("shifted", &["α", "α"], "α")],
    ),
    ("DialMath", &[("moved", &["α", "α"], "α")]),
    (
        "Ranges",
        &[
            ("within", &["α", "α", "α"], "Bool"),
            ("finite", &["α"], "Bool"),
            ("withinOrZero", &["α", "α", "α"], "Bool"),
            ("audioRate", &["α"], "Bool"),
        ],
    ),
    (
        "FitMath",
        &[
            ("normalised", &["α", "α", "α"], "α"),
            ("denormalised", &["α", "α", "α"], "α"),
            ("clip", &["α", "α", "α"], "α"),
            ("macroValue", &["α", "α", "α", "α"], "α"),
            ("logarithmic", &["α", "α", "α"], "α"),
            ("logarithmicControl", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "TimelineGeometry",
        &[
            ("heardSeconds", &["α", "α", "α", "α", "α"], "α"),
            ("passBeat", &["α", "α", "α", "α"], "α"),
            ("rangeEnd", &["α", "α", "α", "α"], "α"),
            ("laneY", &["α", "α", "α"], "α"),
            ("rowY", &["α", "α"], "α"),
            ("mixY", &["α", "α"], "α"),
            ("rollXIn", &["α", "α", "α", "α"], "α"),
            ("rollX", &["α", "α", "α"], "α"),
            ("rollWidth", &["α", "α", "α", "α"], "α"),
            ("meter", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "VoiceMath",
        &[
            ("damping", &["α"], "α"),
            ("gainOne", &["α", "α"], "α"),
            ("gainTwo", &["α", "α"], "α"),
            ("gainThree", &["α", "α"], "α"),
            ("bandpass", &["α", "α", "α", "α", "α"], "α"),
            ("lowpass", &["α", "α", "α", "α", "α"], "α"),
            ("highpass", &["α", "α", "α", "α"], "α"),
            ("integrated", &["α", "α"], "α"),
        ],
    ),
    (
        "PhysicalMath",
        &[
            ("coupledCosine", &["α", "α"], "α"),
            ("coupledSine", &["α", "α"], "α"),
            ("coupledReal", &["α", "α", "α", "α", "α"], "α"),
            ("coupledImag", &["α", "α", "α", "α"], "α"),
            ("smoothing", &["α"], "α"),
            ("loss", &["α", "α", "α", "α"], "α"),
            ("allpassDelay", &["α"], "α"),
            ("loopDelay", &["α", "α", "α", "α"], "α"),
        ],
    ),
    (
        "DynamicsMath",
        &[
            ("lower", &["α", "α"], "α"),
            ("coefficient", &["α", "α"], "α"),
            ("meanSquare", &["α", "α", "α"], "α"),
            ("detected", &["α", "α", "α"], "α"),
            ("curve", &["α", "α", "α", "α"], "α"),
            ("reduction", &["α", "α", "α", "α"], "α"),
            ("expansion", &["α", "α", "α"], "α"),
            ("smoothed", &["α", "α", "α", "α"], "α"),
            ("programmed", &["α", "α"], "α"),
            ("makeup", &["α", "α", "α", "α"], "α"),
            ("blended", &["α", "α", "α"], "α"),
            ("tapPosition", &["α", "α", "α"], "α"),
            ("required", &["α", "α"], "α"),
            ("held", &["α", "α"], "α"),
            ("averaged", &["α", "α", "α", "α"], "α"),
            ("ceilinged", &["α", "α"], "α"),
            ("accumulated", &["α", "α", "α"], "α"),
            ("limitedSample", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "WaveMath",
        &[
            ("mono", &["α", "α"], "α"),
            ("mixed", &["α", "α", "α", "α"], "α"),
            ("panGain", &["α", "α", "α"], "α"),
            ("playbackRate", &["α", "α", "α", "α"], "α"),
        ],
    ),
    (
        "EqMath",
        &[
            ("normalised", &["α", "α", "α", "α", "α", "α"], "Biquad α"),
            ("bell", &["α", "α", "α"], "Biquad α"),
            ("notch", &["α", "α"], "Biquad α"),
            ("bandPass", &["α", "α"], "Biquad α"),
            ("allPass", &["α", "α"], "Biquad α"),
            ("lowPass", &["α", "α"], "Biquad α"),
            ("highPass", &["α", "α"], "Biquad α"),
            ("firstLowPass", &["α"], "Biquad α"),
            ("firstHighPass", &["α"], "Biquad α"),
            ("tilt", &["α", "α"], "Biquad α"),
            ("output", &["Biquad α", "α", "α"], "α"),
            ("firstState", &["Biquad α", "α", "α", "α"], "α"),
            ("secondState", &["Biquad α", "α", "α"], "α"),
        ],
    ),
    (
        "DelayLines",
        &[("push", &["DelayLine α", "α"], "DelayLine α")],
    ),
    (
        "ArrangeMath",
        &[
            ("gated", &["α", "α", "α", "α"], "α"),
            ("enveloped", &["α", "α", "α", "α", "α", "α"], "α"),
            ("panLeft", &["α"], "α"),
            ("panRight", &["α"], "α"),
            ("balanceLeft", &["α"], "α"),
            ("balanceRight", &["α"], "α"),
            ("bused", &["α", "α", "α"], "α"),
            ("inWindow", &["α", "α", "α"], "Bool"),
            ("shifted", &["α", "α"], "α"),
            ("operatorLevel", &["α", "α", "α", "α", "α", "α"], "α"),
            ("bowSpeed", &["α", "α", "α", "α"], "α"),
            ("onePole", &["α", "α", "α"], "α"),
            ("banded", &["α", "α", "α", "α", "α", "α"], "α"),
        ],
    ),
    (
        "PhaseMath",
        &[
            ("window", &["α"], "α"),
            ("windowedPhase", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "PhaseOperators",
        &[
            ("basePhase", &["α", "α"], "α"),
            ("pulse", &["α", "Pulse α"], "α"),
            ("shaped", &["PhaseShape α", "α"], "α"),
        ],
    ),
    ("GrainMath", &[("asr", &["α", "α", "α", "α"], "α")]),
    (
        "GrainWindows",
        &[
            ("hann", &["α", "α"], "α"),
            ("value", &["Envelope α", "Nat", "Nat"], "α"),
        ],
    ),
    ("Interpolation", &[("linear", &["α", "α", "α"], "α")]),
    (
        "NonlinearMath",
        &[
            ("clamped", &["α", "α", "α"], "α"),
            ("tanh", &["α"], "α"),
            ("hard", &["α"], "α"),
            ("cubic", &["α"], "α"),
            ("fold", &["α"], "α"),
            ("tanhIntegral", &["α"], "α"),
            ("hardIntegral", &["α"], "α"),
            ("cubicIntegral", &["α"], "α"),
            ("foldIntegral", &["α"], "α"),
            ("dcBlock", &["α", "α", "α", "α"], "α"),
            ("schroederIn", &["α", "α", "α"], "α"),
            ("schroederOut", &["α", "α", "α"], "α"),
            ("damp", &["α", "α", "α"], "α"),
            ("householder", &["α", "α", "α"], "α"),
            ("hilbert", &["α", "α", "α", "α"], "α"),
            ("shifted", &["α", "α", "α"], "α"),
            ("optionalDamp", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "Waveshapers",
        &[
            ("curve", &["Curve", "α"], "α"),
            ("integral", &["Curve", "α"], "α"),
            ("shaped", &["Shaper", "α", "α"], "α"),
        ],
    ),
    (
        "Allpasses",
        &[("next", &["α", "AllpassState α", "α"], "AllpassSample α")],
    ),
    (
        "StrikeCombs",
        &[
            ("delay", &["Strike α"], "α"),
            (
                "next",
                &["Strike α", "DelayLine α", "α"],
                "Except ops.Fault (LineSample α (DelayLine α))",
            ),
        ],
    ),
    (
        "SpectralStreams",
        &[
            ("overlapScale", &["α", "α"], "α"),
            ("overlapped", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "TableMath",
        &[
            ("harmonic", &["α", "α", "α", "α"], "α"),
            ("nyquistFade", &["α", "α"], "α"),
            ("countGain", &["α", "α"], "α"),
            ("stiffRatio", &["α", "α", "α"], "α"),
            ("tilt", &["α", "α"], "α"),
            ("parity", &["α", "α"], "α"),
            ("normalised", &["α", "α", "α"], "α"),
            ("squareAmplitude", &["α"], "α"),
            ("octaveScale", &["α", "α"], "α"),
        ],
    ),
    (
        "Wavetables",
        &[("value", &["List (Harmonic α)", "α", "α"], "α")],
    ),
    (
        "SpectralMath",
        &[
            ("power", &["α", "α"], "α"),
            ("magnitude", &["α", "α"], "α"),
            ("unitised", &["α", "α", "α"], "α"),
            ("unitRe", &["α", "α"], "α"),
            ("unitIm", &["α", "α"], "α"),
            ("hann", &["α", "α"], "α"),
            ("twiddle", &["α", "α", "α"], "α"),
            ("productRe", &["α", "α", "α", "α"], "α"),
            ("productIm", &["α", "α", "α", "α"], "α"),
            ("bandGain", &["α", "α", "α", "α"], "α"),
            ("polarRe", &["α", "α"], "α"),
            ("polarIm", &["α", "α"], "α"),
            ("formantGain", &["α", "α"], "α"),
            ("logBlend", &["α", "α", "α"], "α"),
            ("envelopeMorph", &["α", "α", "α"], "α"),
            ("peakOffset", &["α", "α", "α"], "α"),
        ],
    ),
    (
        "SpectralFrames",
        &[
            ("scaled", &["Bin α", "α"], "Bin α"),
            ("turned", &["Bin α", "Bin α"], "Bin α"),
            ("rotation", &["Bin α", "Bin α"], "Bin α"),
        ],
    ),
    (
        "Ffts",
        &[
            ("valid", &["Int"], "Bool"),
            ("incomplete", &[], "Except ops.Fault (List (Bin α))"),
            ("conjugate", &["Bin α"], "Bin α"),
            ("rotated", &["Bin α", "α"], "Bin α"),
            ("lowerBin", &["Bin α", "Bin α", "α"], "Bin α"),
            ("upperBin", &["Bin α", "Bin α", "α"], "Bin α"),
            (
                "quartet",
                &["Bin α", "Bin α", "Bin α", "Bin α", "α"],
                "List (Bin α)",
            ),
            (
                "four",
                &["List (Bin α)", "Nat", "Nat", "α"],
                "Except ops.Fault (List (Bin α))",
            ),
            (
                "combined",
                &["List (Bin α)", "List (Bin α)", "Nat", "α"],
                "List (Bin α)",
            ),
            (
                "transform",
                &["List (Bin α)", "Nat", "Nat", "Nat", "α"],
                "Except ops.Fault (List (Bin α))",
            ),
        ],
    ),
];

pub(super) fn signatures(module: &str) -> Result<&'static [Signature], String> {
    SIGNATURES
        .iter()
        .find(|(name, _)| *name == module)
        .map(|(_, found)| *found)
        .ok_or_else(|| format!("unsupported production module {module}"))
}
