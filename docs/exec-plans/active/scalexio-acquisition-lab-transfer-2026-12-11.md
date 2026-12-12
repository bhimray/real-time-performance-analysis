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


## Lab checkout integration — 2026-12-11

### Progress
- Switched to `scalexio_model_lab`; `git pull --ff-only origin scalexio_model_lab`
  fast-forwarded from `53d9f4d0` to `f1799dd9`.
- Preserved existing staged/uncommitted model, dictionary, solver-template,
  ControlDesk, recording and project-metadata edits. No stash/reset/commit was used.
- Verified MATLAB MCP in the current R2024b session before code checks.
- Ran the 22 hardware-free Python campaign tests: all passed.
- Ran the two in-memory MATLAB exporter tests with this checkout's src/config
  taking precedence: both passed. Restored the original MATLAB path afterwards.
- Code Analyzer found no issues in prepareInstances.m or exportCampaign.m.
- Checked nine S4/scenario MATLAB source files for direct ecu.* dependencies:
  no missing source files were found.

### Discoveries
- The transferred guide's startup_project command is unavailable in this lab
  checkout. Replaced it with explicit checkout-local src/config paths and full
  preparation/export script paths; runner comments now identify that prerequisite.
- No instance library, pilot campaign or local acquisition profile existed at
  inspection. Created the ignored local profile from the supplied example,
  using the existing configured data_root or the checkout/data default.
- ModelDesk.Application has no running COM object in this session. Exact project,
  experiment, road/scenario and parameter property paths cannot yet be verified.

### Decisions
- Preserve DEV-01/02/03 and the existing controller/scenario numerical baseline.
  DEV-12's opt-in instance-limit extension is the already-transferred S4 behavior;
  no further scenario or controller changes were made.
- Keep MODE=preview and all live contract flags false until measured/inspected.
  ModelDesk will own maneuver start/stop; ControlDesk owns recorder/reset/enable.
  The new acquisition workflow records Stopping through Waiting without the old
  fixed 12-second crop. The existing MATLAB lab runners remain unchanged.
- Do not fabricate COM mappings, build identity, selected recorder channels or
  MAT-export semantics. No scenario definitions or scientific outputs were generated.

### Outcomes and next runnable step
- Source transfer and offline contract checks are complete; live commissioning
  is pending, not certified. No models were saved, solver executed, application
  opened/downloaded, maneuver started, or recording created.
- Open the intended existing ModelDesk project and identify its Family 1
  experiment/road/scenario. Perform read-only interface discovery, fill and verify
  the local machine profile, then prepare/export the instance-1 pilot definitions
  and run preview. Apply/read-back and live acquisition remain separate actions.


## Loop commissioning preflight — 2026-12-11

- AURELION instance 26.1.0 and sensor platform are reachable. Diagnostics show
  MOD_Traffic.CDP and the Family1 scene loaded; unmapped sensors remain a warning.
  The exact legacy GET /simulation/state used by the campaign responds HTTP 200.
- ModelDesk 25.2 is running. GetActiveObject fails, but COM activation exposes its
  existing MOD_Traffic project, Experiment_001 (index 0), Family1 road/scenario and
  LuxuryCar parameter set. Added explicit modeldesk_connection=com_activation
  selection; default active_object behavior is preserved with no implicit launch.
  The imported adapter's connection defect is corrected; four new fake tests plus
  the affected 22 tests pass (26 total). No live OpenProject/Activate/Download ran.
- ControlDesk CD_Traffic/Experiment_001 is online, measurement stopped, recorder
  idle. All 120 configured signals are record-enabled, but required signal identities
  and native timing are not verified. Automatic export is off. Existing writable
  controller settings remain enable=1, reset=0, cap=200, family=1; no writes made.
- The active variable-description source points to Project_003_Bim-CURRENT_PROJECT/
  Application_001/Build Results/Application_001.sdf. Its identity has not been
  matched to the running binary; no fingerprint was fabricated from its filename.
- Prepared the authoritative first-batch definitions in memory and exported only
  the instance-1 warm/run01 pilot under data/S4/F1/acquisition/definitions/first_batch.
  No existing definitions were overwritten. This is configuration, not a recording.
- Ran scripts/automation/run_scalexio_campaign.py in preview: one job, zero device
  calls. It reports 19 missing mappings plus unverified controller/scene agreement.
  Filled only verified local project/scene names and explicit COM connection mode.
  Live readiness flags remain false. The controller's variable description does
  not currently expose a warm/cold calibration; a naming match must not stand in
  for a verified executable acquisition_start binding.
- Evidence: docs/generated/scalexio-commissioning-2026-12-11.json.
- Next: verify actual ego/fellow maneuver properties and controller array parameters,
  units, coordinates, downloads and warm-start mapping; verify selected channels and
  loaded binary; then apply/read-back a single pilot before live capture/recovery.
  Native MF4-to-genuine-MAT export remains uncommissioned. No application download,
  synchronization, maneuver, recording, solver execution or live recovery was run.
