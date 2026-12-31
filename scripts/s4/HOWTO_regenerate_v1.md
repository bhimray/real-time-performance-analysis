# Family 1 - Dataset Regeneration and Experimental Workflow

```text
Original MeasurementData + acquisition evidence + recorded solver configuration
                                  |
                    run_prepare_acquisitions
                                  |
                    dataset/readable/<recording>
                                  |
                       run_prepare_dataset
                                  |
          recordings.csv + dataset/prepared_dataset.mat
                                  |
                  run_prepare_scene_metadata
                                  |
                 recording_scene_metadata.json
                                  |
                 +----------------+----------------+
                 |                                 |
            run_studies                    run_s4_descriptors
       replay / reference / labels        saved descriptor tables
                 |                                 |
                 +----------------+----------------+
                                  |
                       run_assemble_dataset
                                  |
             dataset_v1.mat + canonical A8 tables + coverage
                                  |
              v1_process -> rate_fits -> htf_analyze
                                  |
                       run_plot_processing

Separate experiments using eligible frozen problems and explicit settings:
  A9.12 timing calibration | state sweep | expansion | Gate A
  Gate A: dedicated timing solver -> desktop validation -> target experiments
```

> **NOTE - Official cohort:** Use the prepared-dataset pipeline above for training
> and calibration. The individual runners under `analysis/` support recording
> inspection and historical diagnostics; they are not a second dataset pipeline.

## 1. Objectives and cohort

| Objective | Purpose |
|---|---|
| Dataset v1 | Freeze recorded problems and join validated labels and descriptors |
| H-T and H-F | Analyze iteration requirements and predictive models |
| State sweep | Study controlled state variations using selected problems |
| Gate A | Measure fixed-effort solver execution under contention |

The declared first batch uses training instances **1-20** and calibration instances
**151-160**, with warm and cold acquisition trajectories: **60 trajectories per
family**. Selecting jobs `k = 1:8:153` gives at most **20 launches per trajectory**,
or **1,200 selected launches per family**. Missing launches remain missing; do not
renumber them or manufacture replacements. Offline initialization modes may produce
multiple label rows for the same frozen launch; these are not additional recordings.

The maintained runners currently select **F1**. The selected five-state, N=40
implementation does not establish full four-family assignment conformance.

## 2. Environment and configuration

Run `startup_project` from the checked-out project, then resolve scientific data
through the configured data root:

```matlab
projectRoot = ecu.project.root();
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
```

Use the recorded source/build identity, matching solver configuration and compatible
MATLAB, acados, CasADi and compiler versions. Keep the R2024b laboratory models
compatible; native interfaces must be built for the machine that executes them.

Place the verified recorded configuration at
`dataset/recorded_solver_config.mat`. Confirm that it describes the recorded NLP;
`configMatchConfirmed` is a provenance assertion, not an automatic equivalence test.

> **WARNING - Reference-profile mismatch:** At the time of this update,
> `preparation/run_studies.m` selects `"reference_project"`, while
> `preparation/run_assemble_dataset.m` selects `"reference_mirror"`.
> Choose and freeze one campaign profile in both scripts before running studies
> and assembly. Existing results from another profile are not interchangeable.

## 3. Prepare recordings and freeze the dataset

Run each script separately and inspect its outputs before continuing. Paths below
are relative to `scripts/s4/`; scientific output paths are relative to the F1 data root.

| Order | Runner | Purpose and output |
|---|---|---|
| Optional | `preparation/run_prepare_instances.m` | Generate the declared instance cohort when new scenarios are needed |
| 1 | `preparation/run_prepare_acquisitions.m` | Convert raw measurements into `dataset/readable/<recording>/`, retaining native signal clocks |
| 2 | `preparation/run_prepare_dataset.m` | Use the cohort manifest, freeze exact selected jobs and full recording histories, and save `dataset/prepared_dataset.mat` |
| 3 | `preparation/run_prepare_scene_metadata.m` | Collect acquisition scene evidence into `dataset/instances/recording_scene_metadata.json` |

Keep the raw measurements and original acquisition evidence unchanged. Follow the
[recording contract](RECORDING_CONTRACT.md) for identities and required channels.
`dataset/recordings.csv` identifies the official cohort; an old first-five-recording
inspection folder does not define its scope.

Inspect prepared `Issues` and `Readiness` for each recording, including shortages and
blocked preparation. Preparation performs no optimization solves. Rerun dataset
preparation once after the descriptor refactor so selections contain readable-source
content hashes; older prepared artifacts cannot satisfy the new identity checks.

## 4. Run studies and compute descriptors

### Studies

Run `preparation/run_studies.m` on the saved prepared dataset. It performs the
per-sample replay, reference and label studies, with saved results under:

```text
studies/<recording>/<referenceProfile>/sample_<index>/trial.mat
```

Inspect `allowExecution` and `allowBuild` before launching: both are currently `true`.
These authorize solver execution and native builds respectively. Compatible saved
trials are reused after identity checks; changing a campaign setting requires
matching new results, not relabeling existing trials.

### Descriptors

Run `analysis/offline_tools/run_s4_descriptors.m`. This reads the prepared histories
and computes descriptors for the entire manifest, covering training and calibration.
It does not re-import every raw recording or run optimization solves.

```matlab
recordings = strings(0,1); % Empty selects all prepared recordings.
recompute = false;        % Reuse matching saved descriptors.
```

Use explicit recording names only for focused debugging. Set `recompute = true`
when intentionally replacing descriptor artifacts after relevant changes.

Outputs:

```text
descriptors/<recording>/descriptors.mat
descriptors/descriptor_progress.mat
descriptors/descriptor_progress_Summary.csv
```

| Status | Meaning |
|---|---|
| `saved` | Descriptor artifact computed and saved |
| `reused` | Existing artifact matches the current identity checks |
| `blocked` | Preparation, evidence, configuration or cached identity prevents use; inspect the saved error |

Identity checks include the prepared snapshot, readable content, signal map, scene
evidence and relevant descriptor code. A changed prepared snapshot can invalidate
all descriptor caches. Resolve the reported cause before recomputing. Missing
features stay `NaN` with availability evidence; do not replace them with zero.

> **NOTE - Known feature limitation:** A checked cold recording produced DS0 and
> DS1 descriptors but lacked DS2 prediction-error values because the existing
> warm-start age/shift condition rejected that evidence. The workflow refactor
> does not resolve this numerical eligibility rule. Inspect availability before fitting.

## 5. Assemble Dataset v1

Run `preparation/run_assemble_dataset.m` after the chosen study profile and descriptor
artifacts are ready. Assembly validates identities and sample alignment, then joins
saved labels and descriptors. It performs neither descriptor computation nor solves.
Missing or stale required artifacts stop assembly; preparation-blocked recordings
remain documented in coverage.

| Output | Purpose |
|---|---|
| `dataset/dataset_v1.mat` | Assembled dataset artifact, including tables |
| `dataset/assembly_coverage.csv` | Recording/sample assembly coverage |
| `dataset/descriptor_availability.csv` | Descriptor completeness evidence |
| `analysis/full_dataset/run_write_tables/labels.csv` | Canonical A8 labels |
| `analysis/full_dataset/run_write_tables/descriptors.csv` | Canonical A8 descriptors |
| Same A8 directory: `descriptor_columns.json`, `tables.json`, `labels_row_identity.csv` | Column definitions, export metadata and row identities |

Inspect the reported assembly coverage and `Readiness.HT` / `Readiness.HF` before
analysis. The assembly does not create duplicate generic `dataset_v1_*.csv` tables.

## 6. Process and plot saved results

| Order | Runner | Purpose |
|---|---|---|
| 1 | `processing/v1_process.m` | Process the assembled development dataset |
| 2 | `processing/rate_fits.m` | Fit per-solve convergence-rate models |
| 3 | `processing/htf_analyze.m` | Perform H-T/H-F predictive analysis |
| 4 | `plotting/run_plot_processing.m` | Plot saved processing outputs |

Keep training/calibration separation and instance-level grouping. Verify eligible
rows and exclusions for each feature cohort. Rate fitting and iteration-requirement
prediction answer different questions; do not interpret one as the other.
Statistical settings and expansion criteria must follow the frozen study requirements.

## 7. A9.12 Timing Calibration

Timing calibration is separate from Gate A.

Use distinct full-history Family 1 development samples with an SQP iteration cap of 10.

Execute the timing calibration and normalization workflows using:

- `calibrateTiming`
- `normalizeTiming`

Calibration must correspond to the same machine and measurement session as the execution times being normalized.

Do not merge incompatible desktop and target timing measurements.

## 8. State Sweep Analysis

State sweep analysis is a separate experimental objective.

Relevant entry points:

```text
run_select_sweep
run_state_sweep
```

The state sweep evaluates solver behavior under controlled variations of selected optimization problems.

### Pending Integration Checks

- Official dataset trial discovery.
- Frozen reference-profile selection.
- Recorded configuration path resolution.
- Solver execution guards.
- Compatibility with incremental development artifacts.

Do not launch the complete state sweep campaign until these integration checks are resolved.

## 9. Gate A — Fixed-Effort Timing Experiments

Gate A investigates the effect of computational and memory contention on solver execution time while maintaining a controlled SQP workload.

### 9.1 Preserve the original online solver

The original controller configuration and generated SCALEXIO solver must remain unchanged.

Use the original solver configuration for recorded-problem reproduction and initialization-convention validation.

### 9.2 Generate a dedicated timing solver

Use:

```text
createTimingSolver.m
run_create_timing_solver.m
```

The dedicated timing solver must preserve the recorded optimization problem while applying the Gate A timing configuration.

| Parameter | Configuration |
|---|---|
| NLP solver | SQP |
| QP solver | PARTIAL_CONDENSING_HPIPM |
| Hessian approximation | GAUSS_NEWTON |
| Regularization | CONVEXIFY |
| Globalization | FIXED_STEP |
| Maximum generated SQP iterations | 200 |
| Stationarity tolerance | 1e-20 |
| Equality tolerance | 1e-20 |
| Inequality tolerance | 1e-20 |
| Complementarity tolerance | 1e-20 |
| Minimum step norm | 0 |
| Runtime timing iteration cap | 5 |
| OpenMP | Disabled for target experiment |

The generated solver configurations are isolated:

```text
eo_gate_timing
eo_gate_timing_target
```

The solver can be generated directly from the verified recorded controller configuration. A prepared dataset is not inherently required for solver generation, although the existing runner retrieves its configuration from that dataset.

### 9.3 Desktop validation

Before target deployment:

1. Validate runtime iteration caps of 1, 3 and 10 using suitable frozen problems.
2. Validate recorded versus zero-lambda initialization using the original solver configuration.
3. Generate the dedicated timing solver.
4. Verify the actual pre-solve initialization.
5. Verify that eligible timing solves execute exactly five SQP iterations.
6. Save solver status, executed iterations, timing and convergence diagnostics.

The requested iteration cap alone does not guarantee that the solver executes the requested number of iterations.

### 9.4 Frozen-problem library

Select eligible frozen problems from the available Family 1 development recordings according to the assignment's selection requirements.

Preserve:

- Recording and instance identity.
- Recorded job tick.
- Initial state and parameter trajectory.
- Constraint bounds.
- State and control initialization.
- Equality multiplier initialization.
- Slack initialization.
- Inequality multiplier initialization convention.

Select from the declared prepared Family 1 development cohort. A selected frozen-problem library is distinct from replaying every controller call in the original recordings.

### 9.5 Automated replay harness

Implement a standalone solver replay harness without ASM vehicle dynamics or the closed-loop controller.

MATLAB should automate:

1. Loading a selected frozen problem.
2. Resetting the solver.
3. Loading recorded initialization and problem inputs.
4. Setting the runtime iteration cap.
5. Applying the required lambda initialization.
6. Executing the solver.
7. Validating the result.
8. Saving the logged outputs.
9. Repeating the experiment.

Reset and solve must occur on separate invocations of the existing S-function.

### 9.6 SCALEXIO implementation

After desktop validation:

- Generate and validate the target solver interface.
- Create a standalone R2024b-compatible Simulink replay model.
- Deploy the solver task to SCALEXIO.
- Configure the independent memory-load task on a separate core.
- Calibrate the memory-load levels.
- Execute the required warm-up procedure.
- Perform the prescribed repeated measurements.
- Analyze solver execution time and RTOS task turnaround.

### 9.7 Gate A logged variables

| Category | Logged variables |
|---|---|
| Identity | Recording, instance, job tick, repetition, session |
| Configuration | Requested iteration cap, memory-load condition |
| Timing | Solver time, QP time, linearization time |
| RTOS | Task turnaround, overrun count |
| Numerical | Solver status, executed SQP iterations |
| Convergence | KKT residuals, QP iteration history |
| Initialization | Pre-solve pi, lambda and slacks |
| Validation | Reset acknowledgment, result validity |

Record excluded solves and their exclusion reasons.

Gate A execution must not be triggered automatically by dataset processing or plotting.

## 10. Dataset Expansion

After successful first-batch processing, run:

```matlab
run_expansion
```

Process the declared A7 expansion rounds against available recordings for at most 24 machine-hours.

Record acquisition shortages, incomplete stages and exclusions.

Reuse compatible completed artifacts rather than recomputing them.

## 11. Paths, reruns and historical outputs

Use `fullfile` and `ecu.io.dataRoot()` rather than machine-specific absolute paths.
Prepared sources are stored relative to the scientific data root and resolved on
loading; original build identities remain provenance. Copy the actual scientific
inputs to the other machine as well as the checkout. Path resolution cannot recover
a missing file.

When inputs change, follow their dependencies: acquisitions -> preparation -> scene
evidence -> studies/descriptors -> assembly -> processing. Inspect existing-stage
identity checks before reuse. A descriptor run with `recompute=false` reports stale
artifacts instead of silently replacing them.

The retired first-five-recording `analysis/<recording>/selection` and
`analysis/<recording>/run_descriptors` folders and duplicate S4 preparation/assembly
entry points have been removed. Do not recreate them for the official dataset.
For historical individual-sample inspection, use
`analysis/sample_analysis/run_s4_collect_time_window.m` explicitly when a local
selection is needed. Shared S3b numerical tools remain in use.

## 12. Verification status and remaining work

The inspected saved preparation report contained **60 recording rows**, with
**59 partial**, **1 blocked**, and **822 selected launches**. This is a saved
coverage snapshot, not proof that the newly cleaned pipeline has been regenerated
end to end. Investigate shortages from acquisition evidence; counts alone do not
prove why recording stopped.

The prepared-descriptor contract checks passed, including cache validation,
cross-machine path resolution, source-content changes and blocked-record reporting.
A full cohort regeneration, complete study execution and final dataset assembly
still require campaign validation. State-sweep integration and Gate A target
execution remain separate validation tasks. Consult the maintained [S4 guide](README.md)
and [refactor record](../../docs/exec-plans/active/s4-cohort-descriptor-refactor.md).
