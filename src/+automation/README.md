# SCALEXIO automation map

| Item | Role |
| --- | --- |
| automation_script.py | Original dSPACE support reference; executes a live infinite loop when run/imported. Kept unchanged. |
| run_controldesk_loop.m | Existing local repetition reference. Kept unchanged. |
| scalexio_automation/ | New finite instance-driven implementation with isolated app adapters and fake tests |
| ../../scripts/automation/run_scalexio_campaign.py | Variables-first runner; defaults to preview |

Reference lab branch: scalexio_model_lab, inspected at 53d9f4d0. Its controller
reset/enable/acknowledgement protocol and verified ControlDesk paths are reused.
Its application-reload loop, timestamp naming and fixed-duration recording cutoff
are not called. Existing lab models and platform_manager.py are not replaced.

Start with [the implementation guide](scalexio_automation/README.md). Source-code
availability is not verification of the live lab ModelDesk mappings or target state.
