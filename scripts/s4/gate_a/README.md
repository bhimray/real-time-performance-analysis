# gate_a

```text
run_check_replay_convention.m
run_export_library.m
run_prepare_dry_run.m
run_prepare_library.m
target/
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.

## Audit the new Gate_A recordings

```matlab
run_audit_recordings
```

Raw inputs stay under ecu.io.dataRoot()/Gate_A. Derived tables/MAT are written to
S4/F1/gate_a/analysis/new_mat_exports. The detailed REPORT.md and requirements_check.csv
in that directory state the evidence and unresolved S4/A14 items. No target runs
or solver builds occur. The absent-load-model arm is omitted, not replaced by K=0.

Implementation: audit_recordings.m. Exact observed path/device/clock bindings are
required; missing signals fail. Outputs retain all 11 calibration attempts, nine
explicit lab-branch nominal K selections, both available dry-run files, 400 unique
valid results and per-record timings. Current MAT hashes are stored independently
from the lab branch's original MF4 hashes. Calibration is measured, not frozen.
The lab reference is origin/scalexio_model_lab at 66acf18e; no branch was switched.

Table dictionaries: gate_recording_audit_Files (one capture), CalibrationTrials
(one idle attempt), Calibration (one nominal level), Solves (one unique valid solve),
PerRecord (one load/record group). calibration_presentation.csv uses microseconds;
dry_run_presentation.csv uses milliseconds. Meanings, columns, timing association,
units, exclusions and presentation guidance are documented in the output REPORT.md.

The older run_prepare_dry_run generates a protocol from a library/calibration file;
it is not the analyzer of these raw MAT exports. Review/freeze calibration and
supply missing deployment/convention/warm-up evidence before a completion claim.

## Turnaround tables in the audit log

run_audit_recordings prints Presentation.ControllerByRecord: one frozen problem
per row, w=0/w=100 trial counts, controller P05/median/P95 in milliseconds and
high-minus-zero median difference in microseconds. Presentation.TaskTiming shows
one load condition per row, pooled solve-associated controller timings in ms,
load-task median over the final 5 s of common recording coverage in microseconds,
and both overrun deltas. Do not interpret that load window as per-solve load timing.
The controller timing uses the verified next-call counter association, not the
concurrent reset-task turnaround or solver-internal time. These are observed
percentiles, not confidence intervals. CSVs: controller_turnaround_by_record.csv
and task_turnaround_summary.csv. Both nested tables are retained in the audit MAT.
