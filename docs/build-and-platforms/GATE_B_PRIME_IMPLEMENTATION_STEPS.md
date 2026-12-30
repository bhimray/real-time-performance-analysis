I've created a [detailed Gate B′ implementation plan](../exec-plans/active/gate-b-prime-sustained-2026-12-29.md) and linked it to our S6 procedure.

I also inspected the existing MATLAB replay driver and generated C S-function. **We need changes to both to achieve continuous execution.**

# 1. Proposed architecture

We will preserve the existing Gate A implementation and create a dedicated sustained-load application.

| Component | Existing Gate A | Proposed Gate B′ |
|---|---|---|
| Simulink model | `gateA_target_replay` | `gateB_sustained_replay` |
| Replay driver | `targetReplayDriver.m` | `sustainedReplayDriver.m` |
| Solver | Timing variant | Dedicated timing variant |
| Iteration cap | 5 | 10 |
| Frozen records | 10 | Same 10 |
| Record order | Scheduled | Continuous cyclic |
| Memory-load model | Optional | Absent |
| Termination | Number of solves | Elapsed time |
| ConfigurationDesk | Application_001/002 | Application_003 |
| ControlDesk | Existing experiments | Dedicated experiment |

This allows us to return to Gate A Day 2 without modifying its existing configuration.

# 2. Changes to the C S-function

## Current behavior

I checked the generated C file around lines 339–350. Its logic effectively does this:

```c
if (run_reset != 0.0 || run_enable == 0.0)
{
    acados_reset(capsule, 1);
    reset_ack = 1.0;
    return;
}
```

Consequently, asserting reset and enable simultaneously causes the function to return without solving.

I also found another reset operation around line 422 that needs to be accounted for.

## Proposed behavior

For the dedicated sustained variant, each active invocation will perform:

```text
Validate inputs
       ↓
Reset solver exactly once
       ↓
Load frozen problem
       ↓
Load frozen initialization
       ↓
Set iteration cap = 10
       ↓
Execute acados_solve()
       ↓
Extract timing and results
       ↓
Publish result and solve ID
```

### Implementation tasks

- [ ] Create a dedicated generated solver variant.
- [ ] Implement reset and solve within one invocation.
- [ ] Prevent duplicate resetting.
- [ ] Preserve all 17 solver inputs and 27 timing outputs.
- [ ] Preserve the existing numerical solver configuration.
- [ ] Keep `store_iterates` disabled.
- [ ] Make the change reproducible through the generation pipeline.
- [ ] Verify existing Gate A generated sources remain unchanged.

# 3. Changes to ReplayDriver

The current driver uses separate reset and solve activations. Its existing warm-up also repeats record 1 for 200 solves.

The new driver will use a time-based state machine.

```text
                 IDLE
                   │
                  Arm
                   ↓
          IDLE TEMPERATURE
               60 seconds
                   ↓
                WARM-UP
               60 seconds
                   ↓
             MEASUREMENT
               25 minutes
                   ↓
          FINAL RESULT CHECK
                   ↓
                  DONE
```

An abort or execution failure transitions to a fault state.

## Record selection

During warm-up and measurement:

```matlab
recordId = mod(solveIndex, 10) + 1;
```

| Task activation | Record | Cap |
|---:|---:|---:|
| 1 | 1 | 10 |
| 2 | 2 | 10 |
| 3 | 3 | 10 |
| 4 | 4 | 10 |
| ... | ... | ... |
| 10 | 10 | 10 |
| 11 | 1 | 10 |
| 12 | 2 | 10 |

The measured phase starts again from record 1.

Every invocation restores the complete frozen initialization, including:

- `x_init`
- `u_init`
- `pi_init`
- `lam_init`
- `slacks_init`
- Parameter trajectories
- Initial-state bounds
- Nonlinear constraint bounds

We will avoid carrying the previous solution into the next record.

# 4. Proposed Simulink structure

```text
 Frozen Library        ControlDesk Parameters
       │                         │
       └────────────┬────────────┘
                    ↓
           SustainedReplayDriver
                    │
                    ↓
                 Demux
                    │
                    ↓
          Dedicated S-Function
                    │
          ┌─────────┴─────────┐
          ↓                   ↓
    Result feedback       Telemetry
          │                   │
      Unit Delay          ControlDesk
          │
          └──→ ReplayDriver
```

The driver validates the preceding result while preparing the current solve. This avoids inserting an additional waiting period.

# 5. ControlDesk parameters

I propose exposing the following parameters.

| Parameter | Default | Purpose |
|---|---:|---|
| `gateArm` | 0 | Start experiment |
| `gateAbort` | 0 | Stop experiment |
| `gateRunId` | 1 | Identify recording |
| `gateIterationCap` | 10 | SQP iteration cap |
| `gateIdleDuration_s` | 60 | Idle temperature collection |
| `gateWarmupDuration_s` | 60 | Solver warm-up |
| `gateMeasurementDuration_s` | 1500 | Sustained execution |
| `gatePilotMode` | 0 | Period calibration |

Durations can be shortened during commissioning. Formal runs will enforce the prescribed settings.

Configuration changes during an active run should trigger a fault.

# 6. Determining the task period

The S6 requirement specifies:

\[
T_s = 1.1 \times P_{99}(T_{\mathrm{turnaround}})
\]

We need a preliminary timing measurement.

### Procedure

- [ ] Start with a conservative task period.
- [ ] Execute the ten records continuously at cap 10.
- [ ] Record 60 seconds of warm-up.
- [ ] Calculate P99 of native controller task turnaround.
- [ ] Determine the supported scheduler period.
- [ ] Configure the final task period.
- [ ] Rebuild if necessary.
- [ ] Verify the actual execution frequency.

For example, if the measured P99 is 32 ms:

\[
T_s = 1.1(32)=35.2\text{ ms}
\]

If the scheduler supports only whole milliseconds, we would propose rounding upward to 36 ms.

This calculation is required for laboratory configuration. The scientific analysis remains on the office PC.

# 7. Variables to record

## Experiment identification

- `run_id`
- `phase`
- `record_id`
- `cycle_id`
- `solve_id`
- `result_solve_id`
- `job_tick`
- `elapsed_time_s`

## Solver performance

- `commanded_cap`
- `sqp_iterations`
- `solver_status`
- `solver_time_s`
- `qp_time_s`
- `linearization_time_s`
- `result_valid`
- `reset_ack`

## Driver diagnostics

- `armed`
- `busy`
- `done`
- `driver_fault`
- `failure_reason`
- `completed_solve_count`

## SCALEXIO native measurements

- Task Turnaround Time
- Max Task Turnaround Time
- Task Call Counter
- Overrun Count
- CPU temperature, if accessible

**Native task turnaround is the primary timing measurement.** Solver CPU time is supplementary.

We will avoid large iterate-history signals during this experiment.

# 8. Verification before formal collection

### PC verification

- [ ] Compare the existing and new solver at cap 10.
- [ ] Verify all ten records.
- [ ] Compare final X, U, multipliers, slacks and residuals.
- [ ] Verify record 10 transitions correctly to record 1.
- [ ] Verify initialization independence.
- [ ] Verify phase transitions.
- [ ] Test abort and restart behavior.

### SCALEXIO verification

- [ ] Verify exactly one solve per active task period.
- [ ] Verify actual iteration counts.
- [ ] Verify no missing solve IDs.
- [ ] Verify turnaround-time association.
- [ ] Verify temperature availability.
- [ ] Check recording overhead and storage capacity.
- [ ] Perform a short commissioning run.

# 9. Formal data collection

Once commissioned, we will collect:

| Phase | Run 1 | Run 2 | Run 3 |
|---|---:|---:|---:|
| Idle | 60 s | 60 s | 60 s |
| Warm-up | 60 s | 60 s | 60 s |
| Measurement | 25 min | 25 min | 25 min |
| Total | 27 min | 27 min | 27 min |

**Total minimum recording duration: 81 minutes.**

Proposed filenames:

```text
gateBprime_pilot.mf4
gateBprime_run01.mf4
gateBprime_run02.mf4
gateBprime_run03.mf4
```

# 10. Today's execution order

1. Implement the dedicated sustained solver.
2. Implement the sustained replay driver.
3. Create the Simulink model.
4. Verify numerical equivalence.
5. Build the SCALEXIO application.
6. Configure ControlDesk.
7. Collect the timing pilot.
8. Configure the final task period.
9. Collect three sustained runs.
10. Restore Gate A settings.
11. Collect Gate A Day 2.
12. Transfer recordings to the office PC.

---

**Current status:** Planning and source inspection are complete. No solver code, Simulink models or deployed applications have been modified during this planning step.

My recommendation is to begin with the dedicated C S-function generation changes, because the entire continuous-execution design depends on that behavior.
