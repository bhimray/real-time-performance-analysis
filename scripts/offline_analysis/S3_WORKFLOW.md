# S3b solver workflow (five-state adaptation)

Run `scripts/offline_analysis/run_scalexio_reference_analysis.m` for a complete caller example. Select the recording, samples, start and reference profile near its top. The core functions accept data and dedicated solver handles; they do not read the base workspace.

```matlab
setup = ecu.offline_analysis.replay_setup(solver, record, config, 200, "warm");
online = ecu.offline_analysis.online_run(record, "warm", onlineSolver, config);
z = struct('Record',record,'Config',config,'Iterate',online.Iterates{end});
refined = ecu.offline_analysis.refine(z, referenceSolver);
reference = ecu.offline_analysis.reference_for(record,"warm",onlineSolver,referenceSolver,config);
```

## Replay and online run

`replay_setup` resets every solve; installs all P columns, nonlinear bounds, hard input bounds, launch equality and cost references; restores warm X/U and any available incoming iterate fields; or uses `ecu.control.initial_guess` for cold starts. Explicit `StageReferences`, `TerminalReference`, `InputLowerBounds` and `InputUpperBounds` are honored. Otherwise references are the current OCP's known zero references (feedforward is embedded in the cost expression), and input bounds come from the saved config.

`InitialIterate` must contain incoming data, not returned telemetry. Legacy imported initialization retains available x/u/z/sl/su/lam; recorded pi stays omitted as requested. SCALEXIO's unrecorded incoming dual/slack fields are reset to zero. `RecordedInitializationComplete` explicitly reports whether the full recorded initialization was available. This does not certify exact full-state reproduction of a SCALEXIO invocation.

`online_run` performs ONE cap-200 solve and retrieves actual stored iterates 0:L from acados. Initial iterate zero is captured before solving; no cap-zero solve occurs. `FirstInputs(:,j+1)` is the physical first input at SQP iterate j. The result also retains the statistics, status, final trajectories and complete offline-computed iterates, including pi. An old solver generated without `store_iterates=true` must be rebuilt; missing intermediate iterates are never reconstructed from separate cap runs.

## Refine and reference routes

`create_solver(config,projectRoot,"reference_mirror")` and `"reference_project"` generate exact-Hessian profiles with all exact Hessian terms, regularization epsilon 1e-8, MERIT_BACKTRACKING, maximum 500 iterations, four 1e-10 tolerances and final-residual evaluation enabled. Remaining OCP/settings come from the archived five-state configuration. Generated source/compile files use the short local cache already documented in the main README.

`refine` restores a complete OFFLINE-computed iterate and solves the same frozen problem with the supplied reference solver. This use of generated pi does not fill the missing recorded incoming pi.

`reference_for` implements the A9.2 decision routes: refine a converged online result, check scaled first-input movement at 1e-4, otherwise solve from the original warm/cold start, check continuation agreement at 1e-6, and retain an unresolved outcome if neither reference resolves. Physical input differences are divided by `[9000;9000;6000]` before Euclidean norms. It retains both attempted candidates and continuation results.

Final residual maxima classify `resolved` <=1e-10, `ref_loose` <=1e-8, otherwise `unresolved`. Nonfinite or solver-failure results are never certified by a stale residual vector. A cap-hit reference can be accepted if its fresh residuals meet the stated criterion. `ref_loose` counts as accepted in the route logic, but retains its flag.

Reference metadata includes the four final residuals, cost, first input, generated solver options, passing sides and a table of scaled input/nonlinear row margins, slacks, multipliers and activity. It reports at-bound counts, minimum at-bound multiplier, minimum inactive margin and weak activity. The activity table excludes fixed launch equalities and slack-positivity rows; its Scope field states this. Five-state passing sides use the frozen recorded station parameter rather than a station state.

## Boundaries of compliance

The project uses five states, physical force/moment inputs and frozen station parameters, as requested. The assignment describes six states, scaled solver inputs and a station state. We do not silently replace the captured OCP, penalties, horizon or condensing settings with that different formulation. Cold-start station-state advancement is inapplicable to this five-state OCP; P stays unchanged.

The online profile adds stored iterates and final-residual evaluation to the archived configuration. These instrumentation changes are recorded in generated JSON. Incomplete recorded initialization remains a limitation on replay certification. Offline-computed continuation iterates are complete.

MIRROR versus PROJECT coverage selection and any FUNNEL/ROBUST/QP-200 fallback must be frozen at campaign level after the required coverage study. These functions do not select a fallback per record or claim that campaign selection is complete. Label generation, full S3 certificate, timeout/failure hooks and sensitivity checks remain separate work.

## Reused and added functions

Reused: initial_guess, constraint_expressions, constraint_bounds, validate_record, solve_record, setup_environment, ocp_nmpc_setup and build_fingerprint. Changed: replay_setup, create_solver, empty_record, import_matlab_run. Added: capture_iterate, restore_iterate, online_run, solver_options, reference_solve, refine, reference_for and reference_metadata. Tests also update the existing MockOfflineSolver to accept the explicit stage setters.
