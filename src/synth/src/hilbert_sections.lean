/-! One all-pass section of a Hilbert pair [SYNTH-MODULES-HILBERTSECTIONS] [SYNTH-DSP-PROOFS-GENERATED]. This file is
the code: the compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/HilbertSections.lean.
Source: [Regalia, Mitra and Vaidyanathan, Proc. IEEE 76(1), 1988](https://doi.org/10.1109/5.3286); [Niemitalo, Hilbert transform pair](https://yehar.com/blog/?p=368). -/
namespace synth.HilbertSections

/-- One sample: `a² (x[n] + y[n-2]) - x[n-2]`.
# Examples
```osprey
print "${HilbertSections::passed (0.5, 1.0, 0.25, 0.0)}"
```
```output
0.0
```
-/
def passed (coefficient input older olderOutput : Float) : Float :=
  coefficient * coefficient * (input + olderOutput) - older

end synth.HilbertSections
