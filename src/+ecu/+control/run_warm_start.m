function [xGuess, uGuess, shiftSteps, piInit, slacksInit, lamInit, ...
          jobTick, jobTickPrev, resetApplied] = run_warm_start( ...
    xPlanPrev, uPlanPrev, ...
    piPlanPrev, lamPlanPrev, slackPlanPrev, ...
    planUsablePrev, jobTickPrev, ...
    xLaunch, jobTick, uCold, isWarmStart, resetPlan, resetComplete, ...
    solveTimePrev_s)
%#codegen
%A6_WARM_START Build cold-start or shifted warm-start solver inputs.
%
% resetPlan:
%   true  -> Clear saved plan and return cold-start guesses.
%   false -> Accept usable plans and warm start when available.
%
% resetApplied forwards the run coordinator's complete reset acknowledgement.
% resetPlan clears local memory during both reset and the disabled ready state.
%
% Optional solveTimePrev_s is in seconds, paired with the previous plan.
% Omit it to retain tick-only behavior. jobTick/jobTickPrev remain raw IDs.
%
% The coordinator also resets delayed results, held commands and solver memory.

persistent savedX savedU savedPi savedSlacks savedLam
persistent savedJobTick savedSolveTime_s hasSavedPlan

if nargin < 14
    solveTimePrev_s = 0;
end

%% Initialize or reset saved plan
if isempty(hasSavedPlan) || resetPlan
    savedX = zeros(5, 41);
    savedU = zeros(3, 40);
    savedPi = zeros(5, 40);
    savedSlacks = zeros(10, 40);
    savedLam = zeros(1050, 1);

    savedJobTick = uint32(0);
    savedSolveTime_s = 0;
    hasSavedPlan = false;
end

resetApplied = logical(resetComplete);

%% Initialize cold-start outputs
xLaunch = reshape(xLaunch, 5, 1);

xGuess = repmat(xLaunch, 1, 41);
uGuess = reshape(uCold, 3, 40);

shiftSteps = 0;
piInit = zeros(200, 1);
slacksInit = zeros(400, 1);
lamInit = zeros(1050, 1);

% During reset, do not accept or reuse an incoming plan.
if resetPlan
    return;
end

%% Save a newer usable plan
if planUsablePrev && jobTickPrev < jobTick && ...
        (~hasSavedPlan || jobTickPrev > savedJobTick)

    savedX = reshape(xPlanPrev, 5, 41);
    savedU = reshape(uPlanPrev, 3, 40);
    savedPi = reshape(piPlanPrev, 5, 40);
    savedSlacks = reshape(slackPlanPrev, 10, 40);
    savedLam = reshape(lamPlanPrev, 1050, 1);

    savedJobTick = jobTickPrev;
    savedSolveTime_s = solveTimePrev_s;
    hasSavedPlan = true;
end

%% Shift the saved plan
useWarmStart = isWarmStart && hasSavedPlan && ...
    jobTick > savedJobTick;

if useWarmStart
    tickSteps = double(jobTick - savedJobTick);
    shiftSteps = ecu.control.warm_shift_steps( ...
        tickSteps, savedSolveTime_s, 0.05);

    % Shift states and inputs; repeat the final column at the tail.
    stateColumns = min((1:41) + shiftSteps, 41);
    inputColumns = min((1:40) + shiftSteps, 40);

    xGuess = savedX(:, stateColumns);
    uGuess = savedU(:, inputColumns);

    % Dynamics equality multipliers.
    piInit = reshape(savedPi(:, inputColumns), 200, 1);

    % Each column contains [sl; su].
    % Preserve the existing boundary-column treatment.
    shiftedSlacks = savedSlacks;
    shiftedSlacks(:, 2:39) = ...
        savedSlacks(:, min((2:39) + shiftSteps, 40));

    slacksInit = reshape(shiftedSlacks, 400, 1);

    % Shift interior inequality multipliers.
    lam0 = savedLam(1:36);
    interiorLam = reshape(savedLam(37:end), 26, 39);

    shiftedLam = interiorLam;
    shiftedLam(:, 1:38) = ...
        interiorLam(:, min((1:38) + shiftSteps, 39));

    % Update stage-zero input-bound multipliers.
    sourceStage = min(shiftSteps, 39);

    lam0(1:3) = interiorLam(1:3, sourceStage);
    lam0(14:16) = interiorLam(9:11, sourceStage);

    lamInit = [lam0; shiftedLam(:)];
end

%% Always enforce the current launch state at node zero
xGuess(:, 1) = xLaunch;

end
