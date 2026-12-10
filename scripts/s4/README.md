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
