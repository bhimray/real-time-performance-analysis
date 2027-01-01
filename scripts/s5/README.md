# S5 paired interventions

[Implementation plan](../../docs/data-and-analysis/S5_IMPLEMENTATION_PLAN.md) ? [Mathematical protocol](../../docs/data-and-analysis/S5_PAIRED_INTERVENTIONS.md)

Run from the project root. Each command has one purpose. Run stages separately so solver execution is explicit.

```matlab
startup_project
o = s5_config();

% Inspect S4 warm training coverage and configuration without solving.
audit = runS5("audit",o);

% Collect six-state desktop cap-200 histories under ideal delayed timing.
% Set o.AllowBuild = true only when a new S5 desktop build is needed.
runS5("acquire",o);

% Freeze training records, the stratified draw and sustained subset.
selection = runS5("select",o);

% Exercise one record before the full batch. A failed anchor is retained.
o.MaximumRecords = 1;
progress = coupling_protocol(o);

% Resume from saved cap boundaries and process remaining records.
o.MaximumRecords = Inf;
progress = coupling_protocol(o);

% Recreate tables, statistics and report without loading native solvers.
data = coupling_process(o);
run_plot_coupling(o);
```

The default campaign covers F1 IDs 1?20. To run all families set
`o.Families = 1:4` before acquisition and choose a separate
`o.Root = fullfile(ecu.io.dataRoot(),"S5","paired_all_families")`.
Keep the same options across stages. A different cohort, solver profile, selection seed or numerical source requires a separate root. The selection seed is a chosen default. The bootstrap seed is fixed by A9.1.

## Data and interpretation

- The audit checks the recorded configuration and readable file presence. The available historical F1 recordings use five prediction states. The experiment consumes newly acquired six-state desktop training histories. It does not import external S4 logs or convert five-state plans.
- Desktop acquisition uses the retained N40 formulation, internal obstacle rows and project collision geometry. This is a baseline experiment with disclosed DEV-02/04/07 deviations from V5. No target timing claim is supported. The starting configuration uses the MIRROR reference profile. S5 uses dedicated offline MEX folders.
- The training MAT files contain the complete incoming replay, plant sample, returned plan and status. Jobs 9,17,...,145 also have independent A9 labels. The anchor check compares against those same-campaign labels. A historical S4 table is not a valid anchor for a different formulation.
- Inspect selection/candidate_records.csv and selection/selection_summary.csv for early terminations, invalid activity and shortages. Half of each family's selection, rounded down, gets both sustained schedules.
- records/F*/ contains each record's prior solves and Paths. Paths are grouped by prior cap, variant and number of consecutive capped jobs. A checkpoint is replaced only after a cap completes. A failed invocation is reported in tables/progress.csv. Rerun protocol to resume.
- The tables/coupling_dataset.mat file exposes PriorCaps, Interventions, Curves, Differences, Propagation, Sustained, Negative, Mismatches, AnchorFailures, Exclusions, Summary, Binding and Selection. The CSVs mirror the analysis. Full iterate cells stay in record files. Check progress and exclusions before interpreting partial results.
- In Differences, Length is the number of consecutive capped jobs and Offset is relative to the original launch k. The anchor shares the same trajectory, sample, variant, length and offset. Delta uses the primary label and DeltaPlus uses the positive-work label. A missing reference is unresolved. Different references have their own table.
- Family 0 and stratum all identify pooled summaries. NegativeFraction uses resolved differences. Binding fractions use eligible prior solves. Statistics include family and stratum breakdowns. Bootstrap rows align with the summary table and resample trajectories with exact counts. A single represented trajectory has no estimated confidence interval. Infinite UpperMedian means no finite upper end.
- Report and plot stages read the current saved campaign. Regenerate tables after every protocol update. Interpret only the studies with verified coverage. This workflow covers paired experiments. Fixed-cap driving and ASM are separate S5 studies.

## Inspect one case

```matlab
% Load just the scalar tables for exploratory work.
t = load(fullfile(o.Root,"tables","coupling_dataset.mat"),"Differences","Curves");
d = t.Differences;
disp(d(d.Binding & d.Reference == "same" & d.Offset == 1,:))

% Draw a single convergence figure from a recorded case.
o.Visible = "on";
fig = ecu.s5.plotResult(t,"curves",o,RecordID=t.Curves.RecordID(1), ...
    Variant="joint",Length=1,Offset=1,XLabel="Outer SQP iteration");
```

Other figure kinds are binding, magnitude, signed, input, speed, distance, references, propagation and sustained. Export defaults are PDF, PNG and FIG. Empty cohorts have no measured estimates.

Run `runtests("tests/s5/testS5.m")` for deterministic checks. The separate `pilotS5` helper requires native handles and uses a temporary directory for a ten-sample integration test.
