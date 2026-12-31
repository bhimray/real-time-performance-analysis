# Lab acquisition machine profile

Copy scalexio_lab.example.json to scalexio_lab.local.json on the lab computer.
Do not commit the local profile. It owns machine paths, named experiment/road/scenario,
ControlDesk variable paths, parameter mappings, units/transforms and bounded timeouts.

The controller/reset/enable paths are referenced from scalexio_model_lab at 53d9f4d0.
They still need read-only verification against the actual loaded target application.
ModelDesk parameter paths are intentionally not invented. Start with one generated
Family 1 instance and the preview report; configure each missing mapping using the
installed ModelDesk project/API help. Preview cannot claim lab readiness.

Binding example (shape only, not a real ModelDesk path):
```json
{
  "source": "instance.ego.initial_longitudinal_speed_mps",
  "owner": "experiment",
  "path": [{"attr":"VERIFIED_COLLECTION"},{"item":"VERIFIED_PARAMETER"},{"attr":"VERIFIED_VALUE_PROPERTY"}],
  "scale": 3.6,
  "offset": 0,
  "absolute_tolerance": 0.000001,
  "relative_tolerance": 0.000000001,
  "verified": false
}
```
Use scale 3.6 only if that destination is confirmed to use km/h. Angles originate
in radians. Establish road-relative/global heading and lateral/station conventions
before selecting any conversion. A path may use attr and Item selectors; no Python
expressions or arbitrary evaluated code are accepted from the profile.

Owner controller uses variable_path and ValueConverted, as in the lab reference.
Map acquisition_start explicitly with values {"warm":1,"cold":0} only to the actual
verified mode parameter. Do not infer warm/cold from a filename or a previous run.

Additional parameter-set/maneuver resources can be supplied in additional_downloads:
each has a verified object path relative to the active experiment and invokes only
Download(). Confirm every affected resource is downloaded before setting
download_resources_verified=true. Road and traffic scenario downloads are built in.

Recorder state values can be strings or enum numbers; inspect their actual Python
values on the lab PC. Ensure required_signal_paths are selected for recording,
not merely present in ControlDesk. This existence check alone cannot validate a file.

Set application_build_identity to the actual loaded application identity. The Git
reference is not an SDF/binary fingerprint. No source change rebuilds that application.


## Six-state branch

For scripts/automation/run_family1_campaign.py, also set six_state_ports_verified
only after checking the actual loaded six-state model and normalized-output gains.
The runner checks the selected SCALEXIO build manifest against the campaign's
controller_contract before live calls. This flag does not generate ports, rebuild
the application or verify a loaded binary automatically. The original instance-
driven entry point remains available for its original campaign definitions.
