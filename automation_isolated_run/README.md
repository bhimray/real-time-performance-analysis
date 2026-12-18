# Family 1 SCALEXIO automation

Run commands from the `real-time-performance-analysis-R2024b` checkout root using the lab Python 3.12 interpreter. These scripts apply saved JSON instances; they do not generate new instances. Only the verified Family 1 mapping is supported.

## Scripts by task

| Script | Task | Default behavior |
| --- | --- | --- |
| `map_instance_2_modeldesk.py` | Apply one scene to the open ModelDesk UI | Changes the in-memory scene and verifies readbacks; no download or simulation. Use `--preview` for inspection only. |
| `run_single_isolated_run.py` | Record one instance in warm or cold mode | Preview; acquisition requires `--run`. |
| `family_instances_loop_simulation.py` | Run selected instances sequentially | Preview; acquisition requires `--run`. Reuses the single-run executor. |
| `isolated_mapping.py` | Shared coordinate conversion and scene mapping | Library; use the entry scripts above. |
| `post_capture.py` | Reset controller/ASM and stop measurement after capture | Called by the runner. |
| `measurement_storage.py` | Save identified MF4 copies | Called by the runner. |
| `recording_export.py` | Recorder inventory and optional legacy MAT conversion utility | The acquisition runners do not invoke MAT conversion. |
| `_common.py` | Shared arguments, profile and evidence paths | Library. |

## Before running

Open the intended ControlDesk project/experiment and ModelDesk project/experiment. The SCALEXIO application must already be running, the maneuver must be Waiting (5), and the recorder must be idle. Verify AURELION synchronization settings in the local profile. The scripts do not reload or restart the real-time application.

Configuration comes from `config/automation/scalexio_lab.local.json`; override with `--profile path/to/profile.json`. This machine-local file supplies project names, control paths, recorder state values, readiness declarations, timeouts and `data_root_override`. Declarations must describe the actual loaded application; a preview with no issues does not prove live readiness.

## Map an instance without simulation

Preview:

```powershell
python automation_isolated_run/map_instance_2_modeldesk.py --instance 1 --preview
```

Apply to ModelDesk:

```powershell
python automation_isolated_run/map_instance_2_modeldesk.py --instance 1
```

The mapping script and single-run script default to `data/S4/F1/acquisition/definitions/first_batch/campaign.json`. For other instance IDs, explicitly select the full campaign:

```powershell
python automation_isolated_run/map_instance_2_modeldesk.py --instance 2 --campaign data/S4/F1/acquisition/definitions/all_instances/campaign.json
```

Mapping writes a report under `isolated_runs/mapping`. It does not save the ModelDesk project. A failed mapping may leave partial UI edits; inspect the report and scene before retrying.

## Record one instance

Preview first, then run using an unused explicit attempt number:

```powershell
python automation_isolated_run/run_single_isolated_run.py --instance 1 --start warm --preview
python automation_isolated_run/run_single_isolated_run.py --instance 1 --start warm --run --attempt 10
python automation_isolated_run/run_single_isolated_run.py --instance 1 --start cold --run --attempt 10
```

Attempt 10 is an example, not automatically available. Existing attempts are protected. Use `--campaign` as shown above for IDs absent from the pilot campaign; `--instance-json` can select a standalone instance definition.

## Run a family batch

Two instances, all warm jobs followed by all cold jobs:

```powershell
python automation_isolated_run/family_instances_loop_simulation.py --family 1 --instances 1 2 --start both --order by-mode --preview
python automation_isolated_run/family_instances_loop_simulation.py --family 1 --instances 1 2 --start both --order by-mode --batch-name lab_check_01 --run
```

Order: instance 1 warm, instance 2 warm, instance 1 cold, instance 2 cold. Default `--order by-instance` instead pairs warm/cold for each instance. Runs are sequential, never simultaneous.

All available instances, warm first then cold:

```powershell
python automation_isolated_run/family_instances_loop_simulation.py --family 1 --start both --order by-mode --batch-name full_family_01 --run
```

Other task options:

| Task | Options |
| --- | --- |
| Warm only | `--start warm` |
| Cold only | `--start cold` |
| Selected instances | `--instances 1 2 3` |
| Training only | `--split training` |
| Calibration only | `--split calibration` |
| Repeat each selected mode twice | `--repetitions 2` |
| Different saved campaign | `--campaign path/to/campaign.json` |

The current full campaign contains 30 scene instances: 20 training and 10 calibration. Both modes give 60 jobs. Labels come from JSON; selecting evaluation does not relabel calibration data. Future exported campaigns can contain more instances.

## Fresh batch versus resume

For a fresh batch, choose a new `--batch-name`; previous recordings remain protected and the loop allocates new attempt numbers. With `--order by-mode`, the folder name receives a `_by-mode` suffix automatically.

To continue the example batch:

```powershell
python automation_isolated_run/family_instances_loop_simulation.py --family 1 --instances 1 2 --start both --order by-mode --batch-name lab_check_01 --run --resume
```

Use the original selection, profile, campaign, origin and batch name. Resume checks completed MF4 checksums and reset evidence, skips completed jobs, and retries failed jobs with new attempt numbers. It does not jump to an arbitrary job number. Changing profile or campaign identity requires a new batch. A failed batch stops advancement; inspect recorder/target state before resuming. A shared coordinator lock prevents overlapping acquisitions.

## Dynamic warm/cold mode

The local profile uses this controller binding in its `bindings` array:

```json
{
  "source": "acquisition_start",
  "owner": "controller",
  "variable_path": "Platform()://nmpc_controller_updated_R2024b/Model Root/Subsystem/controller_subsys/isWarmStart/Value",
  "verified": true,
  "values": {"warm": 1, "cold": 0},
  "absolute_tolerance": 0,
  "relative_tolerance": 0
}
```

Verify the path and meaning against the actual build before declaring it verified. This binding replaces reliance on `isolated_fixed_start_mode` declarations for mixed batches. Each job writes the selected value while disabled and reads it back before download and after reset, before recording starts. Mismatch fails the run. Evidence is saved in `mode_evidence`.

Warm mode clears saved plans at the run boundary, starts with cold guesses, and can reuse later usable plans. Cold mode selects cold guesses. Internal solver memory clearing at every cold solve is not yet validated against the deployed application; mode readback alone does not establish pure-cold behavior.

## Run sequence and timing

Each job maps scene/controller settings, downloads verified resources, synchronizes AURELION, resets controller and ASM, starts recording, starts the maneuver, then writes controller enable. On completion it disables the controller, finalizes MF4, saves the identified copy, resets controller/ASM, verifies reset acknowledgements and Waiting/time zero, and stops measurement.

Maneuver start and controller enable are separate host commands. Recorded runs have shown variable controller activation delays; synchronized target-side activation has not been implemented. Initial-state equality, collision avoidance and fair warm/cold timing comparisons require recorded validation. Warm and cold jobs share the same JSON scene, but that does not establish identical realized initial states.

The observer accepts terminal native-time reset to zero. If polling misses Stopping, it requires two consecutive Waiting/time-zero samples and records `stopping_observed=false`. Clock regressions during Running and restarts remain errors. No extra periodic health monitoring is added during the maneuver.

## Coordinates and units

JSON stations remain instance-local. Default `--origin-m 25` adds 25 m to ego and fellow road stations once; relative gaps stay unchanged. Target/controller station frames must be verified as absolute road station. JSON speeds are m/s; ModelDesk profile speeds receive conversion to km/h. Headings convert radians to degrees; lateral distances remain metres.

Fellow 1 cruises, brakes at the JSON time using signed constant acceleration, then remains stopped. ModelDesk 25.2 uses the acceleration source `SimpleConstant`; this source does not support `HoldCurrentValue`. Fellow 2 uses constant speed. Maneuver duration comes from JSON (currently 8 s), not a forced 12 s; recording continues through terminal transitions.

## Saved data

All paths below are relative to the profile's `data_root_override`:

```text
S4/F1/MeasurementData/<split>/<warm|cold>/<recording>_<split>_attemptXX.mf4
S4/F1/isolated_runs/recordings/<recording>/attempt_XX/raw/<identified-file>.mf4
S4/F1/isolated_runs/recordings/<recording>/attempt_XX/run_manifest.json
S4/F1/isolated_runs/family_loops/<batch-name>/batch_manifest.json
S4/F1/isolated_runs/mapping/
```

Example: `MeasurementData/training/cold/F1_0001_cold_run01_training_attempt10.mf4`.

Per-attempt evidence includes requested instance, machine profile, applied configuration, recorder inventory and run manifest. Raw files are retained; identified copies are checksum verified. Failed runs may retain partial recording evidence. MF4-to-MAT conversion is manual; acquisition does not require installing the optional export dependencies.

## Recorder selection and failures

Select channels on the ControlDesk main recorder. The runner discovers active, recording-enabled signals; hundreds of paths need not be pasted into JSON. Optional `required_signal_paths` and `essential_signal_paths` enforce specific channels. The reset acknowledgement channel remains required.

For `Could not start measurement`, inspect the original COM exception, attached startup states and ControlDesk application log under `%LOCALAPPDATA%/dSPACE`. A running target and online calibration do not prove acquisition readiness. The observed `DeviceCoordinatorProvider`/`0x80131509` refusal remains unresolved by the cleanup repair. There is no automatic start retry or application reload.

If an attempt or batch already exists, use a new explicit single-run attempt, a new batch name, or resume the matching batch. Do not delete raw recordings to bypass collision protection.

## Focused synthetic checks

From the checkout root:

```powershell
python -B -m unittest discover -s automation_isolated_run -p test_family_instances_loop.py -q
python -B -m unittest discover -s tests/automation -p test_waiting_terminal_reset.py -q
python -B -m unittest discover -s tests/automation -p test_measurement_start_cleanup.py -q
```

These checks do not start the lab simulation. Passing synthetic checks does not establish physical collision freedom, correct deployed solver initialization, or synchronized warm/cold experiments.
