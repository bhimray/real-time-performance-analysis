# Warm-start solve-time fallback

## Behavior
The optional final input of `ecu.control.run_warm_start` is `solveTimePrev_s`,
in seconds, from the same delayed result as xPlanPrev/uPlanPrev/piPlanPrev/
lamPlanPrev/slackPlanPrev and jobTickPrev. It is saved only when a newer usable
plan is accepted. Reset clears it. Existing 13-input callers retain tick-only
behavior until the new input is connected.

The shift is `max(jobTick - savedJobTick, ceil(savedSolveTime_s/0.05))` when
the saved solve took more than one period. At or below 50 ms the existing
tick-based shift is used. Nonfinite/negative durations are ignored.
Examples at a tick-based age of one: 50 ms -> 1, 70 ms -> 2, 110 ms -> 3.
A measured tick jump of four remains four when solve time implies three.
The estimates are not added. Existing horizon-tail repetition and multiplier
shifting are preserved. Raw jobTick/jobTickPrev pass through unchanged;
they are absolute identities, not duration ratios.

This corrects a warm-start age estimate only. It does not advance the run clock,
change launch prediction/command timing, recover missed tasks, or establish
deadline/safety compliance. Solver cpu_time excludes other task work and is
not an actual overrun count.

## Manual model edit (user-owned)
Model: models/harnesses/nmpc_controller_updated_R2024b.slx.
The model was clean and was left unchanged. No build or simulation was run.

1. Open Subsystem/controller_subsys/warm_start.
2. In the existing Bus Selector1 fed by the delayed telemetery input, select
   `slack_values,cpu_time` in that order. Keep slack_values connected.
   This telemetry already passes through result_handling/previous_telemetry;
   do not feed the current solve directly back into warm_start.
3. Replace the code in a6_warm_start Function with the wrapper below. It adds
   one input, solveTimePrev_s, at the end and preserves all nine outputs.
4. Connect Bus Selector1's new cpu_time output to solveTimePrev_s.
   Confirm it is scalar seconds. Save the model when ready.
5. Before target use, compile/test the model and inspect shiftsteps alongside
   the paired previous cpu_time and raw job ticks. Those model/target checks
   have not been performed by the code-only change.

```matlab
function [xGuess, uGuess, shiftSteps, piInit, slacksInit, lamInit, ...
    jobTick, jobTickPrev, resetApplied] = a6_warm_start( ...
    xPlanPrev, uPlanPrev, piPlanPrev, lamPlanPrev, ...
    slackPlanPrev, planUsablePrev, jobTickPrev, xLaunch, ...
    jobTick, uCold, isWarmStart, resetPlan, resetComplete, solveTimePrev_s)

[xGuess, uGuess, shiftSteps, piInit, slacksInit, lamInit, ...
    jobTick, jobTickPrev, resetApplied] = ecu.control.run_warm_start( ...
    xPlanPrev, ...
    uPlanPrev, ...
    piPlanPrev, ...
    lamPlanPrev, ...
    slackPlanPrev, ...
    planUsablePrev, ...
    jobTickPrev, ...
    xLaunch, ...
    jobTick, ...
    uCold, ...
    isWarmStart, ...
    resetPlan, ...
    resetComplete, ...
    solveTimePrev_s);
end
```

## Actual scheduler evidence
MeasurementData contains dSPACE task Overrun Count and Task Call Counter
channels. Those host measurement channels are not automatically Simulink
input signals. No runtime overrun-counter API was verified or wired here.
A cumulative overrun counter would need differencing and pairing to the
accepted plan; its meaning depends on the task overrun/scheduling policy.
A hardware elapsed launch clock remains preferable for measuring plan age.

## Verification
Five synthetic tests in tests/automation/test_warm_shift_timing.m passed:
period boundaries, tick jumps without double counting, invalid durations,
timing paired to the saved usable plan, and legacy calls/reset.
Code Analyzer: zero findings in the two changed control functions and test.
Preserves the five-state/N40/physical-input baseline and existing warm-start
stage handling (DEV-01/02/03/04/10). Only the requested shift-age fallback is new.

## Model wrapper implemented
The user subsequently authorized native Stateflow API editing. The saved
MATLAB Function block now has solveTimePrev_s as input 14 and passes it to
run_warm_start. Existing 13 input lines and nine output lines were verified
unchanged. The new input is deliberately unconnected; Bus Selector1 was not
changed. Connect delayed telemetry cpu_time before using the fallback.
No model compilation, simulation or build was run.
