# Family 1 SCALEXIO acquisition automation — 2026-12-11

## Purpose and scope
Implement the accepted MATLAB-instance -> ModelDesk/ASM -> SCALEXIO -> recorded-data workflow. Reuse the support template's verified activation/AURELION sequence and the existing ControlDesk recorder/reset operations. Preserve five-state/N40 controller, numerical kernels, solver caches and original support files. No scenarios, target applications or scientific data are created/run during implementation; fake tests only.

## Plan
1. Export existing S4 instance library to explicit portable JSON campaign definitions with units, IDs, splits and fixed recording names.
2. Implement strict preview/configuration validation, verified parameter bindings, read-back checks and one finite serial acquisition coordinator.
3. Separate ModelDesk, ControlDesk and AURELION adapters. Importing modules must not connect to applications. Native adapters attach only when explicitly requested; no implicit application download or solver build.
4. Preserve Running (3) and Stopping (4) through Waiting (5), reset acknowledgements, bounded waits, recorder finalization and native timestamps. Record failed scientific outcomes without selecting successful-only runs.
5. Persist run state, requested/applied definitions, event logs and native files under the configured central data root. Preserve raw acquisitions and interrupted attempts; resume only with matching definition/build/files.
6. Provide machine/mapping examples, variables-first runners, README maps and recording-export/preparation handoff guidance. Do not invent project-specific COM parameter paths or MF4-to-MAT semantics.
7. Validate with fake backends and temporary files, plus MATLAB exporter static/synthetic checks. Publish only scoped files and update this plan.

## Discoveries
- ModelDesk and ControlDesk 2025-B are registered. No active automation objects are available to this session. No application was launched.
- Registered/embedded type-library inspection did not supply usable SDK schemas. The support template verifies project/experiment activation, road/scenario downloads, maneuver Reset/Start(False), and AURELION REST endpoints. Other bindings must be supplied and marked verified after installed-project read-only discovery.
- run_controldesk_loop supplies verified recorder properties and FindVariable/ValueConverted reset acknowledgement operations. Its timestamped repeat loop and fixed 12-second cutoff will not be reused.
- Native recorder output in that script is MF4. An importer-compatible MAT export must use an installed verified export adapter, not a guessed conversion.

## Decisions
- Python owns the serial run transaction. ModelDesk is the maneuver owner; ControlDesk owns recording and controller reset. No competing start loops.
- Use a dedicated existing Family 1 experiment/scenario template with explicit name verification. No unverified scenario cloning API.
- Preview performs no COM/network calls and no writes. Apply performs parameter edits/read-back only; acquire additionally downloads required scenario data, synchronizes, resets and records.
- Raw recordings are append-only by explicit instance/start/run/attempt numbers. Derived run state uses atomic replacement; no UUID/time-derived filenames.
- Host polling timestamps do not establish target time alignment. Native sample/channel validation remains distinct from successful capture.

## Progress
- Plan saved before implementation. MATLAB MCP read-only connection succeeded R2026a.

## Outcomes
Code implementation complete; live commissioning remains pending.

- Exporter preserves existing Family 1 instance identity, split, units and readable run names; it does not redraw scenarios.
- Separate ModelDesk, ControlDesk, AURELION, transaction, storage and polling modules support preview/apply/acquire. Existing support scripts and lab models are unchanged.
- Lab reference: origin/scalexio_model_lab at 53d9f4d0. Reset/enable/control paths were read without checking out or merging that branch.
- Captures include Running and all Stopping through Waiting. Raw attempts are protected; resume verifies requested definitions, machine profile, application identity and native integrity.
- Native MF4 and transaction evidence live under dataRoot/S4/F1/acquisition. Genuine ControlDesk MAT exports reuse the existing full-readable preparation; no guessed conversion or analysis is performed.
- Validation: 22 hardware-free Python tests passed, including failure retention, exact resume, missing maneuver states, finite deadlines, read-back validation and lab-root timeout evidence. Two in-memory MATLAB exporter tests passed. Six new MATLAB files have no remaining Code Analyzer findings. Python formatting preserved parsed semantics.
- No application connection/download, target maneuver, solver build/execution or scientific result generation was performed. No lab model/source was replaced.

## Remaining lab commissioning
1. Supply verified ModelDesk property bindings, coordinate/unit mappings, affected download resources and the actual named Family 1 template in the local machine profile.
2. Verify loaded application identity, controller scene/horizon consistency, reset/enable behavior, Python enum values and required recorder channel selection.
3. Preview, then apply/read-back for one instance, then capture one pilot. Verify genuine MAT export and full-readable preparation before expanding the finite cohort.
4. Validate S4 frozen evidence, sample/job identities and outcomes through the existing S4 recording contract. Acquisition completion alone is not S4 readiness.

Start at [the acquisition guide](../../../src/+automation/scalexio_automation/README.md) and [machine-profile guide](../../../config/automation/README.md).
