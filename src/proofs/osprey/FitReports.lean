import Graphs
import Faults
/- A theorem about FitReports in src/synth/src/parameters.ospml: a fitted patch is scored on a clip the fit never saw. -/
open Osprey
namespace synth

--! type FitReference
--! type FitConfig
--! type FitResult
--! type FitReport
--? Ranges::lengthWithin : String → Int → Int → Bool
--? Ranges::normalised : List Flt → Bool
--? Ffts::valid : Int → Bool
--? Fitting::fit : Graph → FitConfig → List Flt → Result FitResult Fault
--? Fitting::spectrum : List Flt → Result (List Flt) Fault
--? Fitting::evaluate : Graph → FitConfig → List Flt → List Flt → Result FitCandidate Fault
--! FitReports::labelled (source : FitSource) : Bool
--! FitReports::valid (reference : FitReference) : Bool
--! FitReports::distinct (training : FitReference) (evaluation : FitReference) : Bool
--! FitReports::report (graph : Graph) (config : FitConfig) (training : FitSource) (evaluation : FitReference) (result : FitResult) : Result (FitReport FitConfig FitResult) Fault
--! FitReports::fit (graph : Graph) (config : FitConfig) (training : FitReference) (evaluation : FitReference) : Result (FitReport FitConfig FitResult) Fault

/-- A clip with a name and a licence of 1 to 256 characters, at 48 kHz, of a length the FFT takes, and within full scale. -/
def Usable (clip : FitReference) : Prop :=
  Ranges.lengthWithin clip.source.identifier 1 256 = true ∧ Compared.atMost 1 (length clip.source.licence) = true ∧
  Compared.atMost (length clip.source.licence) 256 = true ∧ (clip.source.sampleRate == 48000) = true ∧
  Ffts.valid (length clip.samples) = true ∧ Ranges.normalised clip.samples = true

/-- [SYNTH-MODULES-FITREPORTS] A report comes only from two usable clips with different names and different sound. The fit is given the training
    clip alone, and the score is the winning settings measured on the spectrum of the other clip; the report names both clips as they were given,
    and the method and licence it was made with. -/
theorem theScoreIsFromAClipTheFitNeverSaw (graph : Graph) (config : FitConfig) (training evaluation : FitReference) (report : FitReport FitConfig FitResult)
    (h : FitReports.fit graph config training evaluation = .Success report) :
    Usable training ∧ Usable evaluation ∧ (training.source.identifier != evaluation.source.identifier) = true ∧
    (training.samples == evaluation.samples) = false ∧
    Fitting.fit graph config training.samples = .Success report.result ∧
    (∃ powers score, Fitting.spectrum evaluation.samples = .Success powers ∧
      Fitting.evaluate graph config powers report.result.best.values = .Success score ∧ report.evaluationLoss = score.loss) ∧
    report.training = training.source ∧ report.evaluation = evaluation.source ∧ report.config = config ∧
    report.algorithm = "osprey-synth/log-spectrum-es-v1" ∧ report.algorithmLicence = "MIT" := by
  have usable : ∀ clip, FitReports.valid clip = true → Usable clip := by
    intro clip h
    have ⟨a, scale⟩ := both (a := _ && _) h
    have ⟨labels, size⟩ := both (a := FitReports.labelled _) a
    have ⟨b, rate⟩ := both (a := _ && _) labels
    have ⟨c, most⟩ := both (a := _ && _) b
    have ⟨name, least⟩ := both c
    exact ⟨name, least, most, rate, size, scale⟩
  unfold FitReports.fit at h
  cases good : (FitReports.valid training && FitReports.valid evaluation) with
  | false => rw [good] at h; exact Result.noConfusion h
  | true =>
    rw [good] at h; dsimp only at h
    cases apart : FitReports.distinct training evaluation with
    | false => rw [apart] at h; exact Result.noConfusion h
    | true =>
      rw [apart] at h; dsimp only at h
      have ⟨names, sounds⟩ := both apart
      have differ : (training.samples == evaluation.samples) = false := by
        cases same : (training.samples == evaluation.samples) with
        | false => rfl
        | true => exact Bool.noConfusion ((show ((training.samples == evaluation.samples) == false) = true from sounds).symm.trans (by rw [same]))
      cases fitted : Fitting.fit graph config training.samples with
      | Error _ => rw [fitted] at h; exact Result.noConfusion h
      | Success result =>
        rw [fitted] at h
        have h : FitReports.report graph config training.source evaluation result = .Success report := h
        unfold FitReports.report at h
        cases heard : Fitting.spectrum evaluation.samples with
        | Error _ => rw [heard] at h; exact Result.noConfusion h
        | Success powers =>
          rw [heard] at h
          have h : Outcomes.mapped (Fitting.evaluate graph config powers result.best.values) _ = .Success report := h
          cases scored : Fitting.evaluate graph config powers result.best.values with
          | Error _ => rw [scored] at h; exact Result.noConfusion h
          | Success score =>
            rw [scored] at h; cases h
            exact ⟨usable _ (both good).1, usable _ (both good).2, names, differ, rfl, ⟨powers, score, rfl, scored, rfl⟩, rfl, rfl, rfl, rfl, rfl⟩

end synth
