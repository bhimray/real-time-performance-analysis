# iterate_20261217_01_by-mode

Family 1 SCALEXIO acquisition. requested_instance.json is the requested scene; applied_configuration.json contains read-back evidence. run_manifest.json distinguishes capture completion from pending S4 channel/data validation. raw/ is append-only. events.jsonl contains host-observed orchestration times, not solver-clock alignment.

Producer: scripts/automation/run_scalexio_campaign.py; source: src/+automation/scalexio_automation. See the source README for reproduction.

Producer: automation_isolated_run/family_instances_loop_simulation.py. batch_manifest.json holds ordered status, selection/profile/source hashes and attempt references. Per-attempt evidence remains under isolated_runs/recordings; MF4 copies are in MeasurementData/<split>/<mode>. Resume with the same selection and --resume. Journals update atomically; raw attempts are never overwritten. No MAT export. Source: https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab/automation_isolated_run
