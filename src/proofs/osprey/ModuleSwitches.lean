import Graphs
/- A theorem about src/synth/src/module_switches.ospml: what a module that is off does to the sound. -/
open Osprey
namespace synth

--? GraphLoops::isLooped : Prepared → Node → Bool
--! ModuleSwitches::carries (n : Node) : Bool
--! ModuleSwitches::offSamples (plan : Prepared) (n : Node) (samples : List Flt) : List Flt

/-- [SYNTH-MODULES-MODULESWITCHES] Of the modules themselves: an oscillator, a grain cloud, a channel route, a splitter or a joiner that is off is
    silent, and a filter, a gain, a delay or a reverb outside a loop hands on what it was given. -/
theorem anEffectThatIsOffIsBypassed (plan : Prepared) (n : Node) (samples : List Flt) :
    (n.processor = .Oscillator ∨ n.processor = .Split ∨ n.processor = .Join ∨ (∃ map, n.processor = .Route map) ∨
      (∃ sound grains seed, n.processor = .Granular sound grains seed) →
      ModuleSwitches.offSamples plan n samples = samples.map fun _ => Flt.lit 0 0) ∧
    (n.processor = .Filter ∨ n.processor = .Amplifier ∨ n.processor = .Reverb ∨ (∃ count, n.processor = .Delay count) →
      GraphLoops.isLooped plan n = false → ModuleSwitches.offSamples plan n samples = samples) := by
  unfold ModuleSwitches.offSamples ModuleSwitches.carries
  refine ⟨fun h => ?_, fun h open_ => ?_⟩
  · rcases h with h | h | h | ⟨_, h⟩ | ⟨_, _, _, h⟩ <;> rw [h] <;> rfl
  · rcases h with h | h | h | ⟨_, h⟩ <;> rw [h, open_] <;> rfl

--! ModuleSwitches::switchedOff (n : Node) : Bool
--? WaveMath::panGain : Flt → Flt → Flt → Flt
--! ModuleSwitches::panAt (n : Node) (channels : Int) (lane : Int) (pan : Flt) : Flt

/-- [SYNTH-MODULES-MODULESWITCHES] A module is off exactly when one of its parameters is an `enabled` switch at 0, and one without such
    a switch is always on. A panner that is off hands its input on at full level. A module that only passes sound through, or that sits
    in a feedback loop, goes silent for the same number of samples; any other one passes its input untouched. -/
theorem offMeansSilentOrUntouched (plan : Prepared) (n : Node) (samples : List Flt) (channels lane : Int) (pan : Flt) (room : Indexable n.parameters) :
    (matching (fun p => p.key == "enabled" && p.initial == Flt.lit 0 0) n.parameters = 0 → ModuleSwitches.switchedOff n = false) ∧
    (∀ more, matching (fun p => p.key == "enabled" && p.initial == Flt.lit 0 0) n.parameters = more + 1 → ModuleSwitches.switchedOff n = true) ∧
    (ModuleSwitches.switchedOff n = true → ModuleSwitches.panAt n channels lane pan = Flt.lit 1 0) ∧
    (ModuleSwitches.switchedOff n = false → ModuleSwitches.panAt n channels lane pan = WaveMath.panGain (toFloat channels) (toFloat lane) pan) ∧
    (ModuleSwitches.carries n = false → GraphLoops.isLooped plan n = false → ModuleSwitches.offSamples plan n samples = samples) ∧
    (ModuleSwitches.carries n = true ∨ GraphLoops.isLooped plan n = true →
      ModuleSwitches.offSamples plan n samples = List.replicate samples.length (Flt.lit 0 0)) := by
  refine ⟨fun h => ?_, fun more h => ?_, fun h => ?_, fun h => ?_, fun a b => ?_, fun h => ?_⟩
  · unfold ModuleSwitches.switchedOff; rw [countIsEveryMatch _ _ room, h]; rfl
  · unfold ModuleSwitches.switchedOff; rw [countIsEveryMatch _ _ room, h]; exact less_true (Nat.succ_pos more)
  · unfold ModuleSwitches.panAt; rw [h]
  · unfold ModuleSwitches.panAt; rw [h]
  · unfold ModuleSwitches.offSamples; rw [a, b]; rfl
  · have off : (ModuleSwitches.carries n || GraphLoops.isLooped plan n) = true := by
      cases h with
      | inl h => rw [h]; rfl
      | inr h => rw [h]; cases ModuleSwitches.carries n <;> rfl
    unfold ModuleSwitches.offSamples; rw [off]
    show samples.map _ = _
    clear h off
    induction samples with
    | nil => rfl
    | cons _ _ same => exact congrArg _ same

end synth
