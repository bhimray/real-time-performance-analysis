> Start with the [detailed Family 1 runbook](runbook/README.md): exact run order,
> input settings, outputs, stop/resume rules and remaining integration blockers.
> Follow that guide for the current incremental workflow; the overview below
> includes earlier pilot/legacy assumptions. The complete unattended study is
> not yet commissioned.

# S4 — Family 1

Dataset -> processing -> rate fits -> H-T/H-F -> state sweep -> Gate A preparation.
Entry scripts have values at the top and one main objective call. Numerical kernels
remain in `ecu.offline_analysis`; S3b evidence, raw recordings and ordinary solver
caches are not replaced by these scripts.

| Step | Runner | Inputs -> outputs |
| --- | --- | --- |
| 1 | preparation/run_prepare_instances.m | Round 0 or 1:10 -> seeded instance library |
| 1 | preparation/run_prepare_dataset.m | Verified recordings.csv -> imported regular selections |
| 1 | preparation/run_studies.m | Selections -> resumable per-sample warm/cold trials |
| 1 | preparation/run_assemble_dataset.m | Trials + verified feature/run evidence -> dataset_v1.mat, CSVs, datacard |
| 1 | preparation/run_expansion.m | Successful first processing + available future recordings -> A7 rounds within 24 hours |
| 2 | processing/v1_process.m | Saved dataset -> label/status tables and paired counts |
| 2 | plotting/run_plot_processing.m | Saved dataset -> figures only |
| 2 | processing/run_calibrate_timing.m | Distinct F1 records + actual fingerprint -> A9.12 c_ref |
| 3 | processing/rate_fits.m | Saved warm histories -> fitted windows/rates/R²/exclusions |
| 4 | processing/htf_analyze.m | Exact labels + complete descriptors + splits -> H-T/H-F tables/models |
| 5 | state_sweep/run_select_sweep.m | Saved cold references -> seeded eligible selection |
| 5 | state_sweep/run_state_sweep.m | Selection + verified solver caches -> new 25-point sweeps |
| 6 | gate_a/run_check_replay_convention.m | Genuine logged iterates + online solver -> 20-record comparison |
| 6 | gate_a/run_prepare_library.m | Logged activity + timing solver -> up-to-10-record eligibility library |
| 6 | gate_a/run_export_library.m | Library -> frozen target port payloads |
| 6 | gate_a/run_prepare_dry_run.m | Library + measured calibration -> randomized three-arm protocol |

## Before collecting data
Read [RECORDING_CONTRACT.md](RECORDING_CONTRACT.md). Instance IDs are scenario
identities, not recording suffixes. Training: 1–150; calibration: 151–200.
First batch: 1–20 and 151–160. Repeated trajectories remain distinct recording keys.
The sample map binds controller k to native imported RecordIndex without rounding
timestamps or filling missed calls. S4 selects k=1:8:153, not status-based S3b samples.

Use matching configuration/build identity and full returned plans/history channels.
Missing records/features stop the dependent objective; no zero filling or fake pass.
Future returned activity is used only when source provenance explicitly says
recorded_returned_solution. Existing S3b proxy outputs are not changed.

## Execution and reproduction
1. Run `startup_project` from the source checkout.
2. Prepare instance definitions; collect/export the recording evidence contract.
3. Set the manifest/config/input paths in each entry script. Configuration examples
   are placeholders for files you will collect, never generated test recordings.
4. Run preparation. Review its Issues before enabling study execution.
5. `allowExecution=false` and `allowBuild=false` guard expensive work in execution
   runners. Enable execution deliberately; building additionally needs explicit intent.
6. Assemble the dataset, then run saved-data processing/rates/HTF. Plotting is separate.
7. Sweeps and Gate eligibility create new solves. Calibration and dry-run measurements
   require SCALEXIO commissioning; a generated protocol is not hardware evidence.

No evaluation split is processed. Statistical defaults follow A9.1/A16: no-interpolation
order-statistic quantiles; instance-level five-fold CV; training-only scaling; paired
2000-resample trajectory bootstrap, seed 20261116. These are development defaults,
not an invented PI approval or analysis freeze.

The target memory C source and [commissioning guide](gate_a/target/README.md) are
provided. A working ConfigurationDesk application/core mapping cannot be certified
without target setup, compilation and measured logs. Those operations are not run
by installing this code.

Source: [GitHub](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06).
[Requirements](../../docs/references/requirements.md) | [Baseline](../../docs/references/implementation-baseline-and-deviations.md)

## MeasurementData preparation input

`preparation/run_prepare_acquisitions.m` now points to
`<dataRoot>/S4/F1/MeasurementData` and selects `SourceLayout="measurement_data"`.
It discovers all MAT files recursively under training/calibration and warm/cold;
readable output remains `<dataRoot>/S4/F1/dataset/readable/<recording>/`.
The default prepareAcquisitions API retains SourceLayout="acquisition" for existing
acquisition-manifest callers. The verified direct solver decoder now supports Out1?Out26 and the run_control
launch tick. The old shifted-prediction layout remains supported separately.
Run `startup_project`, then `run_prepare_acquisitions` to prepare the whole raw
folder. No solver is created or called by this preparation stage. Each output MAT
contains `record`; all native channels/samples/clocks are preserved. Direct solver
values are exposed under `record.solverOutputs`, with a `PortMap`; returned X/U are
under `record.horizon.X` and `.U`. Inputs and incoming initialization remain separate.
The batch prints progress and writes `readable_preparation_summary.csv` in the
readable root. Inspect every Status/Reason, not merely whether the script returned.
StoppingExitObserved=false remains explicit when the capture ends in state 4.
This does not certify a complete stopping tail or a successful closed-loop outcome.

Validation (2026-12-14): five targeted contract tests passed; one real warm and
one real cold recording prepared in memory with exact native-sample verification.
The two files had 266 and 187 solver samples respectively. These checks saved no
recording MAT files and ran no solvers. The remaining 58 recordings have not been
converted by the agent. The recording/configuration manifest, offline label/reference
studies and assembled dataset are subsequent steps before `v1_process`.

## Manifest handoff after readable preparation

Run `startup_project`, then `run_prepare_dataset`. If recordings.csv is missing,
the runner indexes readable_preparation_summary.csv and the existing acquisition
metadata under isolated_runs. It reuses the saved instance library; scenarios are
not redrawn. The owner confirmed on 2026-12-14 that the archived replay configuration
matches the recorded controller; extra S-function ports only add recording I/O.
A stable copy is kept as dataset/recorded_solver_config.mat. No solver is built or
called by this step. Existing manually supplied manifest rows remain authoritative.

For EvidenceMode=readable_direct, full verified readable channels are the frozen
input/output evidence. Empty supplemental FrozenEvidenceFile/SampleMapFile fields
mean native evidence is used, not that values are fabricated. Actual result job IDs,
run IDs and original numeric clocks define the map. Reset/no-result rows are not
invented solver jobs. The full original recording remains unchanged. Only genuine
history results for the same run are used. The saved combined library is supported
as InstanceFile; no duplicate per-instance MAT files are needed.

All 60 source rows stay listed, including failed preparation. prepared_dataset.mat
contains Issues and Readiness; its Readiness CSV reports selected label counts,
complete/partial/blocked coverage, missing required k and reasons. Missing label jobs
are never filled or renumbered. The inspected warm/cold examples had 15/11 of the
20 requested labels respectively; this is partial coverage, not full S4 conformity.
Resolve recorded issues before run_studies; its existing fail-closed gate remains.
Descriptors/run-outcome supplements are separate evidence contracts for assembly;
empty paths do not certify those downstream quantities. Raw acquisitions are not
repeated, and offline studies have not been run by this manifest maintenance task.
