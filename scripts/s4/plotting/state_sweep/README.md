# Family 1 state-sweep presentation

Run startup_project to discover this new plotting folder, then:

```matlab
[figures, report] = plot_state_sweep;
```

Reads S4/F1/state_sweep/state_sweep.mat using ecu.io.dataRoot(). No solves are
executed and the saved data is unchanged. One figure groups the five selected
problems into five 5x5 maps, with a sixth tile explaining the legend. Each cell
is one independent cold-start optimization result. Five problems give 125 cells,
not 125 figures. Fewer selected problems remain fewer; no missing problems are filled.

X: speed-error perturbation (-2,-1,0,1,2 m/s). Y: lateral perturbation
(-0.5,-0.25,0,0.25,0.5 m). Color and first text line show the exact required
SQP count; all maps share one color scale. Second line shows recorded passing-side
codes (Side1,Side2), with ? for unknown. Magenta outlines mark the unperturbed
centre; black outlines mark known passing-side changes relative to that centre.
Unresolved cells show U in gray; lower bounds show >=L in gray and do not enter
exact-count ranges or color scaling. Missing results are never colored as zero.

The second figure is a slide-ready table of centre counts, exact-count ranges
(all points / same known passing sides), unresolved counts and lower-bound counts.
The returned report.Summary additionally retains identities, status/count breakdown,
changed-side counts and unknown-side counts; report.Points retains the original
rows plus Problem, PassingSidesChanged and PassingSidesKnown.

**TableName:** StateSweepPlot.Summary

**Purpose:** Summarize each 25-point problem without mixing distinct scenes.

**Run file:** plot_state_sweep.m -> ecu.s4.plotting.plotStateSweep.m.

**Used by:** Summary figure, Command Window display and optional CSV export.

**Table rows:** One selected original problem.

**Table rows name:** Problem, Instance, Recording, Launch identify it;
CentreCount/CentreStatus describe (0,0); ExactMinimum/ExactMaximum span exact labels;
SameSidesExactMinimum/SameSidesExactMaximum restrict exact labels to known sides
matching the centre; ExactPoints/LowerBoundPoints/UnresolvedPoints count statuses;
UnresolvedFraction is unresolved/25; ChangedSidePoints/UnknownSidePoints describe
passing-side evidence. Undefined ranges are NaN in data and N/A in the figure.

```matlab
plot_state_sweep(OutputFolder=fullfile(ecu.io.dataRoot(), ...
    "S4","F1","state_sweep","figures"),ExportFormat="pdf");
```

No export occurs by default. Explicit export writes vector PDFs (or 300-dpi PNGs)
and state_sweep_plot_summary.csv. The axes-drawn summary table supports vector export.
Visible="off" enables hidden plotting. The core function accepts an existing Points
table and optional Title. The original sweep MAT and CSV inputs remain intact.

Present this as a provisional cold-start optimization probe. The scene and frozen
longitudinal speed are held fixed while lateral position and speed error vary;
these combinations need not satisfy the physical plant invariant or be reachable.
