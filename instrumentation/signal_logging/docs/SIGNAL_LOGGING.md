# Named signal logging and ControlDesk measurements

The active model is `models/harnesses/nmpc_controller_updated_R2024b.slx` in the R2024b project. This package is installed under `instrumentation/signal_logging` and contains the catalogs, validation results, a saved instrumented model, and the original model snapshot.

## What changed

The visible model contains 293 blocks, 265 output signals and 284 consumer inputs. Connected outputs now have descriptive signal labels. MATLAB Function and solver channels distinguish inputs, candidate results, applied commands and previous values. Examples:

| Recording name | Meaning |
|---|---|
| `ctrl_launch_x_launch` | State used to launch the solve |
| `ctrl_warm_x_guess` | Warm-start state initialization |
| `ctrl_solver_xtraj` | Solver candidate state trajectory |
| `ctrl_command_u_applied` | Command selected for application |
| `ctrl_previous_applied_command` | Applied command retained from the previous step |
| `ctrl_solver_result_run_id` | Run identifier returned with the result |
| `ctrl_solver_result_job_tick` | Job identifier returned with the result |

113 producing signals have simulation logging enabled, without decimation or a point limit. 111 nonvirtual producing outputs are also test points to retain them for target measurement. Two virtual bus producers are logged in simulation; their numeric fields are retained elsewhere. Virtual subsystem interfaces and bus assembly are cataloged as aliases of the producing recordings. Every visible input and output maps to at least one recording channel. Some bus fields can also be measured individually; acquiring both an aggregate bus and those field channels duplicates data, so choose one representation when making a recorder selection.

The model records to the `ctrl_logs` Dataset. After a simulation, use `out.ctrl_logs` when returning a `Simulink.SimulationOutput`. The isolated test captured 82 named channels; the remaining producers are outside the isolated controller.

Generic command-hold and delay blocks were renamed. Existing bus field names, calibration identifiers, public reset acknowledgement path, connectivity and block positions are preserved. MATLAB Function wrapper code was automatically line-wrapped by the inspection tool; its tokens and calculations are unchanged. The acquisition change retains additional signal storage and can affect target memory and execution time; target timing must be checked after rebuilding.

Bus Selector output labels remain inherited, for example `<xtraj>`. Their custom recording names are unique. The three labels `Fx`, `Fy` and `Mz` are preserved because they define `CommandBus` fields. Signal names are readable identifiers up to 63 characters; the target may shorten generated identifiers. The fresh target mapping checks actual generated aliases and paths rather than assuming these labels become C identifiers or ControlDesk display names verbatim.

## Catalogs

All paths below are relative to this package.

- `catalogs/signal_catalog.csv`: output label, stable SID/port, current block path, data type/width when compiled, logging/test-point settings, and producing recording channels.
- `catalogs/input_catalog.csv`: every visible consumer input and the recording channels supplying it. Unchanged pass-throughs can be acquired once.
- `catalogs/bus_field_catalog.csv`: existing typed bus fields, dimensions and declared units. Empty units remain unspecified.
- `catalogs/constant_catalog.csv`: constant expressions and their measured outputs. A measured constant does not become a writable calibration just because it is logged.
- `catalogs/acquisition_profiles.csv`: overview signals, detailed arrays, configuration snapshots and payload estimates at a proposed 20 Hz acquisition rate. This file is a selection guide, not an automatic recorder configuration.
- `catalogs/block_renames.csv`: exact block rename list.

The known detail payload totals 2,094,400 bytes/s at 20 Hz before overhead and before the channels with unknown dimensions. This is an estimate, not verified target capacity. Start with overview channels, take configuration snapshots per run, and acquire large trajectories, multipliers and histories for selected diagnostic runs. Preserve run ID, job tick, reset acknowledgement, validity, status and simulation time with the selected signals. No recorder rates or target settings were changed automatically.

## ControlDesk: remaining build step

Measurement signals belong in the measurement/model variable tree. `resetPlanCmd` and `controllerEnableCmd` remain calibrations in Tunable Parameters. Signal logging does not turn measurements into tunable parameters.

The current trace was generated on December 8, before these changes. This MATLAB installation cannot compile the complete hardware model because the dSPACE `dsmpblib` library is unavailable. The full target application was therefore not rebuilt, downloaded or recorded. Availability and display names in the running ControlDesk application remain unverified.

On the dSPACE build machine:

1. Open the active R2024b model, rebuild using the project's existing SCALEXIO build workflow, and retain the resulting SDF/TRC and matching binary.
2. Run this command from the project root, replacing the first path with the newly generated controller TRC:

   ```powershell
   python instrumentation/signal_logging/scripts/logging/check_target_channels.py "path/to/new/nmpc_controller_updated_R2024b.trc" --model models/harnesses/nmpc_controller_updated_R2024b.slx
   ```

3. Inspect `catalogs/target_channel_map.csv` and its adjacent JSON report. The checker rejects an old trace or a model hash mismatch and reports missing/ambiguous channels. It preserves the actual display name, including any remaining `OutN`, beside the descriptive channel name and exact target path. Exit code 0 means unique metadata matches for all required test points; it does not certify acquisition or binary provenance.
4. Load the matching application/variable description in ControlDesk and select the mapped target paths. Use the descriptive catalog name for recorder/documentation labels wherever the ControlDesk UI supports aliases. Replacing generic labels in the raw Model Root tree is not guaranteed by Simulink signal logging alone.
5. Take a short recording containing the overview channels and one detailed trajectory. Check dimensions, data updates, reset acknowledgement, run/tick association and recorder overruns before expanding the selection.

Do not edit generated TRC addresses or bind to the old variable description to simulate a successful update. The checker is read-only with respect to ControlDesk and the target.

## Validation and rerunning checks

- `tests/instrumentation_checks.json`: all connections and bus interfaces preserved; saved block geometry preserved across all 20 system XML files; MATLAB Function tokens preserved.
- `tests/simulation_checks.json`: warm and cold runs with a restart match the baseline exactly, excluding nondeterministic CPU timing fields; recording names are unique.
- `tests/named_logging_sample.mat`: an actual named recording from the compiled controller with the real solver MEX.
- `tests/test_target_catalog.py`: TRC group parsing, output-port mapping, ambiguity rejection and parameter exclusion.

With the R2024b project initialized and the real solver MEX on the path, open the saved `tests/logging_baseline_test.slx` and `tests/naming_controller_test.slx`, add the tests folder to the MATLAB path, and call `check_logging_simulation` with a writable output folder. The fixtures contain the test model workspace data.

Run the Python checks with:

```powershell
python -m unittest discover -s instrumentation/signal_logging/tests -p test_target_catalog.py -v
python instrumentation/signal_logging/scripts/logging/finalize_catalog.py
```

`finalize_catalog.py` validates the package's saved before/after snapshots. After subsequent model edits, regenerate the inventory, compiled metadata and naming operations before regenerating catalogs; the current inventory is a snapshot, not a model callback. Edit operations are recorded for review and are applied through the Simulink editing tool, not automatically on project startup.

This covers visible Simulink block interfaces. Ordinary MATLAB helper functions, local variables inside MATLAB Function blocks, native S-function internals and dSPACE library internals are not individually instrumented. Those require explicitly exported diagnostic outputs if they need separate measurements.
