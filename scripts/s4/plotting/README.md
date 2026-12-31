# plotting

`run_plot_processing` reads the saved dataset and does not run a solver or save
figures automatically. An unavailable per-run trace (`[]`) is retained as missing
evidence by dataset assembly. Its online-effort panel displays "No saved run trace
available" instead of attempting dot indexing. Malformed traces receive an explicit
invalid-trace message. Other panels and valid runs remain available.

For the required S4 online-effort figure, supply genuine saved traces with numeric
Time_s, Iterations and matching finite ActivityState rows through the existing
RunEvidenceFile manifest, then explicitly reassemble the dataset. Missing traces
are not reconstructed from selected samples or silently presented as complete runs.

```text
run_plot_processing.m
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.

## Paired convergence-rate scatter plots

```matlab
[fig, report] = plot_rate_fits;
% Optional presentation title and point size:
[fig, report] = plot_rate_fits(Title="Family 1: warm-start convergence", MarkerSize=30);
```

`plot_rate_fits.m` reads `S4/F1/rate_fits/rate_fits.mat` through the configured
scientific data root. It calls `ecu.s4.plotting.plotRateFits` with artifact.Fits.
Pass another MAT path as the first argument when needed. It neither refits data
nor executes a solver. Figures are not saved automatically.

The left panel plots x=qError versus y=qResidual; the right plots x=qError versus
y=firstRatio for the same solve. Both axes are logarithmic and both panels have a
black dashed equality line with matched x/y limits. Colors distinguish the recorded
training/calibration split. Rates above one are retained. Zero, negative, nonfinite
values and rows without a fitted tail are omitted, not clipped or replaced.
Each panel reports its paired count and omissions; different panels may use different
subsets. Plots show associations, not cross-validated predictive performance.

**TableName:** RateFitPlot.Report (returned in memory)

**Purpose:** Make the selected scatter points traceable to their original solves.

**Run file:** plot_rate_fits.m -> src/+ecu/+s4/+plotting/plotRateFits.m.

**Used by:** Caller inspection or explicit export; not used to modify fitting.

**Table rows:** One original warm solve, including omitted rows.

**Table rows name:** All original Fits identities/values are retained;
`RatePairIncluded` indicates a finite positive fitted qError/qResidual pair;
`FirstStepPairIncluded` indicates a finite positive fitted qError/firstRatio pair.

To save explicitly after reviewing:

```matlab
exportgraphics(fig, fullfile(ecu.io.dataRoot(), "S4", "F1", ...
    "rate_fits", "rate_comparisons.pdf"), ContentType="vector");
```

Use Visible="off" for headless figure creation. The core function can also be
called directly with an existing Fits table. No recorded MAT files are modified.

## H-T / H-F presentation figures

Run `plot_htf_results` after startup_project. The modular functions under
[htf/](htf/README.md) provide calibration MAE bars, paired-improvement intervals,
and a warm/cold dashboard of iteration-choice mismatch and extra decision cost.
They read saved A16 results only; optional PDF/PNG export is explicit.

## State-sweep presentation

`plot_state_sweep` reads saved sweep results and displays five annotated 5x5 maps
and a summary-table figure. See [state_sweep/](state_sweep/README.md) for status
markers, side comparisons, returned table definitions and explicit export.

## Gate A preparation figures

`plot_gate_preparation` creates the Slide 2 load-calibration plot and Slide 3
per-record w=0/w=100 controller-timing comparison, including measured percentile
bars and overruns. See [gate_a/](gate_a/README.md). No target execution or refitting.

## Warm/cold exact-count box plots

```matlab
[fig, report] = plot_warm_vs_cold;
plot_warm_vs_cold(Target="l_needed_plus");
```

Reads dataset_v1.mat. One axes contains two standard boxes: Warm-Exact and
Cold-Exact. Median, quartiles, whiskers and outliers only; no scatter overlays,
mean diamonds or jitter. Lower-bound and unresolved labels are excluded from
both boxes and retained in the count table. PlottedLabels equals ExactLabels.
Empty groups retain an n=0 tick; input without exact labels produces an explicit message.
Warm/cold labels are selected independently, so this is a distribution comparison,
not a paired-difference test. The existing paired-count figure remains available.

**TableName:** WarmVsCold.Counts

**Purpose:** Report plot coverage without hiding unresolved labels.

**Run file:** plot_warm_vs_cold.m -> ecu.s4.plotting.plotWarmVsCold.m.

**Used by:** Command Window display, caller inspection and optional CSV export.

**Table rows:** One initialization mode, warm or cold, over the supplied labels.

**Table rows name:** Start; TotalLabels; ExactLabels; LowerBoundLabels;
UnresolvedLabels; PlottedLabels. TotalLabels = ExactLabels + LowerBoundLabels +
UnresolvedLabels; PlottedLabels = ExactLabels. These are label
counts, not counts of distinct instances or paired problems. No total row doubles
warm/cold labels into an apparent number of distinct optimization problems.

report.PlottedRows preserves the original plotted labels/identities and adds
PlotGroup and PlottedValue. The default includes training and calibration labels
from the Family 1 development dataset. The selected Target determines the status
column; predictions, solver calls and raw recordings are unchanged.

No files are saved by default. OutputFolder enables explicit PDF/PNG and CSV export:

```matlab
plot_warm_vs_cold(OutputFolder=fullfile(ecu.io.dataRoot(), ...
    "S4","F1","processing","figures"));
```

The filename includes the target. Visible="off" supports hidden plotting and
DisplayCounts=false suppresses the log. Core function accepts an existing label
table; wrapper accepts an optional dataset MAT path and a custom Title.


## Figure 4: full-run SQP iterations and activity changes

```matlab
startup_project
activity = compute_activity_timeline; % Compute/save five warm/cold pairs, instances 1:5.
[fig, activity] = plot_iteration_activity; % Plot saved evidence without recomputing.
% Override the five instances when computing:
% activity = compute_activity_timeline(InstanceIds=[8 12 3 18 4]);
% plot_iteration_activity(TimeLimits=[0 8], IterationLimits=[0 60]);
```

The plot has five rows (instances) and two columns (warm/cold). Each panel shows
actual recorded `nlp_iter`, not `l_needed`, against elapsed native snapshot time
from RunningStart_s. A narrow colour band inside the top of each SQP axes shows
the total number of constraint rows changing state, on one shared colour scale.
White means no change; grey means comparison unavailable, including the first
solve. Band height has no SQP-count meaning. Cell widths follow native times
without jitter. Warm/cold line colours, shared axis labels and short instance
titles keep the ten panels comparable. Per-group changes remain in the saved
tables; no extra axes or black-dot overlays are drawn.

Computation uses every genuine returned solve during Running, including verified
non-success results. Each job is mapped by recording/run/job tick and native time.
Compare the same Stage/Name/Side in consecutive returned solves. Do not require
consecutive numerical job ticks. An unavailable solve prevents comparison on both
sides; do not bridge it. Retained model scope: input/nonlinear constraint rows at
stages 0 through N-1, excluding terminal rows, launch equalities and slack positivity.
Classification reuses the existing scaled margin/slack A9.8 rules and archived config.
No references, solver runs or statistical fits are executed. Existing descriptors
and original readable/raw MAT files remain unchanged.

**TableName:** activity_timeline.Summary

**Purpose:** Show full-run activity coverage and the number of solves with changes.

**Run file:** scripts/s4/processing/compute_activity_timeline.m.

**Used by:** Command Window coverage report and presentation audit.

**Table rows:** One recording/run per warm/cold initialization and instance.

**Table rows name:** Recording; Instance; Start; ReturnedSolves;
ActivityAvailableSolves (classified returned arrays); ComparedSolves (valid preceding
comparison); SolvesWithChanges; ActivityUnavailableSolves. The first solve may have
available activity but no preceding comparison.

**TableName:** activity_timeline.Traces{run}

**Purpose:** Align recorded effort with per-solve constraint-state changes.

**Run file:** ecu.s4.analysis.computeRunActivity, called by compute_activity_timeline.

**Used by:** plot_iteration_activity -> ecu.s4.plotting.plotIterationActivity.

**Table rows:** Every genuine returned solve during Running in one recording.

**Table rows name:** RecordIndex (imported source row); RunId; JobTick; NativeTime_s;
Time_s (NativeTime_s minus RunningStart_s); Iterations (recorded executed SQP count);
SolverStatus; ActivityAvailable; ComparisonAvailable; ChangedRows; ObstacleChangedRows;
EnvelopeChangedRows; RoadChangedRows; InputChangedRows; Reason (missing/comparison evidence).
Counts cover changed row states, not just the number of currently active rows.

activity_timeline.Runs stores recording/build/config references. RowActivity{run}{solve}
stores Stage, Name, Side, scaled Margin, scaled Slack and State for reproducibility.
The batch writes activity_timeline.mat plus Runs/Summary CSVs under S4/F1/processing.
The plot only reads that artifact. ExportFile explicitly enables figure export.


## Figure 2: required SQP iterations versus vehicle situation

```matlab
startup_project
result = prepare_situation_iterations; % Read archived trials once and save plot data.
[fig, result] = plot_situation_iterations; % Read saved data; no trial reread or solver calls.
```

The four panels compare exact l_needed with longitudinal speed [m/s], normalized
obstacle-1 distance [-], current returned noninactive constraint-row count, and
scaled prediction-error norm [-]. Points are pooled across Family 1 development
instances, with warm/cold shown separately. Each point retains instance,
recording, launch k, start and split. Shared Y limits, a common legend and physical
axis labels replace raw column names. No jitter or positional offsets are applied.

Panel C is computed from each labelled start's archived Online returned X/U and
slacks, using existing A9.8 reference_metadata classification. The classifier's
name does not mean the reference solution is substituted. At-bound and violated
row states are counted, including lower/upper sides where present. The current
five-state baseline uses input/nonlinear rows at stages 0:N-1, with no terminal
rows, launch equalities or slack-positivity rows. Last-usable descriptor counts
and raw acquisition-mode results are not substituted for these warm/cold returns.
Trial profile, build, problem, time, start, label and frozen configuration are
checked before classification. Missing/nonfinite evidence remains NaN with a
reason in ActivityEvidence and is excluded only from Panel C.

Filtering is independent by panel: exact labels and finite panel X only. Missing
prediction error never excludes a valid speed/distance/activity point. Coverage
logs total/exact/plotted records, exclusion counts and distinct included instances
for warm/cold in each panel. This is descriptive record-weighted pooling: more
eligible records give an instance more contribution. It is not equal-instance
weighting or causal evidence, and points are not independent trajectories.

Continuous predictors use a default 21-record X-sorted window for each start.
Endpoints shrink; all tied X records at either window boundary are included,
so actual windows can exceed 21. One median is drawn at each distinct X, without
arbitrary tie ordering. Discrete activity counts use all eligible records at
each distinct count. All medians follow A9.1 ceil(0.5*n), without interpolation.
No smoothing occurs across warm/cold modes. Actual window sizes/bounds are saved.

```matlab
result = prepare_situation_iterations(Cohort="training", MedianWindow=31);
file = fullfile(ecu.io.dataRoot(),"S4","F1","processing", ...
    "situation_iterations_training.mat");
plot_situation_iterations(file, IterationLimits=[0 25], ...
    XLimits=struct('vx_mps',[15 30]));
% Optional export: plot_situation_iterations(file, ExportFile="figure2.pdf");
```

Preparation accepts DatasetFile, StudyRoot, Cohort (development/training/calibration),
MedianWindow (positive odd) and OutputFolder. Empty OutputFolder disables saving.
Plotting accepts a saved artifact file, Title, Visible, IterationLimits, XLimits
(struct fields use predictor column names), PanelTitles/XLabels (four strings),
YLabel, and optional ExportFile. Changing
plot titles/limits/export does not reread trials or recompute medians. Changing
the cohort/window requires explicit preparation. Existing dataset and descriptor
artifacts remain untouched. Saved files use situation_iterations_<cohort> under
S4/F1/processing, with MAT variable artifact and CSVs for the following tables.

**TableName:** SituationIterations.PlottedRows

**Purpose:** Retain exactly the eligible, unshifted records drawn in each panel.

**Run file:** prepare_situation_iterations.m -> prepareSituationRows.m.

**Used by:** plot_situation_iterations.m -> plotSituationIterations.m.

**Table rows:** One eligible labelled record per panel (a record may occur in several panels).

**Table rows name:** family; instance; recording; k; start; split; Panel (source
predictor column); X (panel units); RequiredIterations (exact l_needed).

**TableName:** SituationIterations.Medians

**Purpose:** Make each trend line and actual record window independently traceable.

**Run file:** prepareSituationRows.m -> situationMedian.m.

**Used by:** plotSituationIterations.m; presentation trend inspection.

**Table rows:** One distinct X location for one panel and initialization.

**Table rows name:** X; MedianIterations; WindowRows; XLower; XUpper; Panel; Start.
WindowRows counts records, not instances or unique X values. XLower/XUpper retain
the actual expanded window bounds; discrete medians have XLower = XUpper = X.

**TableName:** SituationIterations.Coverage

**Purpose:** Explain every panel's sample population and exclusions in the console.

**Run file:** prepareSituationRows.m, logged by prepare_situation_iterations.m.

**Used by:** Console log, CSV audit and panel sample-count subtitles.

**Table rows:** Four panels times two initializations.

**Table rows name:** Panel; Start; TotalLabels; ExactLabels; PlottedRecords;
ExcludedNonExact; ExcludedMissingX; IncludedInstances. ExcludedMissingX applies
within finite exact labels; non-exact rows are counted separately.

**TableName:** SituationIterations.ActivityEvidence

**Purpose:** Prove that Panel C uses current returned activity for the matching labelled solve.

**Run file:** readCurrentActivity.m, called by prepare_situation_iterations.m.

**Used by:** Panel C preparation and coverage/missing-evidence inspection.

**Table rows:** One supplied labelled problem/start, including non-exact rows marked excluded.

**Table rows name:** instance; recording; k; start; NoninactiveRows (NaN if unavailable);
ActivityReason (empty when classified); TrialFile (data-root-relative archived trial path).
