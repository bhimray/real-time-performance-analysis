function [inputs,done,fault,execute,meta] = sustainedReplayDriver( ...
    data,t,controls,ack,valid,resultId,iterations,status,cap)
%SUSTAINEDREPLAYDRIVER Validate the last hit and launch this hit synchronously.
% Controls: arm, abort, run ID, pilot, idle seconds, warm-up seconds, timed seconds.
% Phase: 0 ready, 1 idle, 2 warm-up, 3 measured, 4 done, 5 fault.

persistent phase saved lastArm start phaseStart launched accepted index reason lastTime
if isempty(phase)
    phase = 0;
    saved = zeros(7,1);
    lastArm = false;
    start = t;
    phaseStart = t;
    launched = 0;
    accepted = 0;
    index = 0;
    reason = 0;
    lastTime = t;
end
arm = controls(1) == 1;
if phase >= 1 && phase <= 3
    if controls(2) ~= 0
        reason = 6;
    elseif cap ~= 10 || any(controls(3:7) ~= saved(3:7)) || ...
            ~isfinite(t) || t <= lastTime
        reason = 7;
    elseif launched > accepted
        if ack ~= 1 || valid ~= 1 || ~any(status == [0;2;3;7])
            reason = 2;
        elseif resultId ~= launched
            reason = 3;
        elseif iterations ~= 10
            reason = 4;
        else
            accepted = accepted + 1;
        end
    end
elseif arm && ~lastArm
    saved = controls;
    start = t;
    phaseStart = t;
    launched = 0;
    accepted = 0;
    index = 0;
    reason = 0;
    phase = 1;
    pilot = saved(4) == 1;
    if ~all(isfinite(saved)) || ~isfinite(t) || cap ~= 10 || saved(2) ~= 0 || ...
            saved(3) < 1 || saved(3) ~= floor(saved(3)) || ...
            (~pilot && (saved(4) ~= 0 || any(saved(5:7) ~= [60;60;1500]))) || ...
            saved(5) < 0 || saved(6) <= 0 || saved(7) < 0
        reason = 7;
    end
end
lastArm = arm;
lastTime = t;
if reason ~= 0
    phase = 5;
elseif phase == 1 && t >= start + saved(5)
    phase = 2;
    phaseStart = t;
elseif phase == 2 && t >= phaseStart + saved(6)
    phase = 3;
    phaseStart = t;
    index = 0;
    if saved(4) == 1 && saved(7) == 0
        phase = 4;
    end
elseif phase == 3 && t >= phaseStart + saved(7)
    phase = 4;
end
execute = double(phase == 2 || phase == 3);
inputs = zeros(3169,1);
record = 0;
cycle = 0;
if execute ~= 0
    record = mod(index,10) + 1;
    cycle = floor(index/10) + 1;
    launched = launched + 1;
    index = index + 1;
    inputs(1:1189) = data(1:1189,record);
    inputs(1190) = 1;
    inputs(1191:3165) = data(1190:3164,record);
    inputs(3166:3169) = [10;1;launched;launched-1];
end
done = double(phase == 4);
fault = double(phase == 5);
meta = [saved(3);saved(4);cycle;launched;record;10;phase;double(arm); ...
    double(phase >= 1 && phase <= 3);reason;t-start;t-phaseStart;execute; ...
    double(phase == 2);launched;accepted;record];
end
