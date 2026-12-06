# rec1_013 recorded-initialization replay

Source-only change: no converter, solver, dashboard, simulation or build was executed.

The default readable input for both entry scripts is now `results/SCALEXIO/rec1_013_readable/record_readable.mat`. Convert the new raw recording with the updated converter first. Then run `run_scalexio_offline_analysis.m` yourself. It selects `1:numel(data.Records)`, warm starts only, and cap 200. The new recording's sample count is used; 395 is not hard-coded.

Before creating a solver, `require_recorded_initialization` checks that every sample contains complete incoming X/U/pi/lam/sl/su stage arrays. Missing arrays cause an explicit error rather than the old zero-dual/slack fallback. Original nonfinite values are not replaced; those produce explicit trial errors when restoration is attempted. Existing `replay_setup` and `restore_iterate` already install these captured arrays, so their restoration code is reused unchanged.

Returned pi, returned slacks and returned stage-zero lam are not substituted for incoming snapshots. All incoming data stays at its recorded sample; there is no one-row timing shift in replay initialization. The reset still makes each replay independent, and QP-internal memory is not serialized; complete incoming NLP data alone is not an unconditional exact-replay certificate.

Results carry `RecordedInitializationEnforced=true` and keep each trial's Setup/Error. The dashboard script loads only results for the same readable file that carry this flag and cover every current sample with warm/cap-200 trials. It refuses older partial/primal-only results. The loader also checks exact sample timestamps and equality of the captured incoming iterates. When a fresh full replay is unavailable, it shows recorded data without fabricating an offline overlay.

The dashboard keeps its bars/time histories as returned recorded-versus-offline multiplier comparisons. The raw multiplier table adds a separate incoming-lam column. State/parameter inspection includes incoming pi at transition zero, and the bounds table distinguishes incoming sl/su from returned sl/su. Values continue to use 17 significant digits. The overlay notes report the actual initialization completeness instead of claiming pi is omitted.

Entry points changed:
* `scripts/offline_analysis/run_scalexio_offline_analysis.m`
* `scripts/offline_analysis/run_scalexio_multiplier_dashboard.m`

Supporting changes:
* `src/+ecu/+offline_analysis/require_recorded_initialization.m` (new)
* `src/+ecu/+offline_analysis/+multiplier_dashboard/load_data.m`
* `src/+ecu/+offline_analysis/+multiplier_dashboard/Dashboard.m`
* `src/+ecu/+offline_analysis/+multiplier_dashboard/update_frame.m`
* `tests/offline_analysis/test_multiplier_dashboard.m` (recorded-output column moved from 3 to 4; test not executed)

The existing replay entry may compile a new dedicated solver when YOU execute it if its source/configuration fingerprint changed. No such compilation was performed during this edit.
