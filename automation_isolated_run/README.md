# Isolated Family 1 mapping and one-run test

Run these scripts from the R2024b checkout root using the lab Python 3.12 interpreter.
They use the selected JSON instance as the source of truth. They never modify its
seed, draws, logical stations or other values, and never generate replacement instances.

| File | Purpose |
|---|---|
| map_instance_2_modeldesk.py | Default: apply one instance to the existing ModelDesk UI and verify readbacks. No Save, Download, Reset or Start. |
| run_single_isolated_run.py | Default: preview one run. `--run` explicitly applies, downloads, synchronizes, resets and records exactly one maneuver. |
| isolated_mapping.py | Shared conversion and verified Family1-template editing logic. |
| _common.py | File selection, CLI arguments and scientific evidence paths. |
| test_isolated_mapping.py | Hardware-free tests. |

## Map instance 1 and see the changes

Keep the dedicated ModelDesk project/experiment open on Family1, with its maneuver
Waiting (5). The existing ignored `config/automation/scalexio_lab.local.json` supplies
the exact project, experiment, road and scenario names. No different project is opened.

First inspect the conversion without any application connection:

```powershell
python automation_isolated_run/map_instance_2_modeldesk.py --instance 1 --preview
```

Then apply it to the open ModelDesk UI:

```powershell
python automation_isolated_run/map_instance_2_modeldesk.py --instance 1
```

The default selection is Family 1, instance 1, warm, repetition 1. Select another
instance with `--instance 2` after exporting that definition into the campaign, or
supply `--instance-json path/to/F1_0002.json --instance 2`. `--campaign` can select
another campaign JSON. This adapter deliberately rejects other families until their
road/template contracts have been implemented; it must not apply a straight-road
template to a curved-road instance.

Inspect ModelDesk after mapping. The script changes its in-memory scene; it does
not save your project or download anything to the target. A derived mapping report
is written under `<data root>/S4/F1/isolated_runs/mapping/` and can be replaced by a
repeat mapping of the same job. If mapping fails, inspect the partial-edit report;
automatic rollback is not claimed. Reload a preserved template if necessary.

## Coordinates, units and profiles

- JSON ego station remains 0. Default road origin is 25 m, configurable with
  `--origin-m`. Ego and both fellow absolute positions receive `origin + JSON station`.
  For current instance 1: ego 25 m, lead 58.6104295313 m, target 48.8201322117 m.
- JSON speeds are m/s; ModelDesk initial/reference/velocity-profile values are km/h
  and receive `speed * 3.6`. Initial/reference speed for instance 1 is about 79.0582 km/h.
- Initial heading is converted from radians to degrees; lateral offset remains metres.
  Existing template lane selectors 0 and 1 represent the ego/adjacent lanes. Verify
  the actual lateral sign and heading conventions through native initial-state readings
  before declaring coordinates commissioned. UI readback is not that evidence.
- Both lane widths and road friction come from JSON. Other geometry/road objects
  are preserved. This mapper does not create another road or reorder maneuvers.
- The lead uses position -> constant velocity -> signed constant acceleration ->
  zero velocity. It replaces StopWithin and appends one stop segment if needed.
  Braking begins at the JSON time, lasts `initial_speed / abs(acceleration)`, then
  remains stopped, matching `ecu.scenario.obstacle_states`. Repeat mapping reuses
  the fourth segment. Conflicting Endless/Duration conditions are replaced by one
  explicit condition per transition. The target uses position -> constant velocity.
- The ego segment's duration is JSON duration (currently 8 s), not a fixed 12 s.
  Acquisition retains all Stopping until Waiting; it is not cropped at that duration.
- Changing the UI does not select warm/cold mode in the running controller.

## Preview and run exactly one simulation

```powershell
python automation_isolated_run/run_single_isolated_run.py --instance 1 --preview
```

This prints the plan and outstanding commissioning declarations without device calls.
Only after those checks are satisfied:

```powershell
python automation_isolated_run/run_single_isolated_run.py --instance 1 --run --attempt 1
```

The run script uses the existing recorder/reset/AURELION/polling/storage adapters.
It shares the main campaign lock and refuses to overwrite an existing raw attempt.
It applies the scene, verifies controller `roadFamilyData`, `roadFamilyId` and `mu`,
downloads the verified resources, synchronizes AURELION, resets, records, starts one
maneuver and waits for Running -> Stopping -> Waiting. It preserves the other family's
controller column and refuses a safety-geometry mismatch. Target station signals must
both use absolute road station; no extra 25 m subtraction is inserted into the controller.
The manifest records `instance-local station = native station - origin` for analysis.

The local profile still requires truthful application identity, selected recorder
channels, coordinate/controller-scene agreement and download verification. Add:

```json
"isolated_controller_station_frame": "absolute_road",
"isolated_fixed_start_mode": "warm",
"isolated_fixed_start_mode_verified": false
```

Set the last declaration true only after verifying the actual target is fixed in
warm mode. Alternatively supply a verified controller `acquisition_start` binding
with explicit warm/cold values. A warm confirmation never authorizes a cold run.
Existing readiness flags are not bypassed; the current incomplete lab profile
will block `--run`. Target paths can be overridden with `isolated_controller_paths`
keys `roadFamilyData`, `roadFamilyId`, `mu` if the loaded application uses other names.

Raw MF4 and manifests are retained under
`<data root>/S4/F1/isolated_runs/recordings/<recording>/attempt_XX/`. New attempts must
be explicit. Cleanup requests stop/finalization on failure; a cleanup exception
records target state as unknown. No automatic retry, deployment or application reload.
Genuine MAT export, avoidance validation and S4 certification are separate steps.

## Checks and limits

```powershell
python -B -m unittest discover -s automation_isolated_run -p test_isolated_mapping.py -v
```

Tests verify origin/gap invariants, conversions, source immutability, readbacks,
transition replacement, the stop segment, idempotence, running-state guards,
controller-geometry preservation and initialization-mode gates. Native interfaces
were inspected read-only. These scripts have not been applied to the live scene or
used for a target acquisition during implementation. Their first actual apply must
be inspected in ModelDesk, followed by measured initial-state verification.


Native API correction: ModelDesk 25.2 uses Acceleration -> SimpleConstant (IMASimpleConstant). Only Constant is written; HoldCurrentValue is not supported on this source. The test fixture now models these restrictions.

## Recorder inventory and MAT export
Install once: `python -m pip install -r automation_isolated_run/requirements-export.txt`.
The isolated runner discovers active, recording-enabled main-recorder signals. No full manual
list is required. Optional `required_signal_paths` and `essential_signal_paths` enforce selected
channels; reset acknowledgement is always required. Existing commissioning flags still apply.
The attempt folder remains `data/S4/F1/isolated_runs/recordings/<recording>/attemptXX/`.
Raw MF4 is retained under raw/; derived MAT is under processed/. Both basenames include
recording identity, JSON split and attempt. Each MAT channel uses group/channel identifiers
with separate samples, native timestamps, optional invalidation bits and physical samples.
`channel_inventory_json` maps identifiers to names/units. Read using MATLAB `load`.
No resampling or time-zero shift is applied. Name-only duplicate matches are marked ambiguous.
The run stores recorder_inventory.json and channel_verification.json. MAT v5 export fails
explicitly for unsupported/oversized arrays; export failure retains MF4 and capture status.
No live acquisition has been commissioned by these changes.

Retry failed conversion without acquisition: `python automation_isolated_run/recording_export.py "<attempt_folder>"`. This verifies the MF4 checksum and refuses an existing MAT. Install the requirements in the same Python used to launch the runner. Essential scientific channels must be supplied as the small `essential_signal_paths` list; discovery does not itself certify scientific coverage.

Recorder selection readiness is established by native inventory, not a manually set flag. If the recorded reset acknowledgement has a different connection path from the control readback, set `recorder_reset_ack_path` to its verified recorder path. No profile fields are changed automatically.

### Research measurement boundary
Overrun monitoring is passive: one counter snapshot before recording and one after recorder stop, stored in run_manifest.json task_health (start/last/delta). No health reads in the maneuver polling loop, no abort threshold, no added recorder channels, no solver or scheduler changes. Snapshot failures are warnings. Counter reset is diagnostic only. Native target overrun-stop configuration is unchanged. On an existing acquisition failure, recorder finalization is attempted without target stop/reset commands; application state remains unverified. Passive metadata does not establish target liveness or fix overruns.

### Post-capture completion
After observed Waiting, disable controller and finalize raw MF4 first. Then assert controller reset, reset ASM maneuver, verify Waiting/native time zero, release controller reset, verify disabled state, and stop measurement before MAT conversion. Measurement stop is attempted even if post-capture reset fails; raw capture remains saved and failure remains in manifest. No forced duration, target restart or in-run health polling added. Console reports the finalized MF4, reset/measurement completion and MAT export start.

### MF4-only acquisition (current behavior)
Automatic MAT export is disabled; export dependencies are not required by the runner. After raw MF4 finalization, a checksum-verified copy is saved to `<data_root>/S4/F<family>/MeasurementData/<split>/<warm|cold>/<recording>_<split>_attemptXX.mf4`. The original attempt recording and manifest are retained. The organized copy is saved before post-capture reset, so a reset failure does not lose it. Existing destination files block acquisition before application calls. ASM/controller reset and measurement stop remain enabled. MAT conversion is manual; the standalone export utility is optional and never invoked by the runner.

## Sequential family loop

`family_instances_loop_simulation.py` calls `run_single_isolated_run.run_job` rather
than copying lifecycle logic. Default: Family1, all saved splits, warm, one repetition.
The all_instances campaign has 20 training and 10 calibration definitions; preserve labels.
Preview: `python automation_isolated_run/family_instances_loop_simulation.py --family 1 --preview`
Two-instance pilot: add `--instances 1 2 --run`. Full warm family: `--family 1 --start warm --run`.
Cold/both require commissioned warm/cold target binding. `--split training` filters cohort;
`--repetitions N` builds repetition identities without redrawing source instances.
Future libraries: re-export definitions from saved data; no hardcoded instance count in loop.
Only Family1 native mapping is supported; other families fail before device calls.

One shared coordinator lock spans the batch. Each job finalizes MF4, resets ASM/controller,
keeps controller disabled and stops measurement before the next job. Attempt numbers are
allocated above existing attempts and destination collisions. No MAT conversion or target
restart. Batch journals live under data/S4/F1/isolated_runs/family_loops/<batch-name>.
`--resume` requires exactly the same job selection, profile, source and origin; it verifies
completed MF4 checksums and reset evidence before skipping. Failed/interrupted jobs get a
new attempt. Existing raw attempts are untouched. A changed campaign needs `--batch-name`.
Failure or Ctrl+C stops advancement; target/recorder recovery must be verified before resume.
An unknown recorder/target state is never automatically restarted.

## Warm batch followed by cold batch

Use `--start both --order by-mode` to run every selected instance warm, then every selected instance cold. The default `--order by-instance` retains paired runs. Mode is written while disabled and read back after download/reset before recording. Run manifests include `mode_evidence`; a mismatch fails the job. No extra monitoring is added during the maneuver. Ordering is part of the ordered job hash; by-mode uses a distinct batch folder. A fixed-mode declaration does not verify internal solver cold behavior.
