# A16 H-T and H-F presentation plots

Run startup_project once after adding this folder so maintained path discovery
makes the new functions available. No solver, fitting or bootstrap is executed.
Input is the saved state_dependence/htf_analysis.mat, through ecu.io.dataRoot().

```matlab
[figures, report] = plot_htf_results;
```

| File | Purpose | Input / output |
|---|---|---|
| plot_htf_results.m | Load one saved analysis and create all three figures | Optional MAT path; figures struct and plotted-row report |
| plot_ht_accuracy.m | Side-by-side warm/cold calibration MAE bars | HT.Scores; figure and filtered source rows |
| plot_ht_improvements.m | Paired MAE reduction dot/interval plots | HT.Comparisons; figure and filtered source rows |
| plot_hf_decisions.m | Two-panel decision comparison | HF.Scores; figure and unchanged source rows |

## H-T accuracy

X: constant, scene (DS0), launch-state (DS1), history (DS2). Y: calibration mean
absolute error, in SQP iterations. Two panels separate warm/cold starts, with
common y limits and included training/calibration counts. Lower is better.
No uncertainty bars are invented for individual model MAEs.

Defaults: primary target l_needed and full eligible cohort. Supporting figures:

```matlab
plot_htf_results(Target="l_needed_plus");
plot_htf_results(HardSubset=true);
```

HardSubset=true selects l_needed_plus >= 2 for either target. It does not mean
that every selected solve failed or exceeded the online iteration cap.

## H-T paired improvements

X: previous MAE minus next MAE. Rows: add scene, add launch-state information,
add previous-solve information. Whiskers are saved paired 95% trajectory-bootstrap
intervals. Zero means no improvement. The dashed threshold line uses the saved
PracticalThreshold; if thresholds differ across comparisons, diamonds mark their
individual thresholds. A green point means the saved PracticalEffect check passed.
Each panel uses one start mode; target/subset stay separate. An interval above zero
can still represent an improvement below the required practical size.

## H-F decision dashboard

Two panels: average extra measured decision cost (left), and different-choice
percentage (right), including interval endpoints. Both warm and cold curves share
each axes. Lower is better.
X is the cost assigned to each solver iteration, on a logarithmic axis. Lines
compare constant, scene and scene-plus-launch-state models, with saved 95% intervals.
Dotted red vertical lines flag any price where a single measured count dominates
more than 90% of records; no flagged price is silently dropped.

Candidate iteration counts are 1, 2, 4, 8, 16, 32 and 60. The best measured choice
minimizes recorded scaled input error plus effort price times charged iterations
over these choices. A mismatch need not be costly, so present both rows. Regret is
not the physical vehicle cost or the MPC objective. See the
[presentation reference](../../PRESENTATION_GUIDE.md).

## Custom titles, labels and export

Individual functions expose Title and axis-label options. For example:

```matlab
saved = ecu.s4.support.readArtifact(fullfile(ecu.io.dataRoot(), ...
    "S4","F1","state_dependence","htf_analysis.mat"));
fig = plot_ht_accuracy(saved.HT.Scores, ...
    Title="Family 1: predicting solver iterations", ...
    YLabel="Calibration MAE (SQP iterations)");
```

No files are written by default. To export all figures explicitly:

```matlab
plot_htf_results(OutputFolder=fullfile(ecu.io.dataRoot(), ...
    "S4","F1","state_dependence","figures"),ExportFormat="pdf");
```

PDF uses vector export; ExportFormat="png" uses 300 dpi. H-T filenames contain
the target/subset so supporting plots do not overwrite the primary/full plots.
The H-F dashboard is target-independent. Visible="off" supports hidden plotting;
ShowIntervals=false hides H-F intervals for a simplified view, without changing data.

**TableName:** report.HTScores / report.HTComparisons / report.HFScores

**Purpose:** Preserve exact source values and cohort rows behind each figure.

**Run file:** plot_htf_results.m and the individual table-based plotting functions.

**Used by:** Caller inspection/explicit export, not statistical fitting.

**Table rows:** HTScores: model/start for selected target/subset; HTComparisons:
adjacent model/start for that target/subset; HFScores: start/price/model.

**Table rows name:** Original saved columns retain their definitions in the
[processing table dictionary](../../processing/README.md). No renamed, rounded or
percentage-converted values replace the source report; percentages are display-only.

Scope is the existing Family 1 development analysis, not a PI verdict or evidence
of four-family/evaluation completion. Original MAT files remain intact.

## Individual prediction errors and penalty selection

First rerun `htf_analyze` with the updated compareHT.m. This records predictions
in the original statistical pass; no raw recording or dataset regeneration is
needed. Old results without Predictions cannot supply a box plot. No automatic
reconstruction, imputation or refitting is performed by plotting.

```matlab
[figures, report] = plot_htf_results(AccuracyStyle="box",ShowPenaltySelection=true);
% Signed errors: positive = overprediction, negative = underprediction.
plot_htf_results(AccuracyStyle="box",ErrorType="signed");
```

The existing default remains AccuracyStyle="bar". Boxes use saved calibration
errors using standard box plots only: median, interquartile-range box, whiskers
using the 1.5 x IQR rule, and circular outlier markers. There is no all-points
scatter overlay, horizontal point spreading or mean diamond.
Counts, identities and mean absolute errors are verified against the saved scores.
Unrounded negative predictions are retained rather than clipped. No box is made
from averages of fold errors or from a single MAE.

`plot_ht_error_boxes.m` consumes logged Predictions directly; `plot_ht_accuracy.m`
dispatches to it for PlotStyle="box". It returns the plotted source prediction
rows in box mode. `plot_htf_results` exposes these as report.HTPredictions and
keeps report.HTScores for aggregate scores in both bar and box modes.

`plot_ht_penalty_selection.m` reads HT.Models and plots training CV MSE against
lambda, five fold curves plus pooled MSE and the selected-lambda line. Panels
separate warm/cold and DS0/DS1/DS2. Lambda is a regularization parameter, NOT an
SQP iteration count. These are aggregated held-out training errors, not individual
calibration errors. The returned report.HTPenaltyLogs table contains Start, Target,
RestrictToLNeededPlusGE2, Set, RidgeLambda, FoldId (0-4), FoldMSE, PooledMSE and
SelectedLambda. Fold labels in the figure are 1-5 for readability.

Exports remain explicit through OutputFolder. Box filenames include error type;
penalty filenames include target/subset. The per-solve prediction CSVs are created
by htf_analyze rather than by a plotting routine.

## H-F style: line plots only

The H-F figure has two metric panels, with warm/cold together; no H-F box plots or
individual-solve scatter overlays are used. Model styles are identical in every
panel: constant = gray circles, DS0 = orange squares, DS1 = blue diamonds, joined by solid lines for warm starts and dashed lines for cold starts. Saved 95% intervals use matching lighter colors. Warm/cold
panels share the same price grid and y-axis limits for each metric. The optional
ShowIntervals=false view uses shared limits from the means only. H-T standard
box plots remain a separate figure and are unchanged by this H-F styling rule.


Current H-F layout: exactly two axes. Each contains six curves (three models x
two starts). Model color/marker is consistent; line style distinguishes warm
(solid) and cold (dashed). X remains iteration price, not SQP count. Rerun the
plotting function to replace an older four-panel figure. No refitting is needed.
