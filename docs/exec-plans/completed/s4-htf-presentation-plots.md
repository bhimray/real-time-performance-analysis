# S4 H-T/H-F presentation plots

## Purpose and scope
2026-12-28: provide modular saved-result presentation plots under
scripts/s4/plotting/htf. Preserve the selected F1 baseline and A16 numerical
outputs; no DEV/GAP correction, model/solver change or statistical refitting.

## Progress
- Read the current HT.Scores, HT.Comparisons and HF.Scores contracts.
- Added separate MAE, paired-improvement and H-F decision plotting functions.
- Added plot_htf_results.m entry point with primary/full defaults, optional
  secondary/hard subsets, hidden visibility and explicit PDF/PNG export.
- Added per-figure source-row reports and documented labels, units and cohorts.
- Four focused MATLAB tests passed; Code Analyzer reported no findings.

## Discoveries
Individual MAE scores have no saved uncertainty interval; only paired MAE
reductions do. H-F mismatch fractions and both interval endpoints must all be
multiplied by 100 for percentage display. H-T practical thresholds are loaded
from saved results rather than hard-coded to 0.25.

## Decisions
Use ordinary maintained plotting functions inside the requested htf folder;
startup_project discovers the new folder. Keep source tables unchanged and return
them for traceability. Preserve negative improvements, interval endpoints and
flagged H-F prices. Use plain-language plot labels and state all seven H-F counts.
No automatic exports; optional exports have explicit target/subset filenames.

## Outcomes
Synthetic tests cover saved MAE values, paired interval endpoints, log-price axes,
percentage conversion and wrapper input preservation. Original MAT data and
scientific results are unchanged. Read-only real-data plotting checks use temporary
previews, not new fits. Figures are development F1 evidence, not an A16 PI verdict.

## Follow-up: direct prediction logging and box/penalty plots

2026-12-28: Owner chose recording original calibration predictions rather than
reconstructing them during plotting. compareHT now saves HT.Predictions with
launch identity, target/subset/model, exact target, unrounded prediction, signed
and absolute errors, and lambda. Each score's count and MAE are verified before
return/save. selectHTTarget partitions Predictions and the existing exports write
ht_tables/ht_primary/ht_secondary Predictions CSVs automatically.

New plot_ht_error_boxes reads those original rows, validates identities/counts/MAE,
and shows absolute or signed error distributions with all points and mean markers.
plot_ht_penalty_selection reads saved fold/pooled training MSE by lambda. Neither
plot fits models or reconstructs predictions. Old results without Predictions
explicitly require htf_analyze to be rerun. Default bar plotting remains supported.
Fourteen scoped synthetic/regression tests passed and changed MATLAB files had no
Code Analyzer findings. No raw data or actual campaign results were regenerated.
