# Five-state offline solver analysis

## S3b extension

See [S3_WORKFLOW.md](S3_WORKFLOW.md) for `online_run`, `refine`, `reference_for`, stored full offline iterates and exact-Hessian reference profiles. Those functions now capture offline-computed pi for continuation; they do not reconstruct missing recorded incoming pi. The original cap-comparison runner now records each trial's initialization policy in `Trials.Setup`. SCALEXIO still restores recorded X/U with unknown incoming duals/slacks reset; legacy MATLAB records also restore available incoming z/sl/su/lam. Earlier primal-only/omit-pi descriptions below describe the SCALEXIO comparison path, not the new complete offline-iterate continuation API.

All implementation functions are in `src/+ecu/+offline_analysis/`. Public entry functions are beside this README. The core analysis takes imported structures or MAT filenames as arguments. The ready-to-run script additionally prepares its own dedicated solver.

## SCALEXIO selections and one analysis call

Run `startup_project` once, then open `run_scalexio_offline_analysis.m`.
Edit the assigned variables at the top and run the script. It makes one call to
`ecu.offline_analysis.analyze_scalexio`, which accepts a recording path or imported
data and either a matching configuration struct or archived manifest JSON path.
The defaults retain rec1_013, all samples, cap 200 and warm starts. Configuration
and recording must correspond; dimensions alone do not establish equivalence.
The strict recorded-initialization gate is retained, not relaxed by this refactor.

Saving is explicit: OutputFolder="" returns results without writing exports.
The example script supplies the existing data/S3b/scalexio-replay parent; recording
names and overwrite behavior are unchanged. Optional Solver=offlineSolver reuses
a dedicated matching solver instead of preparing one. Replay resets/mutates it.
ProjectRoot locates build dependencies, not another scientific-data root.
No plotting or summary printing occurs inside the analysis function.

Plot separately after analysis, with selections assigned first:

```matlab
sampleIndex = 1;
iterationCap = iterationCaps(end);
startMode = starts(1);

figures = plot_offline_analysis(results, ...
    SampleIndex=sampleIndex, Cap=iterationCap, Start=startMode);
```

`create_solver` puts generated compiler files under `<project-parent>/ECUControl/offline/replay/` or the named reference profile folder to avoid Windows compiler path-length failures under the long OneDrive project path. All authored code and saved analysis results remain in the project. A matching build is reused. A change in configuration, source or toolchain rebuilds in the same named folder. The fingerprint is recorded inside `offline_build.mat`. `setup_environment` verifies the installed acados/library commit and compiler version, using valid local paths or the installed SDV dependency fallback. It does not rewrite `config/local.json`. The ready script saves `ConfigSourceFile` with its results. Neither the core nor this script modifies Simulink or the online solver build.

## Run

From the ECU project root:

```matlab
addpath('src', 'scripts/offline_analysis');

% solver and config must describe the SAME five-state solver used for the capture.
% Use a dedicated offline acados MATLAB solver: the runner resets/mutates it.
file = fullfile('results','SCALEXIO','rec1_012_readable','record_readable.mat');
data = ecu.offline_analysis.import_data(file, config);

results = run_offline_analysis(data, solver, ...
    SampleIndices=[41 42 43 291], ...
    Caps=[3 10 50 200], Starts=["warm" "cold"], ...
    OutputFolder=fullfile('results','offline_analysis'));

figures = plot_offline_analysis(results, ...
    SampleIndex=42, Cap=200, Start="warm");
disp(results.Summary)
```

For an existing controller bundle, use `solver=bundle.solver; config=bundle.config;` only after confirming it matches the capture. Do not reuse a solver driving a live controller. The saved desktop build and current SCALEXIO configuration have different slack penalties in this project; matching dimensions alone does not establish model/configuration equivalence. The runner cannot prove equivalence from a solver handle.

You can also pass the readable filename directly:

```matlab
results = run_offline_analysis(file, solver, Config=config, ...
    SampleIndices=42, Caps=[10 200]);
```

A saved MATLAB `run` MAT can be imported without `Config`: its saved configuration is used. A canonical `data` structure can also be supplied. A raw ControlDesk MAT must first go through the project's existing readable converter.

Only sample 1, one cap (`config.max_iter`) and a warm primal start run by default. Saving is opt-in. OutputFolder saves `offline_results.mat` and `summary.csv` in a child directory named for the recording, such as `offline_rec1_013`. A rerun replaces those files. No solver handle is saved. Reload plots with:

```matlab
figures = plot_offline_analysis(fullfile(results.OutputDirectory,'offline_results.mat'), ...
    SampleIndex=42, Cap=200, Start="warm");
```

## What each module does

| Function | Responsibility |
|---|---|
| `import_data` | Dispatch filename/structure input and validate five-state data |
| `import_scalexio` | Extract readable SCALEXIO frozen problems and outputs |
| `read_recorded_grid` | Order input channels by explicit flattened array index |
| `import_matlab_run` | Extract saved MATLAB instances; reconstruct bounds explicitly |
| `empty_record`, `validate_record` | Central record schema and input dimensions |
| `replay_setup` | Reset, install x0/P/bounds and primal guess, set iteration cap |
| `solve_record` | Solve once and collect returned trajectories, slacks, lam0 and stats |
| `compare_recorded` | Compare finite known outputs; count compared elements |
| `run`, `summarize_trials`, `save_results` | Independent experiment loop, table, optional output |
| `plot` | Select one trial and call the separate plot functions |
| `plot_overview` | Timing, iterations, status, cost and input difference |
| `plot_prediction` | Five states and three inputs over the prediction horizon |
| `plot_residuals` | Recorded/offline outer-SQP KKT residual history |
| `plot_slacks`, `plot_multipliers` | Returned all-stage slacks and stage-zero raw lam |

## Recorded values versus assumptions

* `pi` is omitted entirely: no pi get/set, restoration, export or plot.
* Every trial calls `solver.reset()`. A **warm** trial restores recorded incoming X/U only. A **cold** trial calls `ecu.control.initial_guess`. Neither restores dual/slack initialization. These are independent primal-only restart experiments, not exact full warm-start reproduction. The prediction plot always labels the recorded incoming guess as such, including on a cold trial.
* SCALEXIO parameters and nonlinear bounds are taken from decoded solver input arrays. The X/U guess channels come directly from `/assemble_problem`, ordered by explicit column-major indices. Import requires exact equality of their original double timestamps; no interpolation, nearest-time matching or resampling is used.
* Sample `Index` is a one-based recorded sample index. It is not a horizon stage or SQP iteration. Horizon stages run 0..40 for X and 0..39 for U/slacks in the present N=40 capture. The code uses `config.N` and `config.Ts` for new compatible captures.
* `Time_s` is the native capture timestamp. `InputTimeEstimate_s = Time_s - logged solver duration` is an estimate that excludes other task overhead. Horizon plot time is `stage * config.Ts`, relative to the input, not an exact profiler timestamp.
* SCALEXIO returned U0 was not recorded; it remains NaN. Reconstructed X0 is also masked from returned-output comparisons. Remaining returned X/U values follow the existing readable converter's verified shifted-output convention. No applied command is substituted for missing U0.
* Both lower and upper returned slacks are available over stages 0..39. Raw stage-zero lam has 36 components in this capture. Later-stage lam is unavailable. These are **post-solve outputs**, never the same solve's incoming guesses. Legacy signed five-component lam0 is not treated as raw 36-component lam.
* MATLAB-run nonlinear bounds are reconstructed from saved P/mu/config using the current `ecu.control.constraint_bounds`; verify it against archived source before claiming exact fidelity. SCALEXIO inverted recorded bounds are preserved and flagged in each record's `Notes`; no clipping or repair is performed.
* Residuals are outer-SQP KKT residuals, not residuals at every inner QP iteration. Raw residual/statistics arrays remain stored. Only Length rows are imported from the padded SCALEXIO history. For status 4, plots conservatively omit the last row because it can be unevaluated/stale; zero magnitudes display at eps. No raw value is overwritten.
* acados `time_tot`, `time_qp_sol`, `time_lin` are saved in seconds. Summary/plots multiply seconds by 1000 for milliseconds. `CallTime_s` is MATLAB host wall time including call overhead. Desktop timings do not establish target execution time or WCET.
* Each cap is a separate solve from reset. It is not asserted to be an exact prefix of the original solve. Solver failures retain status/output; MATLAB exceptions become explicit Error rows with NaN metrics, never fake successful zero timings.
* Finite known output comparisons use `max(abs(offline-recorded))` and report counts. Input components have different physical units; use individual input plots rather than treating the combined maximum as a normalized accuracy score.

## Later reference/label work

`Records` is the frozen-problem interface and `Trials` is the numeric solve-result interface. Future reference-solve and labeling functions can accept these same structures without coupling to importing or plotting. This implementation does not create reference truth, suboptimality certificates, sensitivity matrices or per-inner-QP histories. Those require their own validated computation and, where needed, additional instrumentation. No unfinished framework is added now.

## Verification

```matlab
addpath('tests/offline_analysis');
test_offline_analysis(pwd);
```

The test imports the actual 395-sample SCALEXIO record and 160-instance MATLAB run in this project, checks missing-output masks, tests independent resets/input installation with a strict mock solver, renders the plot functions invisibly, and checks MAT/CSV output. Mock solver numbers are only test fixtures and never analysis results.
