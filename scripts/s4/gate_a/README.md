# gate_a

```text
run_check_replay_convention.m
run_export_library.m
run_prepare_dry_run.m
run_prepare_library.m
target/
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README.
Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.

## Prepared-record inputs
Rerun `scripts/s4/preparation/run_prepare_dataset.m` after updating the code.
Preparation derives `LoggedObstacleActive` from complete logged returned X/slacks
and frozen parameters/bounds using the current five-state A9 row thresholds.
Missing evidence stays empty. It does not create solver results.

Inspect `prepared.GateReadiness` and
`dataset/prepared_dataset_GateReadiness.csv`. The library and convention runners
now use `ecu.s4.gate_a.listPreparedRecords(prepared)`; legacy study `trial.mat`
files and reference solves are not prerequisites for these Gate A inputs.

`LoggedIterates` is preserved when genuine indexed frozen evidence supplies it;
otherwise it is an empty cell. Residual/QP-iteration histories and final returned
plans cannot reconstruct intermediate full SQP iterates. The convention check
requires those histories and stops if absent. Collect them with additional logging
or supply a verified FrozenEvidenceFile bound to the same recording/build/time.
Preparation and candidate discovery do not execute solvers. Library eligibility,
convention replay and S-function tests remain separate explicitly enabled steps.

## Internal 10-record PC replay
Run `result = ecu.s4.gate_a.runPcBatch;` after exporting gate_target_library.mat and building the timing S-function. `Run=false` loads/checks the saved models/components/gateA_batch_pc.slx without solving. The saved gateA_batch_pc model contains frozen numeric payloads, a reset-acknowledged driver and one-sample delayed feedback. Each record solves once; wrong returned IDs, missing valid results or reset timeout fail the sequence. The runner loads the existing model and assigns the selected packed inputs; it does not create or rewire blocks. Existing gateA_replay_harness is preserved.

MAT/CSV sessions are saved under dataRoot/S4/F1/gate_a/pc_replay/<timestamp>/gate_pc_results*. Files include the record-key table, scalar result table, selected native simulation logs, original payloads and solver build metadata. Check Passed and exactly one ordered row per exported record. This checks completion, cap, accepted status and finite first inputs; it does not certify full usability or the 20-record convention. PC solver time is not SCALEXIO task turnaround. Full SQP histories are not logged by this batch harness.

Build/switch full_iterates versus no_iterates through the [solver variant workflow](SOLVER_VARIANTS.md). One entry: run_build_gate_solver.m. No automatic model switching or deployment.

Track completion and remaining evidence in [DELIVERABLES.md](DELIVERABLES.md); update it after each verified milestone.
