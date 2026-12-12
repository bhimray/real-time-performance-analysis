# Family 1 acquisition transfer to the lab branch

Source implementation: `278f8fd3824ce85051f39c65a4eb246b503ced1c`.
Lab base: `origin/scalexio_model_lab` at `53d9f4d0`.

Only the generated S4/acquisition code, associated configuration/tests/guides and
its required MATLAB helpers are transferred. Existing models, controller mathematics,
solver settings/builds and lab automation scripts retain their lab versions.

The shared scenario generator adds an optional third configuration argument; its
existing two-argument behavior and random draw sequence are preserved. The lab
scenario_config.m is identical to the source version and is retained unchanged.

## Additional shared dependencies

- `scripts/s4/preparation/run_prepare_instances.m`
- `src/+ecu/+s4/+preparation/prepareInstances.m`
- `src/+ecu/+s4/+support/saveArtifact.m`
- `src/+ecu/+s4/+support/ensureReadmeMap.m`
- `src/+ecu/+io/dataRoot.m`
- `src/+ecu/read_local_config.m`
- `src/+ecu/+project/root.m`
- `src/+ecu/+s4/+support/readArtifact.m`
- `src/+ecu/+s4/+preparation/cohortIds.m`
- `src/+ecu/+s3b/+preparation/prepareRecording.m`
- `src/+ecu/+scalexio_analysis/convertRaw.m`
- `src/+ecu/+scalexio_analysis/decode_recorded_arrays.m`
- `src/+ecu/+scalexio_analysis/read_initialization_snapshots.m`
- `src/+ecu/+scalexio_analysis/initialization_channel.m`
- `src/+ecu/+scalexio_analysis/groupView.m`
- `src/+ecu/+scalexio_analysis/describe_channel.m`
- `src/+ecu/+s3b/+preparation/readJobTiming.m`
- `src/+ecu/+s3b/+preparation/readChannel.m`
- `src/+ecu/+s3b/+preparation/task2Boundaries.m`
- `src/+ecu/+s3b/+preparation/maneuverIntervals.m`
- `src/+ecu/+s3b/+preparation/readRecording.m`
- `src/+ecu/+scenario/gen_instance.m`

## MATLAB path setup on the lab computer

From the lab checkout root, use the existing project setup or explicitly add only:

```matlab
projectRoot = pwd;
addpath(fullfile(projectRoot, "src"));
addpath(fullfile(projectRoot, "config"));
run(fullfile(projectRoot, "scripts", "s4", "preparation", "run_prepare_instances.m"));
```

The last command generates scenario definitions only; it does not contact hardware.
It is shown for the operator and was not run during transfer. Next run the exporter
and follow [the acquisition guide](../../../src/+automation/scalexio_automation/README.md).

Live acquisition requires a verified local machine profile, loaded application,
recorder selection and genuine MAT export. Capture completion is not S4 certification.
No build, solver, scientific analysis or target maneuver is part of this transfer.

## Transfer validation

- Generated code and shared helpers match the source commit byte-for-byte.
- Fourteen Python files parse; package imports make no device connections.
- Two in-memory MATLAB exporter tests pass with paths resolving to this lab worktree.
- Scoped whitespace checks pass; existing models, builds and platform files are unchanged.
- No solver, scientific analysis, recording generation or target run was performed.
