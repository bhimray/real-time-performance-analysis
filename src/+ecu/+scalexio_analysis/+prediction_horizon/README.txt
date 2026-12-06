SCALEXIO INTERACTIVE PREDICTION AND TIMING ANALYSIS

Run scripts/run_scalexio_prediction_animation.m from any MATLAB folder.
Default record: results/SCALEXIO/rec1_012_readable/record_readable.mat
Profiler: results/SCALEXIO/Profile_2026_11_24_23_25_03_decoded
Output: results/SCALEXIO/rec1_012_prediction_replay (unique export filenames).

Only the right diagnostic viewport scrolls. Use its vertical scrollbar or the
mouse wheel while pointing over the right area. Trajectory and controls stay
fixed. Rows keep pixel heights comparable to the earlier six-panel view.

23 default panels:
- Safety margins, slack, solver time, QP time, runnable time, task time.
- SQP iterations, profiler task spans/start/end, individual overrun events.
- All five input states: lateral error, heading error, speed error,
  lateral velocity and yaw rate.
- Selected solve's four residual histories, using solverHistory.Length rows.
- Eight recorded warm-start inputs: five x_init states and three u_init
  controls. These are actual solver inputs, not reconstructed output forecasts.

All time panels share red cursors, linked X axes and cursor-centered zoom.
Click a time panel to pause inspection without changing the selected forecast.
Play/step/seek restores cursor-follow mode. Zoom windows range 0.2 to 4 s.
Task/runnable/solver histories stay as logged, without invocation shifting.

Residual history uses solver iteration (zero = initial iterate); zero
magnitudes display at eps on a log scale. Warm-start panels use recorded
array columns (zero-based). These nine panels follow the selected snapshot;
they do not share a time-axis cursor and remain available for failed solves.

Profiler events come from decoded binary-derived CSV tables, not sampled
turnaround. mat_comparison.mat supplies the candidate controller stream and
estimated offset. Paired spans have start/end markers; grey x marks unpaired
ends. Interpretation/alignment remain provisional, not exact synchronization
or complete coverage. Original times remain unchanged; display times subtract
the comparison offset.

The left view is local road coordinates (station vertical, offset horizontal)
with equal metric scale. It follows the ego and retains current active
obstacles/envelopes; distant forecast nodes can be outside the close-up.
RoadWindow_m defaults to 35; menu choices 20/35/50/75 m. World XY and the
large road legend are removed.

Boxes use length 4.88 m, width 2.05 m, center offset [-1.56 0] m, height
metadata 1.37 m. Equivalence of recorded reference points to asset origins
is assumed, not independently verified. Ego heading uses local heading error;
obstacles are road-aligned because yaw is unavailable. P supplies the safety
ellipses. Display geometry does not change controller/collision constraints.

Forecasts use reconstructed shifted outputs plus fixed X0; U0 stays NaN.
Forecast time uses an estimated input timestamp, excluding other overhead.
Failed output forecasts are hidden unless raw display is checked, with an
explicit status label. No signal interpolation or native-clock rebasing.
Playback is best effort at rendering speed.

PNG/MP4 captures the CURRENT scroll viewport; scroll to desired panels first.
MP4 needs MPEG-4 support and a visible figure.

API examples:
replayFigure.UserData.Api.Seek(42)
replayFigure.UserData.Api.InspectTime(2.5)
replayFigure.UserData.Api.ScrollTo(0)   % top; 1 = bottom
replayFigure.UserData.Api.Play()
replayFigure.UserData.Api.Pause()
replayFigure.UserData.Api.SavePNG()

Implementation: load_data.m, load_profiler.m, panel_data.m,
animate_prediction_horizon.m, vehicle_footprint.m. Original recordings stay
unchanged. The frame-41 autoscale shape bug was fixed and a live checkbox
toggle across frames 41-43 verified. Redraws commit a consistent time window.

PLOT DETAIL: double-click any diagnostic plot to pause playback and open an enlarged frozen copy with independent zoom/pan. Single-click time plots still positions the shared cursor. Right-click a plot and choose Open enlarged plot as an alternative. Api.PopOut(panelIndex) opens the same detail programmatically. The detail contains the data currently drawn at that snapshot/window; it does not rerun or interpolate the solver.

DISTANCE: two panels are added at the top (25 panels total). distance_step shows bars of s_Vehicle(t_i)-s_Vehicle(t_{i-1}) on native plant timestamps, one bar per recorded interval. Exact zero change produces a zero-height bar. The first increment is unknown (NaN); negative counter changes are flagged and omitted (NaN), not interpreted as traveled distance. No motion threshold or smoothing is applied, so tiny recorded drift remains. distance_total sums valid nonnegative increments from zero; it excludes counter decreases and is a reset-aware estimate, not guaranteed physical path length. Reset/decrease times are marked. The supplied capture has one decrease at about 1.750819 s. These use the approximately 1 ms plant clock, independent of missing controller updates.
