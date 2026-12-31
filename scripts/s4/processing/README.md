# Saved-data S4 processing

Read dataset/dataset_v1.mat produced by run_assemble_dataset. That assembly loads
saved per-sample trials and descriptors from the prepared cohort. Inspect the
saved datacard, assembly_coverage.csv and dataset readiness before fitting.

| Runner | Purpose |
| --- | --- |
| v1_process.m | Label/status summaries, paired required-iteration values and measured outcomes |
| rate_fits.m | Warm-history convergence rates and exclusions |
| htf_analyze.m | H-T/H-F fits and calibration comparisons |
| run_calibrate_timing.m | Explicit native timing calibration |
| run_normalize_timing.m | Same-session timing normalization |

Canonical A8 labels/descriptors are exported under
analysis/full_dataset/run_write_tables/. labels_row_identity.csv retains recording
identity. dataset_v1.mat retains the full original tables. Generic duplicate CSV
exports from the dataset MAT are disabled. See [the workflow](../README.md).

## Primary and secondary H-T tables

`htf_analyze` fits H-T once and partitions the completed artifact by target.
No extra regression/bootstrap runs are introduced by these exports.

```text
data/S4/F1/state_dependence/
  ht_primary.mat                 Target: l_needed
  ht_primary_Scores.csv
  ht_primary_Comparisons.csv
  ht_secondary.mat               Target: l_needed_plus
  ht_secondary_Scores.csv
  ht_secondary_Comparisons.csv
```

Both MAT files contain `artifact`: Scores, Comparisons, matching Models,
bootstrap metadata, Target, FitSet and Source. Scores retain warm/cold, full/hard
subset, model, MAE, cohort counts and status fractions; Comparisons retain paired
improvements, bootstrap intervals and practical-effect decisions. Existing Target
columns remain; separate exports add FitSet=F1. Models retain their complete
coefficients, standardization, dropped-column mask and chosen penalties unchanged.

```matlab
saved = load(fullfile(outputFolder,"ht_primary.mat"),"artifact");
primaryScores = saved.artifact.Scores;
primaryComparisons = saved.artifact.Comparisons;
primaryModels = saved.artifact.Models;
```

Use the secondary file the same way. The combined htf_analysis/ht_tables outputs
and all H-F outputs use the documented field schema below. Separating tables does not add multi-family
fitting or resolve missing dataset/features/folds. No existing results are
rewritten until the user explicitly runs processing on a prepared dataset.

## Table dictionary and naming contract

This catalogue covers the maintained S4 prepared-cohort, processing, timing,
state-sweep and Gate A output tables. Historical copied S3b diagnostics retain
their own contracts. Names are case-sensitive. "Table rows" below describes the
observation represented by a row; "Table rows name" describes the named columns.
All scientific paths below are relative to `ecu.io.dataRoot()/S4/F1`.

**Schema change:** regenerate affected derived readiness/processing/statistical
outputs to obtain the new names. Existing MAT/CSV files keep their original schema;
there is no automatic conversion or old-name fallback. Raw recordings, A8 label
columns, descriptor definitions, numerical masks, regression and bootstrap methods
are unchanged. Fitting/processing is never run merely to update this README.

Common identities: `instance` identifies a scenario instance; `recording` identifies
one acquired trajectory; `k` identifies the selected controller launch; `start`
identifies offline warm/cold initialization. A label row is not an instance or a
recording. `TrainingRows`/`CalibrationRows` count included label rows. Lower/upper
95 fields are bootstrap interval endpoints, not bounds containing 95% of samples.

### Manifest

**TableName:** Manifest

**Purpose:** Declare source files, cohort split and build provenance for every acquired recording.

**Run file:** `preparation/run_prepare_dataset.m` -> `createRecordingManifest.m` / `validateManifest.m`.

**Used by:** `prepareDataset.m`, `runStudies.m`, `runDescriptors.m`, `assembleDataset.m`.

**Table rows:** One acquired recording.

**Saved in:** `dataset/recordings.csv`; prepared/dataset artifacts. Additional provenance columns follow the recording contract.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Instance, Split, Recording` | Scenario ID, declared training/calibration split and unique acquisition name. |
| `ReadableFile, ConfigFile, InstanceFile` | Readable signals, recorded solver configuration and scenario input paths. |
| `FrozenEvidenceFile, SampleMapFile` | Recorded problem evidence and source-index/launch mapping. |
| `DescriptorFile, RunEvidenceFile` | Optional explicit feature supplement and measured closed-loop outcome evidence. |
| `BuildIdentity` | Original recording build identity, retained as provenance. |

### AcquisitionPreparationSummary

**TableName:** AcquisitionPreparationSummary

**Purpose:** Track readable conversion without confusing file conversion with study readiness.

**Run file:** `preparation/run_prepare_acquisitions.m` -> `prepareAcquisitions.m`.

**Used by:** `createRecordingManifest.m`; operator inspection.

**Table rows:** One requested recording.

**Saved in:** `dataset/readable/readable_preparation_summary.csv` (configured output folder).

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, Instance, Split` | Acquisition identities. |
| `ReadableFile` | Converted output path. |
| `Status, Reason` | Conversion outcome and diagnostic explanation. |

### Prepared.Readiness

**TableName:** Prepared.Readiness

**Purpose:** Expose exact selected-launch coverage and preparation failures.

**Run file:** `preparation/run_prepare_dataset.m` -> `prepareDataset.m`.

**Used by:** Operator inspection; `runStudies.m` uses the accompanying Selections/Issues.

**Table rows:** One manifest recording.

**Saved in:** `dataset/prepared_dataset.mat`: artifact.Readiness.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording` | Acquisition name. |
| `SelectedLabelSamples` | Number of selected frozen launches, not warm/cold label rows. |
| `Coverage` | Reported selected-job coverage state. |
| `MissingLabelK` | Requested launch IDs absent from the prepared selection. |
| `Issue` | Preparation error, if present. |

### StudyProgress.RecordingReport

**TableName:** StudyProgress.RecordingReport

**Purpose:** Show per-recording study completion.

**Run file:** `preparation/run_studies.m` -> `runStudies.m`.

**Used by:** Operator inspection; assembly validates actual saved trials.

**Table rows:** One manifest recording.

**Saved in:** `studies/study_progress.mat`, `studies/recording_progress.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, Instance` | Source identity. |
| `Ready` | Preparation allows study execution; does not mean all trials completed. |
| `Status` | Recording-level pending/partial/completed/blocked state. |
| `PreparationIssue` | Preparation failure explanation. |

### StudyProgress.Summaries

**TableName:** StudyProgress.Summaries

**Purpose:** Track individual frozen trial reuse or execution.

**Run file:** `preparation/run_studies.m` -> `runStudies.m`.

**Used by:** Recording completion calculation in `runStudies.m`.

**Table rows:** One selected launch per per-recording table.

**Saved in:** `study_progress.mat`: artifact.Summaries cell array.

**Table rows name:**

| Column | Meaning |
|---|---|
| `k` | Declared launch ID. |
| `Status` | Saved/reused/pending trial state. |

### DescriptorProgress.Summary

**TableName:** DescriptorProgress.Summary

**Purpose:** Report descriptor creation, reuse, completeness counts and errors.

**Run file:** `analysis/offline_tools/run_s4_descriptors.m` -> `runDescriptors.m`.

**Used by:** Operator inspection; assembly reads the actual descriptor artifacts.

**Table rows:** One requested prepared recording.

**Saved in:** `descriptors/descriptor_progress_Summary.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, Split` | Source acquisition and partition. |
| `Status` | saved, reused, computed (in memory), or blocked. |
| `Samples` | Number of descriptor launch rows. |
| `DS0Complete, DS1Complete, DS2Complete` | COUNTS of availability-complete launch rows in each set, not feature counts. |
| `OutputFile, Error` | Saved artifact reference and blocking error. |

### Descriptors.Table / dataset.Descriptors

**TableName:** Descriptors.Table / dataset.Descriptors

**Purpose:** Supply named scene, launch and previous-plan predictors.

**Run file:** `analysis/offline_tools/run_s4_descriptors.m` -> `buildDescriptors.m`; exported by `run_assemble_dataset.m`.

**Used by:** `joinDescriptors.m`, `compareHT.m`, `compareHF.m`, `plotProcessing.m`.

**Table rows:** One selected launch, shared by its warm/cold label rows.

**Saved in:** `descriptors/<recording>/descriptors.mat`: artifact.Table; `dataset_v1.mat`; canonical `analysis/full_dataset/run_write_tables/descriptors.csv`. See descriptor_columns.json for the exact dynamic feature list.

**Table rows name:**

| Column | Meaning |
|---|---|
| `family, instance, recording, k` | Unique launch identity including acquisition. |
| `DS0 columns` | Scene predictors; exact membership is artifact.ColumnSets.DS0. |
| `DS1 columns` | Scene plus launch predictors; membership is ColumnSets.DS1. |
| `last_usable_iterations, last_cap_hit, last_log10_rdiag` | Prior usable-plan effort, cap flag and log residual. |
| `last_obstacle_count, last_envelope_count, last_road_count, last_input_count` | Prior usable-plan counts of noninactive constraint rows by group. |
| `activity_changes` | Recorded activity-change descriptor from the shared history builder. |
| `prediction_error_norm` | Scaled prediction-error norm using the recorded plan/timing convention. |
| `ActivityVerified` | True only for recorded_returned_solution activity; required by H-T when present. |

### Descriptors.Availability

**TableName:** Descriptors.Availability

**Purpose:** Distinguish evidence availability from finite regression eligibility.

**Run file:** `run_s4_descriptors.m` -> `buildDescriptors.m`.

**Used by:** `runDescriptors.m` progress counts; diagnostic inspection.

**Table rows:** One descriptor launch.

**Saved in:** Per-recording descriptors.mat and its Availability CSV. Regression still requires finite predictors; availability-complete does not imply fit-ready.

**Table rows name:**

| Column | Meaning |
|---|---|
| `family, instance, recording, k` | Launch identity. |
| `DS0Complete, DS1Complete, DS2Complete` | Per-row availability flags. DS2 accepts -Inf for an exactly zero logged residual. |
| `ZeroResidual` | last_log10_rdiag is -Inf, representing a zero residual. |
| `MissingFeatures` | Comma-separated unavailable DS2 columns. |

### DescriptorIdentity.EvidenceFiles / CalculationFiles

**TableName:** DescriptorIdentity.EvidenceFiles / CalculationFiles

**Purpose:** Audit cache identity inputs.

**Run file:** `descriptorIdentity.m`, called by `run_s4_descriptors.m` and `run_assemble_dataset.m`.

**Used by:** `readDescriptors.m` identity validation.

**Table rows:** One evidence or source-code file.

**Saved in:** Descriptor artifact.Identity. These are provenance tables, not predictor data.

**Table rows name:**

| Column | Meaning |
|---|---|
| `paths, hashes` | Evidence references and SHA-256 hashes in EvidenceFiles. |
| `codePaths, codeHashes` | Calculation-source references and hashes in CalculationFiles. |

### Labels

**TableName:** Labels

**Purpose:** Store required iterations, reference validity and iteration histories.

**Run file:** `preparation/run_studies.m` creates trial labels; `run_assemble_dataset.m` -> `assembleDataset.m` / S3b `writeTables.m` exports the A8 table.

**Used by:** `processDataset.m`, `rateFits.m`, `compareHT.m`, `compareHF.m`, `plotProcessing.m`.

**Table rows:** One frozen launch and offline initialization (warm/cold).

**Saved in:** `dataset_v1.mat`: artifact.Labels; canonical `labels.csv`. Authoritative A8 export columns: src/+ecu/+s3b/+reporting/writeTables.m.

**Table rows name:**

| Column | Meaning |
|---|---|
| `family, instance, split, k, t, start` | Family, scenario, partition, launch, recorded time and initialization mode. |
| `recording` | Acquisition identity in the MAT table; canonical A8 CSV retains the specified column order and uses labels_row_identity.csv for recording identity. |
| `status_online, n_iter_online, converged_online` | Solver status, executed SQP count and convergence flag for the offline online-configuration solve. |
| `ref_status, ref_route, refine_moved, branch, eps_kind` | Reference validity, construction route, refinement/branch evidence and quality-reference type. |
| `l_needed, l_needed_status` | Required iteration count including iteration zero; exact/lower_bound/unresolved classification. |
| `l_needed_plus, l_needed_plus_status` | Positive-iteration counterpart and its classification. |
| `no_hit_reason, no_hit_reason_plus, basin_flag` | No-hit explanations and basin evidence. |
| `side_1, side_2, branch_id, weakly_active` | Obstacle passing-side, branch and activity evidence. |
| `J_ref, uref_1, uref_2, uref_3` | Reference cost and three physical reference input components. |
| `eps_0 ... eps_60` | Scaled first-input error at each executed iterate; unavailable entries are NaN. |
| `rdiag_0 ... rdiag_60` | Diagnostic residual at each iterate. |
| `obs_0 ... obs_60` | Obstacle activity code at each iterate; not a physical distance. |

### LabelsRowIdentity

**TableName:** LabelsRowIdentity

**Purpose:** Preserve recording identity alongside fixed-column A8 exports.

**Run file:** `preparation/run_assemble_dataset.m` -> `assembleDataset.m`.

**Used by:** External CSV joins and traceability; internal processing uses MAT identities.

**Table rows:** One A8 label row, in the same order.

**Saved in:** `analysis/full_dataset/run_write_tables/labels_row_identity.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `instance, recording, k, start` | Full label identity. |
| `A8Row` | One-based row position in exported labels.csv. |

### AssemblyReport

**TableName:** AssemblyReport

**Purpose:** Retain assembled and preparation-blocked acquisitions.

**Run file:** `preparation/run_assemble_dataset.m` -> `assembleDataset.m`.

**Used by:** Operator review and dataset traceability.

**Table rows:** One manifest recording.

**Saved in:** `dataset/assembly_coverage.csv`; artifact.AssemblyReport.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, Split` | Acquisition and partition. |
| `Status, Reason` | assembled or blocked_preparation and explanation. |
| `OutcomeStatus` | Availability of measured closed-loop outcome evidence. |

### FeatureAvailability

**TableName:** FeatureAvailability

**Purpose:** Count nonfinite descriptor entries before label expansion.

**Run file:** `preparation/run_assemble_dataset.m` -> `assembleDataset.m`.

**Used by:** Operator diagnosis of lost fitting rows.

**Table rows:** One DS2 predictor column.

**Saved in:** `dataset/descriptor_availability.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Feature` | Predictor name. |
| `MissingLaunches` | Number of launch rows with a nonfinite value, including -Inf. This is not a count of label rows. |

### Readiness.HT

**TableName:** Readiness.HT

**Purpose:** Check that the exact-label common DS2 cohort has usable training/calibration rows and all five training folds.

**Run file:** `preparation/run_assemble_dataset.m` -> `datasetReadiness.m`.

**Used by:** Operator decision before `htf_analyze.m`; fitting recomputes its cohort.

**Table rows:** One start x target x subset combination (8 rows).

**Saved in:** `dataset/dataset_readiness_HT.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Target` | Offline initialization and required-iteration target. |
| `RestrictToLNeededPlusGE2` | True restricts the subset to l_needed_plus >= 2 for either target. |
| `TrainingRows, CalibrationRows` | Exact finite-target rows with all finite DS2 predictors and verified activity when provided. |
| `TrainingFoldCount` | Number of represented instance-fold IDs, expected 5. |
| `DescriptorRowsExcluded` | Exact finite-target rows failing descriptor completeness/activity verification, pooled across the subset. |
| `HTReadyForFitting` | Count/fold checks pass; does not certify completed fits or satisfactory predictions. |
| `Reason` | Readiness explanation. |

### Readiness.HF

**TableName:** Readiness.HF

**Purpose:** Check DS1 cohort counts and returned quality-history availability.

**Run file:** `run_assemble_dataset.m` -> `datasetReadiness.m`.

**Used by:** Operator decision before `htf_analyze.m`.

**Table rows:** One offline start mode (2 rows).

**Saved in:** `dataset/dataset_readiness_HF.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start` | warm/cold offline initialization. |
| `TrainingRows, CalibrationRows, TrainingFoldCount` | DS1-complete included label rows and represented training-fold count. |
| `DescriptorRowsExcluded` | Rows failing finite DS1 checks after unresolved references are removed. |
| `HistoryReady` | Quality/charged-effort history checks pass on the resolved-reference subset checked by this function. |
| `HFReadyForFitting, Reason` | Preliminary readiness result and explanation; no models have been fitted. |

### LabelSummary

**TableName:** LabelSummary

**Purpose:** Summarize exact required-iteration counts without treating censored labels as exact.

**Run file:** `processing/v1_process.m` -> `processDataset.m`.

**Used by:** Saved-summary inspection and downstream reporting; plotProcessing.m independently reads dataset.Labels.

**Table rows:** One start x target combination.

**Saved in:** `processing/v1_processing_LabelSummary.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Target` | Initialization and required-iteration definition. |
| `Rows, ExactRows` | All label rows and finite exact-target rows. |
| `ZeroShareAllRows` | Exact zero counts divided by ALL rows, not only exact rows. |
| `ExactMedianIterations, ExactP90Iterations, ExactMaxIterations` | Median, 90th percentile and maximum among finite exact labels only. |

### Categories

**TableName:** Categories

**Purpose:** Retain label/reference outcome category frequencies.

**Run file:** `processing/v1_process.m` -> `processDataset.m`.

**Used by:** Reporting and exclusion inspection.

**Table rows:** One start, categorical field and observed category.

**Saved in:** `processing/v1_processing_Categories.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Field, Value` | Initialization, category column and category value. |
| `Count, Fraction` | Number and fraction among all rows of that start; missing strings appear as not_available. |

### PairedRequiredIterations

**TableName:** PairedRequiredIterations

**Purpose:** Align warm/cold required-iteration values for the same frozen launch.

**Run file:** `processing/v1_process.m` -> `processDataset.m`.

**Used by:** Saved paired-value inspection; plotRequiredIterations.m independently constructs its own pairs.

**Table rows:** One instance/recording/k key in the full outer join.

**Saved in:** `processing/v1_processing_PairedRequiredIterations.csv`. Counts are not summarized in this table; inspect label statuses separately for exact-only comparisons.

**Table rows name:**

| Column | Meaning |
|---|---|
| `instance, recording, k` | Matched launch identity. |
| `l_needed_warm, l_needed_cold` | Conceptual warm/cold values. MATLAB outerjoin uses source-table suffixes (currently l_needed_warm and l_needed_cold); absent partners are missing. |

### RunOutcomes

**TableName:** RunOutcomes

**Purpose:** Keep measured closed-loop completion/failure evidence.

**Run file:** Acquisition evidence producer supplies the table; `run_assemble_dataset.m` imports it, and `v1_process.m` carries it through.

**Used by:** `summarizeOutcomes.m` when called explicitly; dataset inspection.

**Table rows:** One recorded closed-loop run.

**Saved in:** artifact.RunOutcomes in dataset_v1.mat and v1_processing.mat; v1_processing_RunOutcomes.csv when present.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording` | Acquisition identity. |
| `Completed, Collision, Stopped, RunOff, SoftwareFailure` | Measured event indicators; never inferred merely from an existing MAT file. |
| `EventTime_s, PostFailureFraction, ObservedDuration_s, Jcl` | Recorded event time, post-failure fraction, duration and closed-loop cost. |

### OutcomeSummary

**TableName:** OutcomeSummary

**Purpose:** Summarize observed event frequencies while retaining failed runs in denominators.

**Run file:** Explicit call to `processing/summarizeOutcomes.m`; not automatically called by v1_process.m.

**Used by:** Caller/reporting; no automatic downstream consumer.

**Table rows:** One event type.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Outcome` | Completed/Collision/Stopped/RunOff/SoftwareFailure. |
| `Count, Fraction` | Event count and count divided by all supplied runs; event categories need not be mutually exclusive. |

### RateFits.Fits

**TableName:** RateFits.Fits

**Purpose:** Describe a valid warm-history tail using exponential contraction factors.

**Run file:** `processing/rate_fits.m` -> `processing/rateFits.m`.

**Used by:** Saved rate-analysis inspection; not used as the H-T target.

**Table rows:** One warm label row, including excluded fits.

**Saved in:** `rate_fits/rate_fits_Fits.csv` or the runner-configured output folder. Availability and quantiles are scalar/vector metadata, not additional tables.

**Table rows name:**

| Column | Meaning |
|---|---|
| `instance, recording, k, split` | Launch identity and partition. |
| `first, last` | First/last included SQP iterate indices of the fitted tail. |
| `qError, qResidual` | exp(log-linear slope) for input error/residual; <1 means contraction. |
| `r2Error, r2Residual` | Log-space fit R-squared, not prediction accuracy on calibration data. |
| `firstRatio` | eps_1 / eps_0 where the ratio is defined. |
| `reason` | fitted or explicit exclusion reason. |

### HT.Scores

**TableName:** HT.Scores

**Purpose:** Compare calibration MAE on a common exact DS2-complete cohort.

**Run file:** `processing/htf_analyze.m` -> `compareHT.m`.

**Used by:** `selectHTTarget.m`, saved/reporting inspection.

**Table rows:** One start x target x subset x model.

**Saved in:** `state_dependence/ht_tables_Scores.csv`; target partitions ht_primary_Scores.csv and ht_secondary_Scores.csv; combined MAT artifact.HT.Scores.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Target, RestrictToLNeededPlusGE2` | Cohort definition. |
| `Model` | constant, DS0, DS1 or DS2. |
| `MAE` | Calibration mean absolute error in required SQP iterations. |
| `TrainingDescriptorRowsExcluded, CalibrationDescriptorRowsExcluded` | Exact-label rows rejected by descriptor/activity checks per split. |
| `TrainingRows, CalibrationRows` | Included label-row counts. |
| `TrainingTrajectories, CalibrationTrajectories` | Distinct included recording trajectories. |
| `LowerBoundFraction, UnresolvedFraction` | Target-status fractions among all calibration rows in the start/subset, before descriptor exclusion. |
| `RidgeLambda` | Chosen ridge regularization; NaN for constant baseline. |
| `DroppedColumns` | Predictors with zero training spread, not excluded sample rows. |
| `FitSet` | Family identifier added in primary/secondary exports. |

### HT.Comparisons

**TableName:** HT.Comparisons

**Purpose:** Measure paired calibration MAE reductions between adjacent predictor sets.

**Run file:** `processing/htf_analyze.m` -> `compareHT.m`; `selectHTTarget.m` partitions without refitting.

**Used by:** Saved statistical reporting.

**Table rows:** One start x target x subset x adjacent model comparison.

**Saved in:** `state_dependence/ht_tables_Comparisons.csv` and target-partition equivalents.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Target, RestrictToLNeededPlusGE2, Comparison` | Cohort and previous -> next model pair. |
| `MAEReduction` | Previous MAE minus next MAE, positive means improvement. |
| `MAEReductionLower95, MAEReductionUpper95` | Trajectory-bootstrap 95% interval for that reduction. |
| `PracticalThreshold` | max(0.25, 0.1 * previous MAE), in iterations. |
| `PracticalEffect` | Mean reduction reaches threshold and interval lower endpoint is positive. |
| `FitSet` | Family added to primary/secondary exports. |

### HF.Scores

**TableName:** HF.Scores

**Purpose:** Evaluate predicted iteration-budget choices against measured quality-plus-effort decisions.

**Run file:** `processing/htf_analyze.m` -> `compareHF.m`.

**Used by:** Saved statistical reporting.

**Table rows:** One start x effort price x model.

**Saved in:** `state_dependence/hf_tables_Scores.csv`; combined MAT artifact.HF.Scores.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Price, Model` | Initialization, effort tradeoff and constant/DS0/DS1 predictor. |
| `BudgetMismatchRate` | Fraction choosing a different budget from the measured optimum; ties use the first minimum. |
| `BudgetMismatchRateLower95, BudgetMismatchRateUpper95` | Bootstrap interval for mismatch rate. |
| `MeanRegret` | Mean measured objective(selected budget) - measured objective(best grid budget). |
| `RegretLower95, RegretUpper95` | Bootstrap interval for mean regret. |
| `OptimalBudgetDominatesOver90Pct` | One measured-optimal grid budget is selected by >90% of calibration rows; a diagnostic, not automatic invalidation. |
| `CalibrationRows` | Included calibration label rows. |
| `DescriptorRowsExcluded, UnresolvedExcluded` | Pooled training/calibration row exclusions for DS1 completeness and unresolved references, respectively. |
| `ExternalIncluded` | Included calibration rows whose eps_kind is external. |

### HF.Comparisons

**TableName:** HF.Comparisons

**Purpose:** Measure paired mismatch/regret reductions from richer predictors.

**Run file:** `processing/htf_analyze.m` -> `compareHF.m`.

**Used by:** Saved statistical reporting.

**Table rows:** One start x price x adjacent model comparison.

**Saved in:** `state_dependence/hf_tables_Comparisons.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Start, Price, Comparison` | Cohort, effort price and compared model pair. |
| `BudgetMismatchRateReduction` | Previous mismatch rate minus next mismatch rate. |
| `BudgetMismatchRateReductionLower95, BudgetMismatchRateReductionUpper95` | Bootstrap interval for mismatch-rate reduction. |
| `MeanRegretReduction` | Previous mean regret minus next mean regret. |
| `MeanRegretReductionLower95, MeanRegretReductionUpper95` | Bootstrap interval for regret reduction. |

### TimingReference.Trials

**TableName:** TimingReference.Trials

**Purpose:** Record actual calibration solves used to estimate seconds per SQP iteration.

**Run file:** `processing/run_calibrate_timing.m` -> `calibrateTiming.m`.

**Used by:** `normalizeTiming.m` consumes the resulting Reference_s/fingerprint, not individual trials.

**Table rows:** One selected calibration problem execution.

**Saved in:** `processing/timing/timing_reference_Trials.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `SourcePosition` | Position in supplied records, not controller job tick. |
| `Status, Iterations, Usable` | Returned status, executed SQP count and candidate usability. |
| `TimePerIteration_s` | Measured solver duration / executed iterations when usable. |

### NormalizedTiming.Measurements

**TableName:** NormalizedTiming.Measurements

**Purpose:** Normalize solver durations using same-machine/session calibration.

**Run file:** `processing/run_normalize_timing.m` -> `normalizeTiming.m`.

**Used by:** Optional timing evidence in `assembleDataset.m`; reporting.

**Table rows:** One supplied measured solver invocation.

**Saved in:** `processing/timing/normalized_timing_Measurements.csv`.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Time_s` | Solver duration in seconds, NOT a timestamp. |
| `Iterations` | Actual executed SQP iterations. |
| `NormalizedTime` | Time_s / (Reference_s * Iterations), dimensionless; invalid rows remain NaN. |
| `Other supplied columns` | Input identity/metadata columns preserved without reinterpretation. |

### TrialCandidates / Sweep.Selection

**TableName:** TrialCandidates / Sweep.Selection

**Purpose:** Index exact saved trials for controlled studies.

**Run file:** `preparation/run_list_trials.m` -> `listTrials.m`; `state_sweep/run_select_sweep.m` selects candidates.

**Used by:** `runSweep.m`, `gate_a/prepareLibrary.m`, `checkCaps.m`, `checkConvention.m`.

**Table rows:** One candidate saved frozen trial.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Instance, Split, Recording, k, File` | Source identity, split, launch and saved trial location. |
| `ColdReferenceActive, ColdReferenceStatus` | Obstacle activity in the cold reference and reference validity. |

### StateSweep.Points / Summary

**TableName:** StateSweep.Points / Summary

**Purpose:** Report controlled perturbation labels and within-problem ranges.

**Run file:** `state_sweep/run_state_sweep.m` -> `runSweep.m`.

**Used by:** Saved sweep inspection; separate from H-T regression.

**Table rows:** Points: one perturbation. Summary: one selected frozen problem.

**Saved in:** state_sweep artifact: Points, Summary, Selection. This remains a separate provisional experiment.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, k` | Base problem identity. |
| `Instance, LateralOffset_m, SpeedOffset_mps, RequiredIterations, LabelStatus, ReferenceStatus, Side1, Side2` | Scenario ID, lateral/speed perturbations, required iteration count, label/reference validity, and two obstacle passing-side indicators. |
| `Minimum, Maximum` | Minimum/maximum exact finite l_needed across perturbations. |
| `SameSidesMinimum, SameSidesMaximum` | Exact finite count range restricted to unchanged passing sides. |
| `UnresolvedFraction` | Fraction of the 25 probes with unresolved labels. |

### GateA.Eligibility

**TableName:** GateA.Eligibility

**Purpose:** Retain acceptance and exclusions for fixed-effort problem selection.

**Run file:** `gate_a/run_prepare_library.m` -> `prepareLibrary.m`.

**Used by:** `prepareDryRun.m` consumes the accepted Library; Eligibility supports audit.

**Table rows:** One tested candidate.

**Saved in:** `gate_a_library.mat`: artifact.Eligibility and matching CSV.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, k, ObstacleActive` | Problem identity and activity stratum. |
| `Status, Iterations, Usable` | Actual solve diagnostics. |
| `Eligible` | Usable and exactly five executed SQP iterations. |

### GateA.Schedule / Calibration

**TableName:** GateA.Schedule / Calibration

**Purpose:** Specify dry-run conditions and retain measured load calibration.

**Run file:** `gate_a/run_prepare_dry_run.m` -> `prepareDryRun.m`.

**Used by:** Explicit target replay experiment; generation alone is not execution evidence.

**Table rows:** Schedule: one problem/condition. Calibration: one measured load level.

**Saved in:** gate_dry_run_protocol artifact.Schedule / Calibration and matching CSVs.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Recording, k, Condition` | Frozen problem and no_load_model/load_0/load_100 condition. |
| `LoadModelPresent, CacheLines, SQPCap` | Whether load task exists, memory workload and requested SQP cap. |
| `Level_pct, MeasuredTurnaround_s, ControllerIdle` | Calibration load level, measured task turnaround and idle-controller evidence; calibration also contains CacheLines. |

### GateA cap/convention checks

**TableName:** GateA cap/convention checks

**Purpose:** Verify iteration-cap behavior and recorded initialization replay.

**Run file:** `gate_a/run_check_caps.m` -> `checkCaps.m`; `run_check_replay_convention.m` -> `checkConvention.m`.

**Used by:** Operator validation before Gate A experiments.

**Table rows:** Cap table: one requested cap. Convention table: one compared problem.

**Saved in:** Artifacts produced by the corresponding explicit check runners.

**Table rows name:**

| Column | Meaning |
|---|---|
| `caps, iterations, statuses` | Requested caps and actual returned counts/statuses. |
| `Recording, k, ComparedIterations` | Replay identity and number of compared noninitial iterates. |
| `Equal, MaximumDifference` | Replay equality decision and maximum scaled iterate difference. |

### Expansion.Rounds

**TableName:** Expansion.Rounds

**Purpose:** Record attempted expansion rounds and failures.

**Run file:** `preparation/run_expansion.m` -> `runExpansion.m`.

**Used by:** Operator campaign tracking.

**Table rows:** One attempted expansion round.

**Table rows name:**

| Column | Meaning |
|---|---|
| `Round, Status, Error` | Round ID, execution state and retained failure text. |

## Saved ridge models (not MATLAB tables)

Models are stored in H-T/H-F artifact.Models cells. `RidgeLambda` is the chosen
regularizer; `RidgeLambdaCandidates` is the tested grid; `CVPooledMSEByPenalty`
contains pooled held-out training-row MSE for each candidate. `FoldMSE` rows index
candidates and columns follow `FoldIds`; `FoldRows` gives held-out sample counts.
`Mean`, `Std`, `Kept`, `Coefficient`, `Intercept` support predictRidge.m. Model
metadata Start/Target/RestrictToLNeededPlusGE2/Set or Count identify the fitted task.
The constant baseline has no fitted ridge model.

## Renamed fields

| Previous name | Current name |
|---|---|
| ExcludedFeatures / ExcludedRowsMissingOrUnverifiedDescriptors / FeatureRowsExcluded | DescriptorRowsExcluded |
| ExcludedTrainingFeatures / ExcludedCalibrationFeatures | TrainingDescriptorRowsExcluded / CalibrationDescriptorRowsExcluded |
| TrainingFolds | TrainingFoldCount |
| HTEligible / HFEligible | HTReadyForFitting / HFReadyForFitting |
| HardOnly (including the descriptive readiness heading) | RestrictToLNeededPlusGE2 |
| CVError | CVPooledMSEByPenalty |
| Penalty / Penalties | RidgeLambda / RidgeLambdaCandidates |
| HT Improvement / Lower95 / Upper95 | MAEReduction / MAEReductionLower95 / MAEReductionUpper95 |
| HF Mismatch | BudgetMismatchRate (interval fields use the same prefix) |
| HF MismatchImprovement / RegretImprovement | BudgetMismatchRateReduction / MeanRegretReduction (interval fields identify the reduction) |
| Degenerate | OptimalBudgetDominatesOver90Pct |
| PairedCounts | PairedRequiredIterations |
| LabelSummary Median / P90 / Maximum | ExactMedianIterations / ExactP90Iterations / ExactMaxIterations |

Generic saveArtifact.m writes top-level table fields as `<artifact>_<field>.csv`.
Nested tables/cell arrays remain in the MAT unless their producer explicitly
exports them. Their presence in this dictionary does not imply a separate CSV exists.

### Cohort

**TableName:** Cohort (cohortIds output)

**Purpose:** Declare training/calibration instance IDs for the first batch or a prescribed expansion round.

**Run file:** preparation/run_prepare_instances.m -> cohortIds.m; runExpansion.m also requests these IDs.

**Used by:** prepareInstances.m and runExpansion.m for campaign selection.

**Table rows:** One scenario instance, not one warm/cold recording.

**Table rows name:** `Instance`: scenario identifier; `Split`: training/calibration assignment.

This catalogue documents maintained S4-produced tables and explicitly consumed
external evidence. It does not rename the assignment's fixed A8 export contract.

## Rate-fit presentation summary (displayed automatically)

Run `rate_fits` (the runner calls `ecu.s4.processing.rateFits`). The function
prints the following tables by default and saves them alongside `rate_fits_Fits.csv`.
Use `DisplaySummary=false` for a quiet programmatic call. No optimization solves
are executed. Quantiles use the existing ceil(p*n) order-statistic convention.

**TableName:** RateFits.FitSummary (`rate_fits_FitSummary.csv`)

**Purpose:** Report per-family warm-tail fitting availability and basin evidence.

**Run file:** processing/rate_fits.m -> rateFits.m -> summarizeRateFits.m.

**Used by:** rateFits.m Command Window display; presentation/reporting.

**Table rows:** One family, pooled over the supplied warm training/calibration rows.

**Table rows name:** `Family`: family ID; `TotalWarmSolves`: all supplied warm rows;
`FittedSolves` / `ExcludedSolves`: accepted/rejected tail fits; `FittedSolveFraction`:
FittedSolves/TotalWarmSolves (fraction, not percent); `SolvesWithKnownBasinFlag`: finite basin flags;
`BasinFlaggedFractionAllSolves`: observed flagged rows divided by all warm rows. Unknown
flags stay unknown in Fits; a zero observed share with no known flags is not proof
that no basin changes occurred.

**TableName:** RateFits.MetricSummary (`rate_fits_MetricSummary.csv`)

**Purpose:** Report required 5th/50th/95th percentiles of both tail rates, plus the
separate first-step ratio and diagnostic log-fit R-squared distributions.

**Run file:** processing/rate_fits.m -> rateFits.m -> summarizeRateFits.m.

**Used by:** rateFits.m Command Window display; presentation/reporting.

**Table rows:** One family/metric. `qError` and `qResidual` describe later tail
contraction; `firstRatio` is eps_1/eps_0 and is not a tail contraction estimate.

**Table rows name:** `Family`, `Metric`: group/quantity; `SummaryPopulation`: selected row
population; `SolvesUsedForQuantiles`: finite values entering quantiles; `Percentile05`, `Median`, `Percentile95`:
quantiles; `SolvesWithKnownBasinFlag`: known flags among those finite rows;
`BasinFlaggedFractionSummarizedSolves`: observed flagged fraction among those rows.
Rates and R-squared use fitted tails; firstRatio uses all warm rows with a finite
ratio, including rows with no fit. The two populations must not be silently equated.
For paired qError-versus-qResidual and firstRatio-versus-qError comparisons, use the
same rows of Fits, retaining its per-record identities and reasons.

**TableName:** RateFits.ExclusionSummary (`rate_fits_ExclusionSummary.csv`)

**Purpose:** Explain missing rate estimates without hiding excluded records.

**Run file:** processing/rate_fits.m -> rateFits.m -> summarizeRateFits.m.

**Used by:** rateFits.m Command Window display; presentation/reporting.

**Table rows:** One family/exclusion reason; empty with named columns when all fit.

**Table rows name:** `Family`, `ExclusionReason`: family and recorded rejection;
`ExcludedSolves`: count; `ExcludedFractionAllWarmSolves`: count/all warm rows of that family;
`SolvesWithKnownBasinFlag`: known flags within the exclusion group;
`BasinFlaggedFractionExcludedSolves`: observed flagged fraction in that group.

Fits also retains `family` and `basin_flag` beside the window, paired rates,
first-step ratio and R-squared. Current runner scope is F1; this summary capability
does not establish that F2-F4 campaigns have been acquired or validated.

The metric values `qError`, `qResidual`, `firstRatio`, `r2Error` and
`r2Residual` retain their original names in both Fits and MetricSummary. Only
summary column headings changed; ratios and percentiles are calculated identically.

For paired scatter plots of the saved rates and first-step ratios, run
`plot_rate_fits` from the maintained plotting entry points. See the
[plotting guide and inclusion-report dictionary](../plotting/README.md#paired-convergence-rate-scatter-plots).

## A16 presentation tables displayed by htf_analyze

`htf_analyze` now prints the completed H-T and H-F results automatically. It saves
`state_dependence/a16_summary.mat` and one `a16_summary_<TableName>.csv` per table
below. The returned analysis also contains these tables in result.Presentation.
Values are copied from completed fits/intervals: no extra fitting, rounding,
bootstrap draws or changes to cohort eligibility are introduced.

**Run file (all tables below):** processing/htf_analyze.m ->
analyzeStateDependence.m -> summarizeStateDependence.m.

**Used by (all tables below):** summarizeStateDependence.m Command Window display;
slide/report creation and explicit CSV inspection. Original ht/hf tables remain.

**TableName:** HTPrimaryMAE / HTSecondaryMAE

**Purpose:** Put four calibration-model errors side by side for the primary
l_needed and secondary l_needed_plus targets.

**Table rows:** One start/target/full-or-hard cohort, not one solve.

**Table rows name:** `Start`, `Target`, `RestrictToLNeededPlusGE2` identify the
cohort; `TrainingRows`, `CalibrationRows` count included labels; `ConstantMAE`,
`DS0MAE`, `DS1MAE`, `DS2MAE` are calibration MAE in SQP iterations. Smaller is
better. The helper validates common included row counts for all four models.

**TableName:** HTComparisons

**Purpose:** Report paired MAE reductions, bootstrap intervals and the saved
practical-effect decision for both targets, printed in separate target sections.

**Table rows:** One adjacent-model comparison within one start/target/subset.

**Table rows name:** `Start`, `Target`, `RestrictToLNeededPlusGE2`, `Comparison`
define the pair; `MAEReduction` is previous minus next MAE;
`MAEReductionLower95`, `MAEReductionUpper95` are trajectory-bootstrap endpoints;
`PracticalThreshold` is max(0.25,10% of comparator MAE); `PracticalEffect` records
the existing threshold/positive-interval check. This is not a PI hypothesis verdict.

**TableName:** HTCohorts

**Purpose:** Expose H-T included rows, trajectory counts and exclusions beside
presentation scores, without repeating identical counts for every model.

**Table rows:** One start/target/subset, taken from its constant-baseline row.

**Table rows name:** Identity fields as above; `TrainingRows`, `CalibrationRows`,
`TrainingTrajectories`, `CalibrationTrajectories` report included sample/recording
counts; `TrainingDescriptorRowsExcluded`, `CalibrationDescriptorRowsExcluded`
report descriptor/activity exclusions among exact labels; `LowerBoundFraction`,
`UnresolvedFraction` describe all calibration labels of the subset before the
exact-label/descriptor fitting selection.

**TableName:** HFScores

**Purpose:** Report budget mismatch and mean measured regret with uncertainty.

**Table rows:** One start/price/model; warm and cold display separately.

**Table rows name:** `Start`, `Price`, `Model` identify the model/effort tradeoff;
`BudgetMismatchRate` and its Lower95/Upper95 fields report a fraction, not a percent;
`MeanRegret`, `RegretLower95`, `RegretUpper95` report input-quality-plus-effort cost;
`OptimalBudgetDominatesOver90Pct` flags a measured choice concentration above 90%.
Lower mismatch/regret is better. See HF.Scores above for the exact interval names.

**TableName:** HFComparisons

**Purpose:** Report paired mismatch-rate and regret reductions between models.

**Table rows:** One start/price/adjacent-model comparison.

**Table rows name:** Original HF.Comparisons columns are retained unchanged:
`Start`, `Price`, `Comparison`, `BudgetMismatchRateReduction` and its
Lower95/Upper95 endpoints, `MeanRegretReduction` and its Lower95/Upper95 endpoints.
Positive reduction means the next model performs better on calibration rows.

**TableName:** HFCohorts

**Purpose:** Show the calibration count and pooled exclusions once per start.

**Table rows:** One distinct start/cohort-count combination (normally warm/cold).

**Table rows name:** `Start`, `CalibrationRows`, `DescriptorRowsExcluded`,
`UnresolvedExcluded`, `ExternalIncluded`. Exclusions pool training and calibration
rows; ExternalIncluded counts retained calibration rows with an external reference.
This table does not report training-row counts absent from the original HF scores.

To redisplay existing results without refitting:

```matlab
saved = ecu.s4.support.readArtifact(fullfile(ecu.io.dataRoot(), ...
    "S4", "F1", "state_dependence", "htf_analysis.mat"));
summary = ecu.s4.processing.summarizeStateDependence(saved);
```

Set DisplaySummary=false on either processing function for quiet programmatic use.
Scope remains F1 development: these tables do not certify F2-F4/pooled/evaluation
campaigns or replace the PI's A16 verdict. Bootstrap intervals and practical
thresholds must be presented alongside improvements, including negative results.

## Logged calibration predictions for H-T error distributions

**TableName:** HT.Predictions

**Purpose:** Retain the individual predictions calculated during the original H-T
analysis, so distribution plots do not need to recreate cohorts or predictions.

**Run file:** htf_analyze.m -> analyzeStateDependence.m -> compareHT.m.

**Used by:** selectHTTarget.m (primary/secondary partitions), plot_ht_error_boxes.m
through plot_ht_accuracy.m / plot_htf_results.m; caller inspection.

**Table rows:** One calibration solve/model/target/full-or-hard subset. The same
launch can occur in multiple targets/subsets; these are distinct analysis rows.
Training rows and censored/noneligible targets are not saved as calibration predictions.

**Table rows name:** Instance, Recording, Launch identify the original problem;
Start is warm/cold; Target is l_needed/l_needed_plus; RestrictToLNeededPlusGE2 is
hard-subset membership; Model is constant/DS0/DS1/DS2; RequiredCount is the exact
recorded label; PredictedCount is the unrounded prediction; SignedError is predicted
minus required count; AbsoluteError is its absolute value; RidgeLambda is the
selected regularizer (NaN for constant). Target-specific exports also add FitSet.

For every score row, the number of matching prediction rows must equal
CalibrationRows, and mean AbsoluteError must reproduce MAE. These checks run before
return/save; plotting repeats them to detect stale/mixed tables. Predictions are
recorded directly from the same arrays used for original score calculation.

Saved outputs: htf_analysis.mat -> artifact.HT.Predictions;
ht_tables.mat / ht_tables_Predictions.csv; ht_primary.mat /
ht_primary_Predictions.csv; ht_secondary.mat / ht_secondary_Predictions.csv.
Rerun only htf_analyze to populate them. Existing files are not silently upgraded.


## Presentation Table 1: logged warm/cold comparisons

Run `table1_summary` to read dataset_v1.mat, log the three panels and save
`processing/table1_development.mat` plus Table1A/B/C CSV files. `v1_process` now
also prints/saves these panels after its existing processing outputs. Neither
entry point regenerates labels, descriptors, references or solver runs.

```matlab
table1 = table1_summary;
table1 = table1_summary(Cohort="training");
table1 = table1_summary(Cohort="calibration");
% OutputFolder="" disables saving; DisplaySummary=false disables console tables.
```

Development combines training and calibration for descriptive reporting, not model
fitting/evaluation. Each family is summarized separately. Quantiles follow A9.1:
sorted value at ceil(p*n), no interpolation. Exact label counts alone enter median,
P90 and maximum. Confirmed zero share uses exact zeros divided by ALL labels of
that family/start/cohort. All categorical percentages use the same all-label
population, including unresolved labels. Empty groups show n/a, not zero percent.
Lower-bound values are retained in status fractions, never used as exact counts.

**TableName:** Table1A

**Purpose:** Compare both required-SQP definitions beside one another for warm/cold.

**Run file:** table1_summary.m or v1_process.m -> summarizeTable1.m.

**Used by:** Command Window log, presentation Table 1A and CSV/MAT exports.

**Table rows:** Total labelled records; exact records; confirmed zero-count share;
median; 90th percentile; maximum. Statistics are per family and selected cohort.

**Table rows name:** Family; Cohort; Statistic; Unit; WarmNeeded; WarmNeededPlus;
ColdNeeded; ColdNeededPlus. Needed denotes l_needed (iteration zero allowed);
NeededPlus denotes l_needed_plus (positive-iteration definition). Data columns
are numeric, without presentation rounding of percentiles/counts.

**TableName:** Table1B

**Purpose:** Compare each label status and recorded no-hit reason without hiding censoring.

**Run file:** table1_summary.m or v1_process.m -> summarizeTable1.m.

**Used by:** Command Window log, presentation Table 1B and CSV/MAT exports.

**Table rows:** Each status and all four A9.5 no-hit reasons (limit60, stopped_converged,
stopped_min_step, stopped_failed), including zero counts. No-hit reasons apply
only to lower-bound labels; exact/unresolved labels are not no-hit categories.
Blank reasons on those labels are not displayed. A blank reason on an actual
lower-bound label is explicitly Missing lower-bound reason, never silently ignored.
Additional reason codes on lower bounds are preserved for inspection.

**Table rows name:** Family; Cohort; Section; Category; WarmNeeded; WarmNeededPlus;
ColdNeeded; ColdNeededPlus. Data cells are `count (percentage%)`, rounded to one
percentage decimal for presentation. Category codes retain their saved meaning:
exact = known required count; lower_bound = only a lower bound established;
unresolved = required count unresolved; limit60 = no qualifying hit through the
60-iteration labelling window; stopped_converged = solver converged before a
qualifying hit. Other recorded reason codes are preserved rather than discarded.

**TableName:** Table1C

**Purpose:** Compare reference-branch and basin evidence across warm/cold labels.

**Run file:** table1_summary.m or v1_process.m -> summarizeTable1.m.

**Used by:** Command Window log, presentation Table 1C and CSV/MAT exports.

**Table rows:** Each recorded branch value; basin Flagged (1), Unflagged (0) and
Unavailable (NaN), kept separate. Branch category codes remain unchanged.

**Table rows name:** Family; Cohort; Section; Category; Warm; Cold. Data cells use
`count (percentage%)` over all labels, not only records with known basin flags.
These fields are shared by the two target definitions, so they are not duplicated.
