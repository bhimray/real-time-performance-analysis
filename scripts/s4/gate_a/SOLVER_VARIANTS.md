# Gate A solver build variants

Use one numerical factory with explicit instrumentation. Existing legacy solver caches and the ordinary controller are preserved.

| Variant | S-function | Outputs | Full SQP trajectories |
| --- | --- | --- | --- |
| full_iterates | acados_solver_sfunction_eo_gate_timing_full_target | 34 | Stored/extracted |
| no_iterates | acados_solver_sfunction_eo_gate_timing_min_target | 27 | Not stored/extracted |

Ports 1..27 retain exactly the same names/order/dimensions, including pi_all at port 4. Statistics, QP/residual history, final returned plans and lifecycle metadata remain available in both. no_iterates is not zero instrumentation and does not change the warm/cold initialization convention.

## Build or reuse

Open `scripts/s4/gate_a/run_build_gate_solver.m`, set `variant` to `"full_iterates"` or `"no_iterates"`, then run:

```matlab
run("scripts/s4/gate_a/run_build_gate_solver.m")
```

The script creates `gateSolver` and `gateBuild`. `allowBuild=true` authorizes compilation when needed; set false for reuse only. The saved cache must match numerical settings, templates, patches and generated compilation inputs. The S-function MEX is compiled separately from the native solver. Linux registration prepares dependency packaging; it does not build or deploy the SCALEXIO application.

Caches are under `<project-parent>/ECUControl/offline/eo_gate_timing_full_target` and `eo_gate_timing_min_target`. Each contains offline_build.mat, variant_build_manifest.mat/json, its own generated code/MEX and gate_target_registration.json. The native-only identities use `_pc` instead of `_target`; the systematic entry builds the Simulink-capable variant.

BuildId identifies variant plus MEX hash. MAT manifests retain configuration, factory/template source evidence and generated C/header hashes. Linux registration retains source/header/archive hashes and avoids ordinary-controller solver sources. A changed source/header/settings/MEX requires rebuilding; do not hand-edit a MEX/cache and call it validated.

## Switch an existing model

Open the intended model and save/preserve its current edits first:

```matlab
change = ecu.s4.gate_a.selectSolverVariant( ...
    "gateA_target_replay", "no_iterates");
```

For full diagnostics use `"full_iterates"`. Switching edits memory only by default; inspect and save normally, or explicitly pass `Save=true`. The helper refuses a running/unsaved/incompatible model, checks manifest hashes, preserves a saved baseline copy in the selected cache's model_backups folder, changes the function name, and removes/adds only unused full-history sinks. Consumers other than terminators on removed history outputs cause refusal. It checks preservation of every functional connection 1..27 and updates the diagram.

No model is switched automatically by the build script. The legacy PC batch remains on its existing solver unless explicitly selected; numerical verification uses disposable model copies. No application is downloaded or started by these commands.

## Focused verification

```matlab
comparison = ecu.s4.gate_a.verifySolverVariants(AllowExecution=true);
harness = ecu.s4.gate_a.verifyVariantHarnesses(AllowExecution=true);
```

These execute PC solves and save evidence under `dataRoot/S4/F1/gate_a/variant_validation/<timestamp>/`. Compare full final X/U/pi/lam/sl/su across all 10 frozen records at cap 5, with declared absolute 1e-9 and relative 1e-11 tolerances. Cap tests use actual S-functions, including 1/3/5/10, lower/upper clamping, finite rounding, and explicit NaN/Inf rejection. The harness check runs 200 trials per variant on disposable saved-model copies and checks reverse switching. It does not modify the working target model.

Initial implementation verification (2026-12-17): all 10 numerical comparisons matched exactly (maximum tolerance ratio zero); cap commands [0,1,3,5,10,201,2.6] produced [1,1,3,5,10,200,3] in both; NaN/Inf rejected. Both 200-trial harnesses passed and both switch directions preserved first 27 connections. Store the actual validation artifacts/build manifests with the intended study build. Build/validation success does not certify target scheduling, native turnaround association, full-plan usability policy or the paused original-log convention check.

## Regeneration and target use

The maintained factory selects store_iterates before generation and fingerprints the template/settings. The build workflow reapplies the maintained A14 cap patch before S-function compilation. Reset status indexing is generated from enabled standard outputs. Re-run this workflow after regeneration; do not patch output order manually.

Use the no_iterates dependency registration for the target timing application, then verify Linux code generation/linking separately. Record BuildId, Variant and dependency hashes in acquisition/session manifests and keep instrumentations in separate timing series. Task turnaround and capture overhead still need native measurements. The convention check remains ON HOLD. Existing five-state/N40/physical-input deviations remain declared.
