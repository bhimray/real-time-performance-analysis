function value = commandedLeadAcceleration(metadata, timeFromRunning_s, measuredSpeed_mps)
%COMMANDEDLEADACCELERATION Commanded acceleration in the known braking phase.
% This is scenario metadata, not an estimate of measured plant acceleration.
arguments
    metadata (1,1) struct
    timeFromRunning_s double
    measuredSpeed_mps double = []
end
value = NaN(size(timeFromRunning_s));
if ~isfield(metadata,'Available') || ~metadata.Available
    return
end
if ~isempty(measuredSpeed_mps)
    % Acquired wall time can drift from ASM maneuver progression under overruns.
    % The verified profile has only initial-speed, constant-braking and stopped
    % phases. Use observed speed to identify its interior, without differentiating.
    if ~isfield(metadata,'InitialLeadSpeed_mps') || ...
            ~isequal(size(measuredSpeed_mps),size(timeFromRunning_s))
        return
    end
    initial = metadata.InitialLeadSpeed_mps;
    tolerance = 1e-10*max(1,abs(initial));
    finite = isfinite(measuredSpeed_mps) & isfinite(timeFromRunning_s);
    stopped = finite & abs(measuredSpeed_mps) <= tolerance;
    braking = finite & measuredSpeed_mps > tolerance & measuredSpeed_mps < initial-tolerance & ...
        timeFromRunning_s >= metadata.BrakingStart_s;
    before = finite & abs(measuredSpeed_mps-initial) <= tolerance & ...
        timeFromRunning_s < metadata.BrakingStart_s;
    value(stopped | before) = 0;
    value(braking) = metadata.LeadAcceleration_mps2;
    return
end
known = isfinite(timeFromRunning_s);
value(known) = 0;
active = known & timeFromRunning_s >= metadata.BrakingStart_s & ...
    timeFromRunning_s < metadata.BrakingEnd_s;
value(active) = metadata.LeadAcceleration_mps2;
end
