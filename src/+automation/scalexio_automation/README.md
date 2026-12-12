# Family 1 instance-driven SCALEXIO acquisition

## Ownership map

| File | Responsibility |
| --- | --- |
| definitions.py | Instance/split/mapping validation and converted parameter plans |
| modeldesk.py | Existing named experiment, verified property writes/read-back and scene downloads |
| controldesk.py | Native recorder, reset/enable acknowledgements and target variable access |
| aurelion.py | Support-template REST open/synchronize/readiness sequence |
| backend.py | One owner coordinating the three adapters |
| runner.py | One finite serial campaign with durable per-attempt phases |
| storage.py | Atomic journals, raw-file protection, locking and exact resume checks |
| waiting.py | Running -> Stopping -> Waiting observation and deadlines |
| cli.py | Preview/apply/acquire selection and outer worker timeout |
| inspect_com.py | Existing application type metadata, without OpenProject or maneuver calls |

Importing any of these files does not launch/connect applications. Do not import the
original support automation_script.py: its top-level loop is deliberately left intact.

## 1. Prepare on the analysis computer or the lab computer

Use the existing S4 instance library, not another random generator. In MATLAB:

From the lab checkout root, add only its maintained MATLAB folders. This
R2024b checkout does not contain `startup_project.m`:

```matlab
projectRoot = pwd; % real-time-performance-analysis-R2024b
addpath(fullfile(projectRoot, "src"), fullfile(projectRoot, "config"));
run(fullfile(projectRoot, "scripts", "s4", "preparation", "run_export_campaign.m"));
```

If the saved instance library does not exist yet, first run:

```matlab
run(fullfile(projectRoot, "scripts", "s4", "preparation", "run_prepare_instances.m"));
```

That preparation creates scenario definitions only, using the existing generator.
Round 0 contains training IDs 1-20 and calibration IDs 151-160. It does not start
ModelDesk or execute a solver. Run the exporter afterwards; its default pilot is
instance 1 in warm and cold acquisition modes. Neither command was run as part
of the lab integration check.

Edit InstanceIds, AcquisitionStarts and Repetitions in
scripts/s4/preparation/run_export_campaign.m. Start with instance 1. It exports the
original definitions and campaign.json, including units and training/calibration
identity. It never starts ModelDesk or draws new values. Existing different JSON
definitions are rejected rather than overwritten.

Copy the JSON and this Python package/runner to the lab computer. The lab runner
needs Python 3.12, pywin32 and requests, not a MATLAB engine inside the acquisition
loop. The MATLAB exporter needs the current S4 source; do not switch the lab model
checkout to another branch or overwrite models just to install this bridge.

## 2. Configure the actual lab setup once

Copy config/automation/scalexio_lab.example.json to scalexio_lab.local.json. Fill
actual project/experiment/road/scenario names, application identity and parameter
paths. The example is intentionally not executable as a live profile. The controller
paths are referenced from [scalexio_model_lab](https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab),
inspected at 53d9f4d0; verify them against the active application.

Use data_root_override for the lab scientific-data root if the exporter ran on a
different computer. Set it to that machine's equivalent of ecu.io.dataRoot().
Set CAMPAIGN_FILE and MACHINE_PROFILE in scripts/automation/run_scalexio_campaign.py.

ModelDesk bindings use only verified property/Item paths, explicit source units and
scale/offset transforms. Matching the Family 1 road alone does not set ego/traffic
initial conditions. Verify controller horizon/reference data against the same
instance too. Additional parameter-set/maneuver Download resources must be listed
and verified; built-in road/scenario download is not proof that other changes reached
the target. Inspect effective recorded initial states, not merely UI properties.

## 3. Preview, apply, then acquire

```text
MODE = "preview"   Validate/print plans; no COM, HTTP, target calls or output writes
MODE = "apply"     Apply and read back settings; no scenario download or maneuver
MODE = "acquire"   Download/synchronize/reset/record one finite job at a time
```

Keep ModelDesk and ControlDesk open on the lab computer. Load/verify the SCALEXIO
application and existing recorder signal selection there first. The acquisition code
does not invoke platform_manager, reload SDFs, rebuild solvers or call Download All.
After AURELION synchronization there is no application reload.

The lab controller is disabled while changing/resetting the scene. Reset is
acknowledged and released before launch; the controller is enabled immediately after
the ModelDesk Start(False) command. Host calls are not real-time synchronized:
native task clocks/job counters determine the actual first controller call.

Start recording before the maneuver. Observe state 3, retain state 4 through its
end, then finalize at state 5. There is no fixed 12-second crop. Missing Running,
missing Stopping, backward native time, recorder loss or a deadline failure stops
the campaign and retains its evidence. A collision/solver failure is not a reason
to silently rerun until obtaining a successful scientific outcome.

## 4. Locate data

```text
<data root>/S4/F1/acquisition/
  definitions/<campaign>/campaign.json
  acquisitions.csv
  recordings/F1_0001_warm_run01/attempt_01/
    README.md
    requested_instance.json
    machine_profile.json
    applied_configuration.json
    run_manifest.json
    events.jsonl
    raw/F1_0001_warm_run01_attempt01.mf4
```

Each new directory gets a README and parent navigation. Native files are never
overwritten. Attempt numbers are explicit, never UUID/time-derived. Event host
times describe orchestration; they do not replace native measurement clocks.

## 5. Resume and recovery

RESUME=True reuses only capture_complete attempts with identical instance,
application identity, mapping profile and native file checksum. Failed or interrupted
attempts require inspection and a new explicit ATTEMPT number. No blind Start/Download
retries are performed. The exclusive campaign.lock prevents two coordinators.

Normal failure cleanup disables the controller, requests a controlled stop and
finalizes the recorder. A blocked COM call can prevent cleanup. The CLI's separate
worker has an overall wall-time bound; killing that worker is NOT proof that the
target stopped. Inspect the bench and recorder before removing a stale lock or
resuming. No automatic application reload is used as a recovery shortcut.

## 6. Prepare data for S4

capture_complete means a finalized native acquisition was preserved. It does not
mean all S4 channels/labels or scientific outcomes have been validated. The manifest
keeps s4_validation=pending_native_channel_validation.

Use the installed verified ControlDesk MAT export and retain it beside its MF4 with
the same stem. No export API is invented here and renaming MF4 to MAT is forbidden.
Run scripts/s4/preparation/run_prepare_acquisitions.m to reuse the full readable
preparation. That reports missing MAT exports explicitly. Then follow the S4 recording
contract for sample/job maps, complete frozen evidence, scene/history descriptors,
outcomes and build identity. Acquisitions.csv is an acquisition inventory, not a
fabricated complete recordings.csv for S4 analyses.

## Minimal verification sequence

1. Offline preview and fake tests (no lab required).
2. One instance, apply/read-back only on a dedicated lab template.
3. One complete acquisition, verify exact reset/enable behavior and actual scene.
4. Verify required channel selection, native clocks and genuine MAT export/preparation.
5. Three distinct instances plus an interrupted-run recovery check.
6. Only then expand to training 1–20 and calibration 151–160.

No live readiness, generated scenario copy, scientific completion or target timing
certification is inferred from code presence or synthetic tests.
