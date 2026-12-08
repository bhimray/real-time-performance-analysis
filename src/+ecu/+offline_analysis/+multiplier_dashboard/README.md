# Stage-zero multiplier replay dashboard

Open `scripts/offline_analysis/run_scalexio_multiplier_dashboard.m` in MATLAB and press Run. It loads the 395 recorded samples and archived configuration without running or building a solver. If a matching saved offline analysis exists, its latest MAT result is loaded and its path printed.

The dashboard keeps a shared recording-time cursor. Play advances at elapsed wall-clock time times the selected speed; reverse play moves backward. Pause, restart, previous/next sample, a time slider, a numeric sample selector and Next fail allow exact recorded-sample inspection. Next fail means the next nonzero recorded solver status, including iteration-cap hits.

The left side stays fixed. It contains all 36 stage-zero multipliers for the selected record and tabs with exact numeric multiplier values, all five input states, all 19 stage-zero parameters, five constraint lower/upper bounds and returned stage-zero lower/upper slacks. The solve/overlay tab selects the offline cap and start and reports diagnostic notes.

The right side scrolls vertically through synchronized time histories: selected multiplier, solver/QP time, status, SQP iterations, actual recording interval, all five input states, cost, stage-zero lower/upper slacks and last evaluated outer-SQP residuals. Two additional plots show the selected record's complete outer-SQP residual history and QP iteration counts. Those last two axes use SQP iteration, not recording time, so no recording-time cursor is drawn on them. Choose a time window or Full; each time plot rescales to values inside that window.

## Reusable entry

```matlab
app = ecu.offline_analysis.animate_multipliers(data);
app = ecu.offline_analysis.animate_multipliers(file, Config=config, Results=results);
app.seek(app.Data.Time(291));
app.step(-1);
app.play(-1); % reverse
app.pause();
app.close();
```

`data` can be the canonical structure from `ecu.offline_analysis.import_data`. `Results` is optional and accepts an offline result structure or its MAT filename. Closing deletes the playback timer.

## Accuracy and interpretation

* This is recorded-data playback, not Simulink execution or a new optimization.
* All recorded timestamps are retained. Between records, the state/multiplier snapshot holds the last record at or before the cursor. The header shows both times and the hold age. No interpolation or synthetic samples are introduced. Sample stepping visits every recorded sample, including intervals around overruns.
* Dots on time histories represent individual samples. The yellow marker identifies the held record; the red line is the shared cursor, which can fall in a gap. At high playback speed, display refresh can skip frames; pause and sample-step for exhaustive inspection.
* Offline overlays match exact recorded sample index and timestamp and require the same recording Source. Missing offline samples show NaN/unavailable, never a held result from a different solve. Failed MATLAB trials are reported as errors. Nonzero solver statuses remain visible.
* Multipliers and slacks are returned outputs. The five displayed states are recorded input x0 values. Returned U0 is unavailable and is not replaced with the warm guess or the applied input.
* The 36-component mapping applies to the current five-state / three-input / five-soft-constraint solver. `component_map.m` defines it in one place. Initial-state multipliers arise from equal lower/upper bounds fixing x0. Slack-bound multipliers near 1e6 can arise from the linear slack penalty; they are not themselves violations.
* The log bar option hides nonpositive values only in that display; the raw table is unchanged. Residual plots use absolute values with zero displayed at eps. For status 4, the potentially unevaluated last residual row is conservatively omitted from plotting. Stored residual arrays are unchanged. Residuals are outer-SQP histories, not per-inner-QP residuals.
* Numeric inspectors format doubles explicitly with 17 significant digits, including very small nonzero values. These are display strings; original numeric arrays remain in `app.Data`. Copy or horizontally scroll a table cell to inspect its full value.
* Displayed durations are recorded seconds multiplied by 1000. Input-time estimates, where present in notes, remain estimates. The dashboard makes no new CPU-utilization or WCET claim.

## Modules

`animate_multipliers.m` is the public entry. `load_data.m` checks data and overlay provenance; `component_map.m` names components; `history_panels.m` declares scalar plot data; `Dashboard.m` creates controls and manages playback; `update_frame.m` updates the synchronized view. Add a scalar history in `history_panels.m` without changing the playback controls.
