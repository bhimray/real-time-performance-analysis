function shiftSteps = warm_shift_steps(tickSteps, solveTime_s, sampleTime_s)
%WARM_SHIFT_STEPS Estimate saved-plan age using ticks and paired solver duration.
% Solver duration is a lower-bound estimate, not a measured overrun counter.
% Invalid durations leave the tick-based shift unchanged. Never add estimates
% to tick jumps: that would count the same missed periods twice.
%#codegen

assert(isfinite(sampleTime_s) && sampleTime_s > 0);
shiftSteps = tickSteps;
if isfinite(solveTime_s) && solveTime_s > sampleTime_s
    durationSteps = solveTime_s/sampleTime_s;
    if isfinite(durationSteps)
        shiftSteps = max(tickSteps, ceil(durationSteps));
    end
end
end
