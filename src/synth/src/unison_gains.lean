/-! Gains of a unison's voices [SYNTH-MODULES-UNISONGAINS] [SYNTH-DSP-PROOFS-GENERATED]. This file is the code: the
compiler generates the Osprey from it.
Proofs: src/proofs/synth/exact/UnisonGains.lean.
Source: [MIDI Association, RP-036 Default Pan Formula](https://midi.org/default-pan-formula); [Puckette, Superposing Signals, §1.6](https://msp.ucsd.edu/techniques/latest/book-html/node13.html). -/
namespace synth.UnisonGains

/-- The gain of each of `voices` voices that keeps their joint power at one.
# Examples
```osprey
print "${UnisonGains::level 4.0}"
```
```output
0.5
```
-/
def level (voices : Float) : Float := 1 / Float.sqrt voices

/-- The left gain of a voice at `pan`, from -1 (left) to 1 (right), for a voice of gain `gain`.
# Examples
```osprey
print "${UnisonGains::left (-1.0, 0.5)}"
```
```output
0.5
```
-/
def left (pan gain : Float) : Float := Float.cos ((pan + 1) * 0.7853981633974483) * gain

/-- The right gain of a voice at `pan`.
# Examples
```osprey
print "${UnisonGains::right (-1.0, 0.5)}"
```
```output
0.0
```
-/
def right (pan gain : Float) : Float := Float.sin ((pan + 1) * 0.7853981633974483) * gain

end synth.UnisonGains
