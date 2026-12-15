# Saved-data S4 processing

The selected assembler and these runners continue using
`data/S4/F1/dataset/dataset_v1.mat`. Only combined CSV/JSON table exports go to
`data/S4/F1/analysis/<campaign>/run_write_tables/`; the artifact's TableOutputFolder
records that location. Run run_s4_assemble_dataset again after an interrupted
export, followed by v1_process and rate_fits. Neither processing runner solves.

Current selected-cohort audit: 100 label rows, 50 descriptor rows, training IDs 1-5
only; 73 exact finite rows for each label target. Prediction-error norms are finite
for 25/50 launches; the other 25 fail the approved warm tick/shift consistency check.
Thirty-nine of 50 warm histories have an eligible rate-fit endpoint, not a guarantee
of a four-point fit. Missing calibration prevents H-T/H-F readiness. Closed-loop
outcomes/traces and A9.12 timing need explicit evidence; file existence is not proof.
The selected cohort does not satisfy the full S4 first-batch/1:8:153 requirement.

| Runner | Role |
| --- | --- |
| v1_process.m | Label/status summaries, paired counts and observed outcome rates |
| rate_fits.m | Warm valid-tail rates, R², exclusions and first-step ratios |
| htf_analyze.m | H-T and H-F statistical fits; no solver |
| run_calibrate_timing.m | Explicit cap-10 native solver calibration; opt-in execution |
| run_normalize_timing.m | Saved native time and same-session reference -> normalized timing |

dataset_v1.mat is authoritative and retains recording keys. Standard labels.csv
uses the fixed A8 schema; labels_row_identity.csv preserves the recording identity
for each export row. Do not join repeated trajectories on instance/k alone.
For figure generation use ../plotting/run_plot_processing.m. See ../README.md.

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
and all H-F outputs remain compatible. Separating tables does not add multi-family
fitting or resolve missing dataset/features/folds. No existing results are
rewritten until the user explicitly runs processing on a prepared dataset.

## Input from the selected analysis workflow

`run_s4_assemble_dataset` bridges saved analysis labels/descriptors into the
dataset_v1.mat read by these runners. See
[the assembly guide](../analysis/preparation/README.md#assemble-the-selected-analysis-outputs-for-v1_process).
Check its selected-cohort datacard/readiness first. v1_process can summarize a
training-only cohort; H-T/H-F still need eligible calibration data/features/folds.
