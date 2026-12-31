# Automation entry points

| File | Use |
| --- | --- |
| run_scalexio_campaign.py | Edit paths/MODE at the top, then run with the lab Python interpreter |
| inspect_lab_interfaces.py | Existing app interface metadata; no project opening/start/download |

Implementation and full instructions: [scalexio_automation](../../src/+automation/scalexio_automation/README.md).
Machine profile: [configuration guide](../../config/automation/README.md).
Instance exporter: [run_export_campaign.m](../s4/preparation/run_export_campaign.m).
Do not use the original infinite-loop support script as a batch importer.


## Current branch: six-state Family 1 campaign

```matlab
startup_project
campaign = prepare_family1_campaign;
```

```powershell
python -B scripts/automation/run_family1_campaign.py --mode preview
```

Default cohort: training IDs1-20 and calibration IDs151-180, one warm and one cold
acquisition per instance: 40 training jobs + 60 calibration jobs =100. The30
calibration instances are the owner's explicit extension; the original S4 first
batch20+10 definition remains unchanged. Existing library definitions are reused;
additional IDs use the saved library's ScenarioConfig and deterministic seeds.
The original library and first_batch campaign are not modified.

Definitions are saved under the configured data root:
`S4/F1/acquisition/definitions/six_state_20train_30cal/`. Recordings/journals use
`S4/F1/acquisition/six_state_20train_30cal/`, separate from old five-state data.
The campaign JSON retains physical scene units plus the expected six-state,
normalized-input solver contract. No paths contain a hardcoded user/computer name.
For a custom data root, pass --campaign with the path printed by MATLAB.

The standard Python runner already matched the lab entry point and remains in
place. ControlDesk/waiting modules were synchronized from scalexio_model_lab
commit aa2445d0. No unrelated MATLAB repeat-only batches, platform reload scripts,
models, bytecode caches or hardcoded machine paths were imported.

Preview has zero COM/HTTP/target calls and creates no acquisition outputs. It
reports missing build/mappings rather than inventing paths or silently using the
old solver. The example profile is selected explicitly by default and is not a
live lab configuration. Current local preview reports no buildSCALEXIO manifest
and incomplete lab mappings, so a live acquisition was NOT performed.

On the lab computer, after building/commissioning the new six-state application,
use the existing verified local profile (see config/automation/README.md). Check
the loaded SDF/build identity, x/dual port widths and output gains; only then set
six_state_ports_verified=true. Supply the matching --build-manifest if it is not
in this checkout's default buildSCALEXIO folder. No application reload/download
is used to resolve a missing/wrong build.

```powershell
python -B scripts/automation/run_family1_campaign.py --mode preview --profile config/automation/scalexio_lab.local.json
python -B scripts/automation/run_family1_campaign.py --mode acquire --profile config/automation/scalexio_lab.local.json
```

Use --attempt and --resume only according to the existing explicit journaling
contract. Captured acquisitions are not automatically declared scientifically
valid; six-state channel decoding/native clock/outcome verification is still
required. New-formulation data must not pass through the old five-state decoder.

Lab host polling can miss Stopping or observe the final native-clock reset just
before Waiting. The imported adapter requires bounded terminal confirmation,
records stopping_observed=false when appropriate and preserves the reset evidence.
It never invents an observed state or repairs a mid-run backwards clock. Such
host completion is not a substitute for checking the full native recording.

Verification: MATLAB testFamily1Campaign/testExportCampaign and Python unittest
suite cover cohort identity, unit contract, isolated recording paths, native clock
handling, finite fake acquisitions and blocked old builds. No target timing or
live-readiness claim follows from these tests.
