# Family 1 — Dataset Regeneration and Experimental Workflow

## 1. Objectives

The Family 1 workflow consists of four separate experimental objectives:

| Objective | Purpose |
|---|---|
| Dataset v1 | Prepare and assemble the official development dataset |
| H-T and H-F | Analyze iteration requirements, predictive descriptors and model fits |
| State sweep | Evaluate solver behavior under controlled state variations |
| Gate A | Evaluate fixed-effort solver execution under computational and memory contention |

Each objective must be executed independently using its appropriate solver configuration, recorded inputs and experimental settings.

## 2. Environment and Source Configuration

1. Check out the recorded source revision.
2. Configure the matching MATLAB, acados, CasADi and native compiler environment.
3. Run `startup_project`.
4. Preserve the original recorded controller configuration.
5. Verify the configured family data directory.

```matlab
projectRoot = ecu.project.root();
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
```

### MATLAB Compatibility

The laboratory environment uses MATLAB R2024b, while the personal development environment uses MATLAB R2026.

- Preserve the R2024b-compatible SCALEXIO models.
- Rebuild native solver interfaces in the appropriate environment.
- Avoid overwriting laboratory Simulink models with newer-version models.
- Keep experimental solver builds isolated from the original online controller.

## 3. Recording Acquisition and Dataset Preparation

### 3.1 Prepare the instance cohort

Run `run_prepare_instances` when generating or expanding the declared S4 instance cohort.

Preserve the official training and calibration assignments. Evaluation and reserved instances must not be included in development fitting.

### 3.2 Collect recordings

Collect the manifest and recording evidence specified in `RECORDING_CONTRACT.md`, including:

- Original measurement MAT files.
- Actual return trajectories.
- Full-run plant and task channels.
- Solver inputs and initialization values.
- Controller configuration and build identity.
- Recording, instance and acquisition-attempt identities.

Keep the original measurement files unchanged.

### 3.3 Prepare acquisitions

Run:

```matlab
run_prepare_acquisitions
```

Convert the original measurement recordings into readable acquisition artifacts.

Inspect the acquisition preparation summary before continuing.

### 3.4 Inventory available work

Run:

```matlab
run_s4_inventory_work
```

Inspect:

```matlab
pendingWork.Summary
pendingWork.FirstBatchCoverage
pendingWork.Issues
```

Identify available recordings, missing artifacts, completed stages and pending work.

Do not continue when recording identities or acquisition attempts are ambiguous.

### 3.5 Prepare the official dataset

Run:

```matlab
run_prepare_dataset
```

This stage prepares the selected frozen optimization problems and their associated recording identities.

Inspect the reported issues and incremental readiness before enabling solver execution.

Expected intermediate artifact:

```text
dataset/prepared_dataset.mat
```

## 4. Offline Solver Studies

Execute the following stages individually during initial validation.

| Order | Script | Purpose |
|---|---|---|
| 1 | `run_s4_online_replay` | Reproduce recorded optimization problems |
| 2 | `run_s4_reference` | Generate reference solutions using the frozen campaign profile |
| 3 | `run_s4_labels` | Determine iteration-requirement labels |
| 4 | `run_s4_descriptors` | Extract predictive descriptors |

After validating the individual stages, use `run_studies` for coordinated execution and incremental processing.

### Execution Conditions

- Use the frozen campaign reference profile.
- Enable `allowExecution=true` only after checking import readiness.
- Use `allowBuild=false` to reuse matching solver caches.
- Stop when solver cache identities do not match.
- Resume existing per-trial artifacts only when frozen recording, configuration and build identities match.
- Preserve unresolved and unsuccessful outcomes with their recorded status.
- Do not repeat completed reference comparisons unless explicitly required.

## 5. Assemble Dataset v1

Configure verified descriptor signal identities and supplement provenance.

Maintain alignment between:

- Current plant and measurement state.
- Plan-base controller job.
- Measurement and plan age.
- Recorded optimization problem.
- Labels and predictive descriptors.

Run:

```matlab
run_assemble_dataset
```

Expected output:

```text
dataset/dataset_v1.mat
```

Use `run_s4_write_tables` when existing assembled results require table re-export.

Dataset assembly must not trigger new optimization solves.

## 6. H-T and H-F Analysis

Execute the following scripts on the saved development dataset:

```matlab
v1_process
rate_fits
htf_analyze
run_plot_processing
```

| Script | Purpose |
|---|---|
| `v1_process` | Process the assembled development dataset |
| `rate_fits` | Fit the required rate models |
| `htf_analyze` | Perform H-T and H-F analysis |
| `run_plot_processing` | Visualize saved processing results |

Maintain the declared training and calibration partitions and instance-level grouping.

Missing predictive values must not be replaced with zeros.

Statistical defaults and fitted model settings require the assignment's confirmation and freeze process.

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

The current development campaign uses the five available Family 1 recordings. The selected problem library must not be confused with replaying every controller call in those recordings.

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

## 11. Complete Execution Workflow

```text
run_prepare_instances
         |
         v
MeasurementData
         |
         v
run_prepare_acquisitions
         |
         v
run_s4_inventory_work
         |
         v
run_prepare_dataset
         |
         v
prepared_dataset.mat
         |
         +-----------------------------------+
         |                                   |
         v                                   v
run_s4_online_replay               Gate A problem selection
         |                                   |
         v                                   |
run_s4_reference                             |
         |                                   |
         v                                   |
run_s4_labels                                |
         |                                   |
         v                                   |
run_s4_descriptors                           |
         |                                   |
         v                                   |
run_assemble_dataset                         |
         |                                   |
         v                                   |
dataset_v1.mat                               |
         |                                   |
         +-- v1_process                      |
         +-- rate_fits                       |
         +-- htf_analyze                     |
         +-- run_plot_processing             |
         |                                   |
         +-- A9.12 timing calibration        |
         |                                   |
         +-- State sweep (pending fixes)     |
         |                                   |
         +-- run_expansion                   |
                                             |
Recorded solver configuration                |
         |                                   |
         v                                   |
createTimingSolver                           |
         |                                   |
         v                                   |
Dedicated timing solver                      |
         |                                   |
         +-----------------------------------+
         |
         v
Desktop replay and validation
         |
         v
Standalone Simulink replay harness
         |
         v
SCALEXIO deployment
         |
         v
Memory-load calibration
         |
         v
Gate A timing measurements
         |
         v
Gate A analysis
```

## 12. Data Management and Reproducibility

Data root:

```matlab
fullfile(ecu.io.dataRoot(), "S4", "F1")
```

Original recording MAT files and existing S3b results must not be moved or rewritten.

Derived artifacts may overwrite only their designated output files.

Store the following with experimental results:

- Datacard.
- Actual cohort manifest.
- Recording and build identities.
- Solver configuration.
- Experimental settings.
- Exclusions.
- Model fits.
- Measurement environment.
- Timing calibration provenance.

## 13. Portable Paths

- Use document-relative Markdown links for files in the checkout.
- Write acquisition CSV paths relative to the checkout using forward slashes, following the [recording contract](RECORDING_CONTRACT.md).
- Use paths relative to the configured family data directory when the derived manifest format declares that base.
- Resolve paths using `fullfile`.
- Preserve support for older manifest formats using their documented path bases.
- Preserve original acquisition paths and build identities as provenance.
- Supply external files as explicit local inputs and record their provenance.
- Verify file references from another working directory or checkout.

## 14. Current Implementation Status

| Component | Status |
|---|---|
| Original SCALEXIO controller | Existing |
| Family 1 acquisition recordings | Five recordings available |
| Incremental inventory | Implemented; local execution pending verification |
| Dataset preparation | Existing |
| Offline replay and reference studies | Existing; campaign validation required |
| Labels and descriptors | Existing; integration validation required |
| Dataset assembly | Existing |
| H-T and H-F processing | Existing |
| State sweep | Pending integration fixes |
| Dedicated Gate A solver factory | Implemented |
| Dedicated timing solver generation | Pending verification |
| Runtime iteration-cap interface | Implemented in original S-function |
| Gate A automated replay harness | Planned |
| Gate A SCALEXIO deployment | Pending |
| Memory contention experiment | Pending |
| Final Gate A analysis | Pending |