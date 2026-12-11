function [uApplied, planUsable] = run_command(xPlanPrev, uPlanPrev, ...
    statusPrev, candidateValid, uAppliedPrev, uLower, uUpper, resetActive, uInitial)
%RUN_COMMAND A reset invalidates both the old candidate and the held command.
%#codegen
uApplied = reshape(uInitial, 3, 1);
planUsable = false;
if resetActive
    return;
end
uApplied = reshape(uAppliedPrev, 3, 1);
if ~candidateValid
    return;
end
statusOK = statusPrev == 0 || statusPrev == 2 || statusPrev == 3 || statusPrev == 7;
if ~statusOK
    return;
end
xPlan = reshape(xPlanPrev, 5, 41);
uPlan = reshape(uPlanPrev, 3, 40);
tolerance = 1e-6 * [9000; 9000; 6000];
lower = reshape(uLower, 3, 1) - tolerance;
upper = reshape(uUpper, 3, 1) + tolerance;
if all(isfinite(xPlan(:))) && all(isfinite(uPlan(:))) && ...
        all(all(uPlan >= lower & uPlan <= upper))
    uApplied = uPlan(:, 1);
    planUsable = true;
end
end
