# Reusable Simulink experiments

## Ordered implementation
1. Contract: ecu.simulation.signal_contract describes stable IDs, sources, sizes and rates.
2. Preparation: ecu.simulation.prepare_vehicle loads one A6 lane and prepares numeric parameters.
3. Input: ecu.simulation.make_input applies explicit workspace bindings and model settings.
4. Execution: ecu.simulation.run archives raw output before extraction and records failures.
5. Extraction/validation: ecu.simulation.extract_logs preserves individual clocks; validate_run checks the contract.
6. Storage/discovery: immutable per-run folders, JSON manifest, rebuildable catalog.
7. Analysis: ecu.analysis.get_signal, list_signals and plot_signals work offline.
8. Batch: ecu.simulation.run_batch executes serially, returning small result records.

No model is edited or built by this pipeline. A successful simulation is distinct from valid research logging.
Simulation startup/compilation is not ECU execution timing. Desktop runs do not certify A9 hardware compliance.

## First use
Open the MATLAB project. Add scripts/simulation and experiments/week02 if the project does not already include them.
Run plan = plan_simulink_run(); inspect plan.variables and plan.channels before simulation.
The supplied variable names are explicit proposed bindings: edit plan.bindings to match your model parameters.
Constants must reference executionCap, executionEnable and executionReset. Warm-start delays must reference
initialXguess and initialUguess. No runner can override hard-coded Constant or Delay values.
Use plan = plan_simulink_run(LoggingProfile="debug", StopTime=0.1) for the first wiring test.
Then result = ecu.simulation.run(plan).
Research profile is the default and requires pre-solve replay signals. Debug data is not marked research-ready.
Check result.validation and the manifest after every run.

## Model logging checklist
Use unique custom logging names:
- plant_state: Integrator output [7 1], at 0.001 s major steps.
- controller_measurements: bus x [5 1], vx scalar, s scalar, sampled at 0.05 s before preparation/solve.
- command_candidate: bus Fx, Fy, Mz, at controller ticks.
- command_applied: same elements after command selection, at controller ticks.
- execution: bus cap, enable, reset, at controller ticks.
- solver_outputs: complete raw solver bus at controller ticks; children use exact generated spellings:
  solver_status, sqp_iter, cost_value, CPU_time, CPU_time_qp, CPU_time_lin, KKT_residuals,
  utraj, xtraj, slack_values, qp_iteration_history, residual_history, history_length, lam_stage0.
- replay: bus x_init, u_init, parameter_traj, lbx_0, ubx_0, lh, uh, lh_0, uh_0,
  recorded immediately before each solve at controller ticks.
Research replay additionally requires a documented initialization policy. If hidden dual/slack/QP memory is
retained, these primal records alone do not guarantee exact replay. Add those ports and contract rows before
claiming exact initialized-solver reproduction.
Full-controller timing needs an instrumented signal covering preparation through warm-start update.
The runner does not invent that measurement.

Log with decimation 1, no last-N truncation. Disable unnecessary logging elsewhere.
Do not log histories at plant rate. No plot blocks are required.
Rename/change a source through plan.channels.source, keeping its stable ID unchanged.
If generated KKT/timing leaves were renamed in your adapter, use those exact names in the source map.
Controller updates at the final stop time are retained in raw data and excluded from normalized controller
records (t < stopTime); plant endpoint is retained. Measured controller records therefore use [0, stopTime).

## Data and traceability
Each run directory contains data/raw.mat, data/run.mat, data/controller.csv, metadata/request.mat,
metadata/manifest.json, metadata/channels.json and metadata/validation.json.
Raw data is saved first. request.mat contains the resolved scenario, configuration and initial conditions.
Manifest carries model/dictionary/source/build checksums, requested settings, run status and data checksums.
BuildDirectory must identify the generated solver used by the model; the user verifies model reference selection.
Do not put a live solver object in a plan. Add external files to plan.provenance_files.
The run directory is never reused. Missing required channels fail validation; data is retained.
Catalog: ecu.simulation.catalog(resultsRoot) rebuilds a table from manifests; it need not be saved.
Failed compilation may produce no SimulationOutput; the manifest preserves its error report.
Saving to disk happens after sim; for very large simulations use a separately configured streaming backend.

## Offline examples
runs = ecu.simulation.catalog(resultsRoot);
runs(runs.family_id == 1 & runs.iteration_cap == 3, :)
data = load(fullfile(result.directory,"data","run.mat"),"run");
ecu.analysis.list_signals(data.run)
s = ecu.analysis.get_signal(data.run,"vehicle.lateral_error");
plot(s.time_s,s.values)
ecu.analysis.plot_signals(fullfile(result.directory,"data","run.mat"), ...
    ["vehicle.lateral_error","controller.measurement.e"], ...
    TimeWindow=[0 8], PlotId="tracking_error");
Each exported plot has an analysis UUID, source MAT SHA256, IDs, time window, scale factors,
and plotting source checksums. Series keep original clocks; no implicit interpolation/filtering.
Use separate plots for quantities with different units. Scaling must be explicit.
MAT is authoritative; CSV contains scalar controller channels only.
Actual timestamps and sizes are stored in run.signals, not inferred from sample indices.
History buffers retain all rows plus valid length; get_history trims padding and identifies initialization.

## Extension
For another model, build a plan with its own bindings, contract and metadata. Keep execution/storage unchanged.
For another backend, produce run.signals with id, time_s, values (components x samples), unit, source and dimensions.
Existing MATLAB run files are supported by get_signal through the shared contract's legacy mappings.
Do not edit raw MAT archives to change plots. Create a new analysis output directory.
Serial execution is deliberate: native solver and target toolchain parallel safety have not been validated.

## Known limits
Synthetic logs validate extraction/storage/plotting; actual vehicle_cl must be checked after logging is connected.
No automatic target deployment, MEX generation or Simulink block creation.
No reference-result, finite-difference K0 or cap-sweep replay solver is introduced here.
This pipeline supplies their traceable input records; those numerical analyses remain separate.
