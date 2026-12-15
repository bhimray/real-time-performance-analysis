function [valid, reason] = validateRunTrace(trace)
%VALIDATERUNTRACE Check optional saved effort/activity evidence before plotting.
% Accept one scalar struct or table with matching finite native-time rows.
valid = false;
reason = "No saved run trace available.";
if isempty(trace)
    return
end
required = {'Time_s','Iterations','ActivityState'};
reason = "Invalid run trace: expected Time_s, Iterations and ActivityState.";
if istable(trace)
    hasFields = all(ismember(required,trace.Properties.VariableNames));
elseif isstruct(trace) && isscalar(trace)
    hasFields = all(isfield(trace,required));
else
    return
end
if ~hasFields
    return
end
time = trace.Time_s;
iterations = trace.Iterations;
activity = trace.ActivityState;
reason = "Invalid run trace: time, iteration and activity rows must match and be finite.";
if ~isnumeric(time) || ~isreal(time) || ~isvector(time) || ...
        ~isnumeric(iterations) || ~isreal(iterations) || ~isvector(iterations) || ...
        ~(isnumeric(activity) || islogical(activity)) || ~isreal(activity) || ...
        ~ismatrix(activity) || isempty(activity) || ...
        numel(time) ~= numel(iterations) || size(activity,1) ~= numel(time)
    return
end
if any(~isfinite(time(:))) || any(~isfinite(iterations(:))) || ...
        any(~isfinite(activity(:))) || any(diff(time(:)) <= 0)
    return
end
valid = true;
reason = "";
end
