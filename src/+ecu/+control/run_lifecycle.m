function [jobTick, firstLaunchTime_s, resetActive, solveEnable, runId, ...
    resetApplied, candidateValid] = run_lifecycle(clock_s, resetRequest, ...
    runEnable, solverResetAckPrev, resultValidPrev, resultRunIdPrev)
%RUN_LIFECYCLE Separate independent runs from controller scheduler ticks.
%#codegen
% A disabled controller stays ready and never solves. A run starts only after
% the solver has acknowledged a reset carrying the current run identifier.
persistent epoch origin haveOrigin lastClock lastReset lastEnable
if isempty(epoch)
    epoch = 1.0;
    origin = 0.0;
    haveOrigin = false;
    lastClock = clock_s;
    lastReset = logical(resetRequest);
    lastEnable = logical(runEnable);
end
assert(isfinite(clock_s));
newBoundary = (resetRequest && ~lastReset) || ...
    (~runEnable && lastEnable) || clock_s < lastClock;
if newBoundary
    assert(epoch < 4294967295.0, 'Run identifier exhausted; restart application.');
    epoch = epoch + 1.0;
    haveOrigin = false;
end
ackCurrent = logical(solverResetAckPrev) && resultRunIdPrev == epoch;
if resetRequest || ~runEnable
    haveOrigin = false;
elseif ~haveOrigin && ackCurrent
    origin = clock_s;
    haveOrigin = true;
end
solveEnable = haveOrigin && runEnable && ~resetRequest;
resetActive = ~solveEnable;
runId = epoch;
jobTick = uint32(0);
firstLaunchTime_s = clock_s;
if solveEnable
    firstLaunchTime_s = origin;
    jobTick = uint32(round((clock_s - origin) / 0.05));
end
resetApplied = logical(resetRequest) && ackCurrent;
candidateValid = solveEnable && logical(resultValidPrev) && ...
    resultRunIdPrev == epoch;
lastClock = clock_s;
lastReset = logical(resetRequest);
lastEnable = logical(runEnable);
end
