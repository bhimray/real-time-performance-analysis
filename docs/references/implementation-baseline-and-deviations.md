# Current implementation baseline and assignment deviations

## Standing decision

**Status: active working model reference. Decision date: 2026-12-06.**

The project owner explicitly directed that work continue with the current
implementation unless a future change is requested. Its known differences from
[assignment Version 5](requirements.md) are recorded here. Preserve this model's
behavior and contracts for ordinary development and verification. Do not silently
convert it to Version 5 merely because an assignment comparison reveals a mismatch.

The [original assignment PDF](../Bimlendra_assignment_v5.pdf) remains the source of
the assignment specification. This dated user decision supplies the operational
baseline for implementation. Retaining a deviation does not make it compliant
with Version 5, remove it from this register, or establish that it is validated.
Later explicit user instructions may change the baseline within their stated scope.

## Goal and scope boundaries

Produce reproducible evidence about how solver computation choices affect vehicle
control performance and ECU timing, using the existing MATLAB/Simulink, acados,
VEOS, SCALEXIO, logging, and offline-analysis work. Keep numerical quality, solver
effort, closed-loop outcomes, replay fidelity, and target timing distinguishable.

Preserve the project's [coding standards](matlab-coding-standards.md), explicit
configuration, interface ownership, raw evidence, and failure reporting. Continue
to use the [agent instructions](../../AGENTS.md) and [planning rules](../PLANS.md).
The baseline decision does not authorize an online cap allocator, controller
switching, a new scheduling policy, new wrench-allocation research, or deployment.
Such work must be covered by the user's requested task. Assignment exclusions and
provisional labels remain applicable unless explicitly changed by the user.

## Reference identity and evidence boundaries

- Reference label: `current-five-state-N40-physical-input-v1` (documentation label,
  not a claim that the model has been rebuilt or validated).
- Repository HEAD at inspection: `153db093177746d6ab8fcd7a33258a37b7d5fde4`.
  The inspected working tree also had tracked changes and untracked files; HEAD
  alone does not identify its complete state.
- Last read-only MCP inspection: MATLAB R2026a Update 5; current model
  `nmpc_controller`, stored under `models/harnesses/nmpc_controller.slx`.
  It was stopped and had unsaved changes. Preserve that user state; the saved-file
  hash cannot identify all in-memory edits.
- Source configuration and the inspected workspace used five prediction states,
  N=40, Ts=0.05 s, physical input units, and common slack weights of 10^6.
- `buildSCALEXIO/ocp.json` described a five-state/N40 build with those weights.
  `build/latest_controller.json` instead described another five-state/N40 desktop
  build with common slack weights of 10^3. Neither metadata file proves which
  binary is selected in every model or historical recording. Resolve the actual
  build for each run rather than mixing these configurations.
- Current source, saved-model hashes, and documentation-edit preservation checks
  are recorded in [baseline verification](../generated/implementation-baseline-verification.json).
  Earlier [model overview evidence](../generated/agent-engineering/native-mcp-verification.json)
  supports structural observations, not runtime compliance.

These findings come from source/configuration inspection, generated metadata,
MCP model inspection, and one saved label-table schema inspection. No new solver
run or simulation established correctness. A parameter-resolution tool attempted
compilation and failed during the prior audit; its failure is not a verdict on
every project build. Current assignment attachments and external archives have
not been comprehensively audited.

## How to use the register

`RETAINED` means the observed implementation is the present working reference,
despite the stated assignment difference. It is not an instruction to reproduce
a limitation in new unrelated code. `OPEN` means incomplete capability or missing
evidence, not a behavior to freeze. `VERIFY` means the result depends on the selected
backend, build, or runtime and must be inspected before a claim or affected change.

Every future change/check plan names applicable deviation IDs. If none are affected,
say so and identify the baseline contract being checked. Test against the current
reference unless the requested task explicitly changes it. A failure to match
Version 5 in a retained row is a known deviation; a new unexplained difference from
the working baseline is a regression or an investigation item.

## Retained implementation differences

| ID / status | Assignment requirement | Working reference and evidence | Rule for future work |
| --- | --- | --- | --- |
| DEV-01 RETAINED | A3, pp. 6-7: six prediction states, including station | Five states `[e, psi, v_error, vy, gamma]`; station is stage parameter `p.s`. See [vehicle_rhs](../../src/+ecu/+model/vehicle_rhs.m), [parameter_layout](../../src/+ecu/+control/parameter_layout.m), and [constraints](../../src/+ecu/+control/constraint_expressions.m). | Preserve the five-state contract. Describe that predicted station is supplied from the previous trajectory; optimization cannot change it through the station dynamics required by V5. |
| DEV-02 RETAINED | A5, p. 8: N=60, Ts=0.05 s, preview 3.0 s | N=40, Ts=0.05 s, preview 2.0 s. [controller_config](../../config/controller_config.m), lines 15-19. Code-generation helpers and the inspected horizon block hard-code five-by-41 state trajectories. | Preserve dimensions throughout model ports, buses, generated code, warm starts, and analysis. Editing N alone is not a migration. |
| DEV-03 RETAINED | A5, p. 9: solver decision inputs scaled by `D_U=diag(9000,9000,6000)` | Physical `[Fx,Fy,Mz]` decision variables feed dynamics and cost directly. [vehicle_model](../../src/+ecu/+model/vehicle_model.m), lines 15-39. Offline comparisons divide physical inputs by U_scale. | Preserve physical-unit interfaces; do not divide an already scaled quantity again. Input scaling requires an explicit coordinated change to bounds, iterates, maps, and multiplier interpretation. |
| DEV-04 RETAINED | A4-A5, pp. 7-8: state/path rows at stages 1 through N; no such rows at fixed stage 0 | Current OCP defines nonlinear rows/slacks at stage 0 and internal stages, with no terminal rows/slacks. [ocp_nmpc_setup](../../src/+ecu/+control/ocp_nmpc_setup.m), lines 54-84; [vehicle_model](../../src/+ecu/+model/vehicle_model.m), lines 41-46. | Preserve the current stage layout during ordinary edits. Label activity and replay scope accordingly; do not claim terminal-stage coverage. |
| DEV-05 RETAINED / VERIFY | A4, p. 7: road/obstacle z=Z=10^4; envelope z=Z=10^3 | Source and last inspected live configuration use common z=Z=10^6. A historical desktop manifest records 10^3 for all groups. [controller_config](../../config/controller_config.m), lines 52-56. | Preserve the selected configuration's actual weights and record the build identity. Do not normalize historical results to current weights or assume all builds match source. |
| DEV-06 RETAINED | A5, p. 9: partial condensing horizon 15 | Current source uses 10; [controller_config](../../config/controller_config.m), lines 60-63. SQP/Gauss-Newton, max cap 200, QP limit 100, and four 10^-6 tolerances are present. | Preserve condensing 10 unless an affected change explicitly selects another setting. Record solver variants separately. |
| DEV-07 RETAINED | A4, pp. 7-8: safety ellipse a=2.83 m, b=8.49 m; oriented-body collision test | Scenario defaults use safety axes `[3.2,6.71]` and collision axes `[3.0,5.75]` m. [scenario_config](../../config/scenario_config.m), lines 27-32; [check_termination](../../src/+ecu/+scenario/check_termination.m) uses an ellipse. | Preserve current geometry for comparable runs. Name the collision test actually used; do not describe it as the V5 oriented-rectangle metric. |
| DEV-08 RETAINED | A6, pp. 10-12: next-sample application, predicted launch state, hold on unusable result | MATLAB [run_instance](../../src/+ecu/+experiment/run_instance.m), lines 184-280, solves from current measurement and applies the new candidate in that interval; rejected results abort. The inspected controller model routes solver commands directly; its enclosing plant/actuator delay was not fully audited. | Preserve the MATLAB runner's existing timeline unless changing it is requested. Check each backend independently. A separate ASM launch predictor does not establish that every loop uses delayed application. |
| DEV-09 RETAINED | A6, pp. 11-12: normalized status mapping, full-plan usability, last usable iterate and persistent post-failure flags | MATLAB runner checks finite X/U and the candidate input box, accepts convergence or an allowed status-2 stop, and aborts otherwise. It does not implement the complete V5 hold/usability policy. The separate [ASM hold helper](../../scripts/integration/asm/adapters/command_hold_and_validity.m) has age-expiry behavior and configurable accepted statuses; it is a different policy. | Keep failure policies distinct by backend. Do not silently substitute one for another, claim the nine V5 failure cases passed, or hide aborted runs. |
| DEV-10 RETAINED | A6/A9.4, pp. 10-11,17: full stage-aware iterate shift and cold-start station advancement | [shift_warm_start](../../src/+ecu/+control/shift_warm_start.m) shifts only X/U; [initial_guess](../../src/+ecu/+control/initial_guess.m) repeats the five-state launch vector. Dual/slack initialization policies vary by execution path. | Preserve explicit current initialization and disclose missing fields. Never infer full initialization from primal trajectories alone or invent a station-state cold start in this five-state OCP. |
| DEV-11 RETAINED | A4, p. 7: job-stage obstacle time is `(i+1)*Ts` | [prepare_horizon](../../src/+ecu/+scenario/prepare_horizon.m), lines 85-121, starts prediction at `i*Ts` relative to current sample. Current station preparation also follows the previous speed-error trajectory. | Keep this consistent with the current runner. Advancing obstacle data by one tick without changing the launch/application timeline is not an isolated correction. |
| DEV-12 RETAINED | A7, pp. 12-13: 300 IDs/family, prescribed splits; F3 braking range `[-4,-2]`; draw curvature in every family | Current [scenario_config](../../config/scenario_config.m) allows one instance/family and uses common braking `[-6,-3]`; [gen_instance](../../src/+ecu/+scenario/gen_instance.m) draws curvature only in F2. | Preserve existing scenario identities for reproduction. A cohort expansion or V5 scenario correction must explicitly define the new generation/version/split and preserve old results. |
| DEV-13 RETAINED | A3/A4, p. 7: non-reversing plant, stopped event at vx<=0.5 m/s, yaw bound using max(vx,2) | [plant_rhs](../../src/+ecu/+model/plant_rhs.m) has no reverse clamp; [check_termination](../../src/+ecu/+scenario/check_termination.m) has no stopped-speed input/event; [constraint_bounds](../../src/+ecu/+control/constraint_bounds.m) divides by positive vx without the 2 m/s floor. | State the current operating limits and termination semantics. Changing low-speed handling is a model/protocol change, not a documentation fix. |
| DEV-14 RETAINED | A2/A9.8, pp. 5,18: launch-state costate from lower minus upper multipliers, calibrated by finite differences | [collect_diagnostics](../../src/+ecu/+control/collect_diagnostics.m), lines 77-80, returns upper minus lower. | Preserve raw multipliers and record the existing signed convention. Do not use that field as the V5 costate without a scoped sign/calibration correction. |

## Open capability and verification gaps

| ID / status | Observed gap and evidence | Constraint on claims / next scoped work |
| --- | --- | --- |
| GAP-01 OPEN | A8 fixed label/descriptor CSV schema is incomplete. [make_labels](../../src/+ecu/+offline_analysis/make_labels.m) returns label metadata and separate history tables; the inspected saved example had 26 label columns, without family/instance/split or the flattened history columns. | Existing labels are useful five-state results, not the full V5 dataset schema. Add requested metadata/export capabilities without fabricating missing values. |
| GAP-02 OPEN / VERIFY | Replay/reference tools exist, including stored-iterate online runs, MIRROR/PROJECT reference profiles, 500-iteration exact-Hessian solves, and prefix tests. [create_solver](../../src/+ecu/+offline_analysis/create_solver.m) reuses the old OCP; [import_matlab_run](../../src/+ecu/+offline_analysis/import_matlab_run.m) intentionally omits recorded pi and reconstructs bounds. | Reuse the tools, preserving their five-state scope. Full recorded replay fidelity and a complete S3 instrument certificate are not established by function presence. |
| GAP-03 OPEN | [online_run](../../src/+ecu/+offline_analysis/online_run.m) indexes iterates through reported L, while A2 requires dropping the non-produced final iterate after status 4. [make_labels](../../src/+ecu/+offline_analysis/make_labels.m) excludes that final statistics row for r_diag but not the corresponding general iterate range. | Check status-4 histories/count bounds before relying on them. This is an open correctness item, not a behavior the baseline decision requires perpetuating. |
| GAP-04 VERIFY | Source [simulink_options](../../src/+ecu/+control/simulink_options.m) enables pi/slack inputs, but the inspected SCALEXIO generated JSON/C has no reset/pi/slack initialization input ports. Its cap port and history outputs are present; stored-iterate/final-residual options in that generated JSON were false. | Distinguish current source settings, generated C, linked binary, and actual model wiring. Do not certify the A14 hardware replay convention or regenerate the solver incidentally. |
| GAP-05 VERIFY | Config pins acados v0.5.4; A2 calls were checked against v0.6.0 in the assignment. The audited interactive MATLAB session reported six computational threads. | Another acados version is not automatically forbidden, but API behavior must be checked on the selected build. Historical timing thread/affinity settings cannot be inferred from the current interactive session. No reportable timing certification was performed. |
| GAP-06 OPEN | Campaign/freezing, descriptor-column registry, H-T/H-F, coupling/loss protocols, member 2b/3/4 implementations, Gate A/B reports, signatures/footprint and final handover artifacts were not located in the scoped repository search. Existing builds/recordings and replay tools were located. External archives were not audited. | Do not mark research blocks complete from folder names or old reports. New research deliverables may be added when requested; absence is not a frozen model characteristic. Check external evidence before declaring global absence. |
| GAP-07 VERIFY | ASM helpers include a launch predictor and a friction-limited least-squares wheel allocator; V5 A15 prescribes a nominal allocation interface. Selection and commissioning of all ASM/top-level models were not fully audited. | Name the adapter actually selected and keep allocation effects separate from solver effects. Existing integration is not evidence of the prescribed V5 comparison or permission for new allocation research. |

## Checks before each affected edit or experiment

1. Read this reference, the relevant assignment sections, the coding standards,
   and the current source/model contract. Select only context relevant to the task.
2. Identify backend, scenario, solver/build, parameters, units, dimensions, clocks,
   initialization, and failure/application policy. Preserve unsaved user changes.
3. State whether the task preserves the baseline or corrects named DEV/GAP IDs.
   Add or amend a saved plan for substantial work under [planning rules](../PLANS.md).
4. For preservation work, define regression checks against the actual selected
   baseline. Do not impose a conflicting V5 threshold without identifying that as
   a separate specification comparison. Match checks to the scope; no unnecessary
   solver run, full rebuild, deployment, or benchmark is implied.
5. For a requested correction, describe the intended before/after behavior and its
   consequences for solver generation, port/bus sizes, replay, tests, logging, and
   previous results. Continue within the already authorized change scope; do not
   create repetitive approval gates. Clarify only consequential missing intent.
6. Retain failures and raw data. Record source/build identities and the applicable
   baseline label in result provenance using existing storage/contracts.
7. Report baseline regression results separately from assignment conformance.
   Never label retained deviations as V5 compliant or mix runs across changed
   configurations without an explicit comparison design.

## Updating the model reference without drift

When a requested change corrects a row, retain its ID and history. Record the
request/plan, date, affected backend/build, new behavior, checks and evidence, and
whether the row is corrected for all paths or only one. Assign a new baseline label
when model/protocol semantics change. Do not mark a row corrected merely because
an implementation file was edited; check the selected generated/runtime path where
applicable. An unrelated task must not silently adjust neighboring deviations.

If the assignment changes, version the readable requirements reference and record
the source version separately. If this reference and live code unexpectedly differ,
inspect the cause before dependent edits or claims; do not overwrite user work to
force the register to match. Record genuine new findings and unresolved ambiguity.
Keep [technical debt](../exec-plans/tech-debt-tracker.md) linked to this register
rather than create a competing list of model defaults.

## Decision history

| Date | Decision | Effect |
| --- | --- | --- |
| 2026-12-06 | User designated assignment Version 5 as the governing assignment and requested a readable requirements reference. | Original PDF and requirements.md retain assignment semantics. |
| 2026-12-06 | User directed continuation with the current implementation as the model reference until future changes correct its differences. | Establish this working baseline; preserve known differences during ordinary work; plan and record scoped corrections. |

No model, solver, dataset, or research milestone was changed or certified by writing
this reference. The register governs how future work is scoped, checked, and reported.

## Scoped ASM measurement-definition correction — 2026-12-08

The owner explicitly authorized changing the source ASM adapter to the A3 ASM
definition: speedError = vx*cos(theta)-vy*sin(theta)-referenceSpeed. The previous
division by 1-curvature*e was removed. The adapter and recorded conversion check
reuse ecu.model.asm_speed_error; five-state interfaces, projection/heading wrapping
and solver/controller equations are retained. Nominal integration and its invariant
are a separate backend; existing DEV/GAP entries are not globally cleared.

Check 11 now has an ASM conversion mode using actual recorded adapter identities
and exact common Device/XIndex/timestamps. It can verify the ASM definition against
logged speed error, using an explicit comparison tolerance (default 1e-9 m/s), with
CheckKind=asm_speed_error_conversion and NominalInvariantCertified=false. It does
not require or invent a low-speed flag for this algebraic comparison. Nominal mode
retains its drift threshold and low-speed policy requirements.

Evidence: affected adapter straight/curved/wrapped-heading regression tests and
small synthetic recorded-channel extraction/check tests passed. Changed MATLAB
sources passed static analysis. No actual recorded-data analysis, model edit, target
build or deployment was performed. Historical recordings and already compiled
models/binaries keep their prior behavior; source correction alone does not update
them. See [the scoped plan](../exec-plans/active/asm-speed-error-check11-2026-12-08.md).

## S4 Family 1 opt-in extension — 2026-12-09

S4 explicitly extends DEV-12 scenario identity coverage through an optional configuration argument to gen_instance. Legacy two-argument callers retain scenario_config.instances_per_family=1 and existing draws/geometry. S4 prepareInstances opts into IDs 1–300, with development cohorts 1–150/151–200. Synthetic checks established that the explicit configuration reproduces the legacy instance 1 exactly and produces calibration ID 151 with seed 1151; no recording was generated. This does not correct the other DEV-12 differences or establish a measured campaign.

The S4 orchestration retains DEV-01/02/03 and the documented timeline/initialization/geometry baseline. New collection/analysis interfaces are in scripts/s4/RECORDING_CONTRACT.md. S3b's activity proxy remains unchanged. A cold-only interface reuses existing label calculations; status-4 online history now excludes the non-produced final iterate (GAP-03 collection fix). Hardware replay ports and actual target deployment still require verification; GAP-04 is not closed by source options.
