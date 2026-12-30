function [inputs, done, fault, execute, meta] = targetReplayDriver( ...
    data, schedule, controls, ack, valid, resultId, iterations, status, requestedCap)
%TARGETREPLAYDRIVER Armed fixed-work replay with explicit trial identities.
%#codegen
% controls: arm, abort, session, condition, load%, K, repetitions, warmup, settleSteps.
% schedule: one [record_id, repetition_id] row per measured attempt.
% Phases: idle=0, reset=1, solve=2, await=3, done=4, fault=5.
if nargin < 9
    requestedCap = 5;
end
capFinite = isfinite(requestedCap);
cap = 5;
if capFinite
    cap = min(200, max(1, round(requestedCap)));
end
persistent phase trial completed nextId activeId saved lastArm errorCode settling resetWait savedCap
if isempty(phase)
    savedCap = 5;
    phase = 0;
    trial = 1;
    completed = 0;
    nextId = 1;
    activeId = 1;
    saved = zeros(9, 1);
    lastArm = false;
    errorCode = 0;
    settling = 0;
    resetWait = 0;
end
arm = controls(1) ~= 0;
busy = phase >= 1 && phase <= 3;
if busy && controls(2) ~= 0
    phase = 5;
    errorCode = 6;
elseif busy && (~capFinite || cap ~= savedCap || any(controls(3:9) ~= saved(3:9)))
    phase = 5;
    errorCode = 7;
elseif arm && ~lastArm && ~busy
    saved = controls;
    savedCap = cap;
    legal = capFinite && all(isfinite(controls)) && all(controls == floor(controls)) && ...
        controls(2) == 0 && controls(3) >= 1 && any(controls(4) == [0; 1]) && ...
        any(controls(5) == [0; 1; 2; 5; 10; 25; 50; 75; 100]) && ...
        controls(6) >= 0 && controls(7) >= 1 && ...
        any(controls(8) == [0; 1]) && controls(9) >= 0 && ...
        (controls(4) == 1 || (controls(5) == 0 && controls(6) == 0));
    if legal && controls(8) == 0
        legal = size(schedule, 1) == size(data, 2) * controls(7);
    end
    trial = 1;
    completed = 0;
    errorCode = 0;
    settling = controls(9);
    resetWait = 0;
    activeId = nextId;
    nextId = nextId + 1;
    if legal && nextId < 4294967295
        phase = 1;
    else
        phase = 5;
        errorCode = 7;
    end
elseif phase == 1
    if settling > 0
        settling = settling - 1;
    elseif ack == 1 && resultId == activeId
        phase = 2;
        resetWait = 0;
    else
        resetWait = resetWait + 1;
        if resetWait > 100
            phase = 5;
            errorCode = 1;
        end
    end
elseif phase == 2
    % The preceding synchronous solver call must now be visible through delays.
    phase = 3;
    if valid ~= 1
        phase = 5;
        errorCode = 2;
    elseif resultId ~= activeId
        phase = 5;
        errorCode = 3;
    elseif iterations ~= savedCap
        phase = 5;
        errorCode = 4;
    elseif ~any(status == [0; 2; 3; 7])
        phase = 5;
        errorCode = 2;
    else
        completed = completed + 1;
        if saved(8) ~= 0
            total = 200;
        else
            total = size(schedule, 1);
        end
        if completed == total
            phase = 4;
        else
            trial = trial + 1;
            activeId = nextId;
            nextId = nextId + 1;
            if nextId >= 4294967295
                phase = 5;
                errorCode = 7;
            else
                phase = 1;
            end
        end
    end
end
lastArm = arm;
if saved(8) ~= 0
    recordId = 1;
    repetitionId = trial;
    expected = 200;
else
    row = min(trial, size(schedule, 1));
    recordId = schedule(row, 1);
    repetitionId = schedule(row, 2);
    expected = size(schedule, 1);
end
if phase == 0
    recordId = 1;
    repetitionId = 0;
end
inputs = zeros(3169, 1);
inputs(1:1189) = data(1:1189, recordId);
inputs(1190) = double(phase == 1);
inputs(1191:3166) = data(1190:3165, recordId);
inputs(3166) = savedCap; % Runtime cap overrides the frozen cap-5 payload.
inputs(3167) = double(phase == 2);
inputs(3168) = activeId;
inputs(3169) = trial - 1;
execute = double((phase == 1 && settling == 0) || phase == 2);
done = double(phase == 4);
fault = double(phase == 5);
meta = [saved(3); saved(4); repetitionId; activeId; recordId; savedCap; ...
    phase; double(arm); double(phase >= 1 && phase <= 3); errorCode; ...
    saved(5); saved(6); saved(4); saved(8); expected; completed; recordId];
end
