# Independent-run controller reset

Implemented for `models/harnesses/nmpc_controller_updated_R2024b.slx`.
The live model's unsaved edits, including corrected solver input order, were
preserved before modification.

## Operation

`resetPlanCmd` requests a complete controller reset. `controllerEnableCmd`
feeds `execution.enable` and defaults to false. The controller remains in a
ready state until explicitly enabled. A fresh model start also performs the
solver reset handshake before allowing its first solve.

For a new maneuver or selected-sample run:

1. Set `controllerEnableCmd=0`.
2. Set `resetPlanCmd=0` and wait for `resetApplied=0` to establish a fresh edge.
3. Set `resetPlanCmd=1` and wait for `resetApplied=1`.
4. Restore the plant/sample state, reference, obstacles and experiment settings
   while reset remains asserted.
5. Release `resetPlanCmd=0`. Keep enable false while preparing the recorder.
6. Start the maneuver and enable the controller. The automation issues these
   writes consecutively, after host-side setup waits. This is not a hardware-
   synchronized plant/controller trigger.
7. Disable the controller when stopping or aborting the run.

Use ControlDesk's exported parameters:

- `Tunable Parameters/resetPlanCmd`
- `Tunable Parameters/controllerEnableCmd`

The existing acknowledgement path remains
`Model Root/Subsystem/controller_subsys/warm_start/resetApplied`.
It now reports completion of the coordinated reset, rather than just entry
into the warm-start helper's reset branch.

## What is reset

- Persistent warm-start plans, multipliers, slacks and saved job tick.
- Delayed predictions, telemetry and the held applied command.
- Solver iterate and QP memory through `acados_reset(capsule,1)`.
- The run's launch-time origin and local job tick.
- Candidate eligibility: solver results carry a run ID, valid flag and job tick.
  Old-run results and old-run acknowledgements are rejected.

The ready/reset states never invoke the NLP solver. They clear solver outputs,
report status `-999` (no solve), and publish no valid candidate. Data-dependent
launch prediction, horizon construction and input packing are bypassed while
idle, so zero-speed and empty-traffic sensor inputs cannot block reset.

The first active solve uses cold guesses computed from the current launch
state. Warm mode then reuses eligible results from this run. Setting the
existing `isWarmStart` Constant to zero supplies cold guesses on every solve;
it does not request an independent solver-memory reset on every sample.
The existing multiplier/slack boundary-shift policy was retained.

## S-function interface

Inputs 1-14 retain their verified order (reset at 8, iteration cap at 14).
Three scalar double inputs are appended: 15 `solve_enable`, 16 `run_id`,
17 `job_tick`. Four scalar double outputs are appended: 23 `solver_reset_ack`,
24 `result_valid`, 25 `result_run_id`, 26 `result_job_tick`.

The generated C, project-owned generation templates, MEX and model are updated
together. The reset input is now a reset hold: an asserted reset returns after
clearing memory without solving. A disabled solver also clears memory without
solving. Existing diagnostic port numbers are preserved.

## Validation

- Rebuilt Windows MEX using the project's private Windows acados libraries.
- Rendered the authoritative template: 17 inputs and 26 outputs.
- Model connectivity and chart lint: no issues.
- Isolated copy of the actual controller: compiled successfully.
- Simulink Test: three scenarios, nine assessments passed (disabled, missing
  solver acknowledgement, held reset).
- `tests/check_run_boundaries.m`: startup handshake, foreign-run rejection,
  old acknowledgement rejection, held reset, ready state, local tick restart,
  clock rollback and held-command reset passed.
- `tests/run_reset_experiment.m`: real MEX simulations in warm and cold modes.
  First solve after an unrelated prior run/reset matched a fresh run with
  maximum absolute difference **0** across inputs, initializations, solver
  status, command and predicted trajectory. Idle zero-speed/empty-traffic
  inputs were also exercised successfully.

The full dSPACE I/O model could not compile in this MATLAB session because
`dsmpblib` was unavailable. ConfigurationDesk/SCALEXIO compilation, deployment,
ControlDesk variable-description refresh and live automation execution remain
target-side checks. No application was deployed and no bench was started.

Rebuild the target application and reload its matching variable description
before using the new `controllerEnableCmd` parameter. An old SDF/TRC describes
the old application interface.
