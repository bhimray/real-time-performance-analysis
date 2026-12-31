# Gate A preparation: Slide 2 and Slide 3

```matlab
startup_project
[figures, report] = plot_gate_preparation;
```

Reads the existing S4/F1/gate_a/analysis/new_mat_exports/gate_recording_audit.mat.
No raw recordings, target code or statistical fits are modified. If the audit
is missing, run run_audit_recordings first; no guessed data or alternate file is used.

| Function | Purpose |
|---|---|
| plot_gate_calibration.m | Slide 2: nine nominal load levels versus measured load-task turnaround |
| plot_gate_dry_run.m | Slide 3: per-record aligned controller turnaround, w=0 versus w=100, plus median-difference panel |
| plot_gate_preparation.m | Create both figures, optionally export PDF/PNG |

## Slide 2

X is the nine nominal categories 0,1,2,5,10,25,50,75,100%, equally spaced for
readability; do not interpret category distance as proportional load distance.
Y is native load-task turnaround in microseconds. Blue points/line show measured
medians, bars show observed 5th/95th percentiles; dashed gray shows the saved
target. Nominal 100% targets 900 microseconds, not 1000. Calibration is measured
but not frozen; intermediate levels undershoot nominal targets. K=0 retains
load-task overhead. Percentile bars are not confidence intervals.

## Slide 3

X is the frozen problem ID. Y is counter-aligned controller-task turnaround in
milliseconds, not solver-internal time. Blue circles: w=0; orange squares: w=100.
Points are per-record medians with observed P05/P95 bars over recorded repetitions.
Both conditions use the exact integer record IDs, with no positional offsets.
The lab-library mapping is explicit: IDs 1-5 obstacle-inactive, 6-10 active.
The table is not drawn in the figure; counts and overruns remain in the audit output.
The absent-load-model condition is omitted, not fabricated or treated as w=0.
This is S4 preparation evidence, not a full S6 Gate A verdict.

Both individual functions accept an optional audit MAT path, Title and Visible.
The returned tables are original plotted source rows; no unit changes replace
those raw table values. Calibration is in report.Calibration; dry-run groups in
report.DryRun. Definitions remain in the audit output REPORT.md.

```matlab
plot_gate_preparation(OutputFolder=fullfile(ecu.io.dataRoot(), ...
    "S4","F1","gate_a","analysis","new_mat_exports","figures"),ExportFormat="pdf");
```

No files are exported by default. PDF export is vector; PNG is 300 dpi. Individual
figures are returned as figures.Calibration and figures.DryRun.


The dry-run figure now contains two vertically stacked plots and no table. The
lower panel is (w=100 per-record median) minus (w=0 per-record median), in
microseconds, at exact integer record IDs. Positive means slower at high load.
This is a difference of medians, not a median of repetition-paired differences;
no confidence interval or causal/Gate A verdict is implied. The third output
from plot_gate_dry_run returns RecordId, MedianZero_ms, MedianHigh_ms and
MedianDifference_us; the wrapper returns it as report.DryRunDifference.
