# S4 first-five warm/cold analysis subset

This folder copies the S3b script hierarchy and reuses ecu.s3b/ecu.offline_analysis
numerical kernels. Original S3b scripts/data/results remain unchanged. Copied runnable
filenames use run_s4_ prefixes to avoid MATLAB path collisions. The earlier manual
sample_selection.m/run_collect_time_window_s4.m/run_inspect_samples_s4.m files remain
untouched; the new batch uses the preparation scripts below.

## Inputs and selection

- Raw index: dataRoot/S4/F1/MeasurementData/training/{warm,cold}.
- Exact instance IDs: 1–5 for each source mode; actual filename/attempt identities
  are frozen in selected_recordings.csv. Duplicate/missing requested inputs stop.
- Readable sources: existing dataset/readable files; no raw/readable duplication.
- Configuration: dataset/recorded_solver_config.mat, previously confirmed by owner.
- Default selection: five distinct genuine valid jobs per recording, distributed
  across 3–6 seconds after Running starts. Values are at the top of the preparer.
- No rounding/interpolation or filling shortages. The output count is 25 warm-source
  plus 25 cold-source frozen problems. Source mode is not the replay start.
- Every frozen problem runs both replay starts: 100 online trials, up to 100 label
  rows after one profile is selected, and 200 reference outputs across two profiles.
- StoppingExitObserved flags remain retained. This subset is not the full S4 v1 grid,
  S5 coupling selection or an assignment-completeness certificate.

## Run order

Run startup_project first so the maintained script folders are discovered.

```matlab
run_s4_prepare_selected_records  % 	Extract individual optimization problems
run_s4_online_replay             % 	Replay optimization problems using the online solver
run_s4_reference                 % 	Generate MIRROR and PROJECT reference solutions
run_s4_compare_references        % 	Evaluate reference agreement
run_s4_labels                    % Calculate iteration-needed labels
run_s4_descriptors               %  Calculate problem and state descriptors
run_s4_write_tables              % 	Generate analysis tables   
```

Execution scripts have allowExecution=true for deliberate interactive use;
allowBuild=false reuses matching compiled caches and stops if rebuilding is needed.
 Building is a separate
operator action; S-function recording ports are not required by desktop solver APIs.

run_s4_prepare_recordings only validates/saves the input index because the readable
files already exist. run_s4_collect_time_window is an alternate entry for the same
bounded preparer. run_s4_inspect_samples displays the selected inputs/diagnostics.
run_s4_cap_study is optional. Reference_for already performs its required refinement;
run_s4_refinement is an optional diagnostic after the reference profile is selected.

The six summary runners are under summary/. Checks/failure tests/reporting/plotting
were copied too; objectives needing dedicated solvers, measured target evidence or
full-history outcomes still require those inputs. Copying a script does not certify
that experimental evidence exists. No copied check is run automatically.

## Reference decision and safety

Both reference profiles are saved independently. Comparison reuses existing Check 10:
most strict resolved outcomes, then fewer mean iterations; an exact tie chooses
MIRROR. Loose/unresolved outcomes and activity availability remain in the report.
Missing/inconsistent trials block selection. A requested fallback route produces
review_required, not a fabricated choice. Labels cannot run before a selected choice.
Selection/reference-file changes invalidate the choice and require comparison again.

The formal Check 10 activity/cohort verdict remains separate from the saved profile
recommendation; this is a selected one-family study, not the four-family pilot.

## Output map

```text
dataRoot/S4/F1/analysis/
  selected_recordings.csv
  selected_samples.csv
  selection_summary.csv
  <recording>/
    selection/<recording>_selected_records.mat
    run_online_replay/sample_000001/online_replay.mat
    run_reference/{reference_mirror,reference_project}/sample_<original ID>/{warm,cold}/references.mat
    run_labels/labels.mat
    ...other requested objectives
  selected_checks/check_10/paired/10.json
  reference_comparison/reference_choice.mat
```

sample_000001 in the online folder is the existing batch-case container: its indexed
Outputs grid contains all five selected samples and both starts, not just one sample.
MAT study variable is result; choice variable is artifact. The selection variable is
selection. Original sample IDs/native times/configuration accompany the data. Each
new S4 data directory gets a README map. Derived objectives overwrite only their own
recording-based outputs. Previous S3b outputs and the main S4 dataset remain untouched.

## Implementation validation (2026-12-14)

Six targeted tests passed for nearest native selection, shortage handling and the
reference decision gate. Read-only discovery found ten expected inputs. One actual
warm and one cold recording each selected five genuine native jobs in memory for the
3–6 s window. Nothing was saved by that check, and the other eight inputs were not
converted by the agent. Actual replay/reference/label outcomes remain to be produced.

## Separate fallback workflow

Use [fallback/README.md](fallback/README.md) when reference comparison requests
fallback review. Saved diagnostic/comparison scripts never call a solver. Execution
is explicit; route caches and outputs remain separate from baseline MIRROR/PROJECT.
Labels and affected checks consume the current selected fallback evidence/root.

## Selected-cohort dataset handoff

After compatible saved labels and descriptors exist, use
`preparation/run_s4_assemble_dataset.m` before `v1_process`. It reads the selected
campaign reference choice and preserves source/job mapping. See the
[assembly guide](preparation/README.md#assemble-the-selected-analysis-outputs-for-v1_process).
This selected training subset is not a full S4/calibration dataset.
