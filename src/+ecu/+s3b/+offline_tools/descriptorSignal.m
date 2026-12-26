function signal = descriptorSignal(readable, identity, queryTimes)
%DESCRIPTORSIGNAL Read an explicit native channel, optionally holding past values.
arguments
    readable (1,1) struct
    identity (1,1) struct
    queryTimes double = []
end
signal = struct( ...
    'Available', ...
    false, ...
    'Time_s', ...
    queryTimes(:), ...
    'Values', ...
    NaN(numel(queryTimes),1), ...
    'SampleTime_s', ...
    NaN(numel(queryTimes),1), ...
    'Reason', ...
    "Channel identity is not configured.");
signal.XIndex = NaN;
signal.Device = "";
d = readable.channelDictionary; % from raw data
if isfield(identity,'SignalName') && strlength(identity.SignalName) > 0
    match = string(d.SignalName) == identity.SignalName;
elseif isfield(identity,'Name') && strlength(identity.Name) > 0
    match = string(d.OriginalName) == identity.Name;
else
    return
end
if isfield(identity,'PathSuffix') && strlength(identity.PathSuffix) > 0
    match = match & endsWith(string(d.OriginalPath),identity.PathSuffix);
end
row = find(match); % find the matching variables
if ~isscalar(row) % it has to be only one
    signal.Reason = "Configured channel is missing or ambiguous.";
    return
end
signal.XIndex = double(d.XIndex(row));
if ismember('Device',d.Properties.VariableNames)
    signal.Device = string(d.Device(row)); % get corresponding device names
end
time = double(readable.metadata.TimeBases(d.XIndex(row)).Data(:));
values = double(readable.signals.(string(d.Timetable(row))).(string(d.SignalName(row))));
values = values(:);
if isempty(time) || numel(time) ~= numel(values) || any(~isfinite(time)) || any(diff(time) <= 0)
    signal.Reason = "Configured channel has invalid native clock or sample dimensions.";
    return
end
signal.Available = true;
signal.Reason = "";
if isempty(queryTimes)
    signal.Time_s = time;
    signal.SampleTime_s = time;
    signal.Values = values;
else
    positions = NaN(numel(queryTimes),1);
    if isscalar(time)
        positions(queryTimes(:) >= time) = 1;
    else
        positions = interp1( ...
            time, ...
            (1:numel(time)).', ...
            queryTimes(:), ...
            'previous', ...
            NaN);
        positions(queryTimes(:) >= time(end)) = numel(time);
    end
    valid = isfinite(positions);
    signal.Values(valid) = values(positions(valid));
    signal.SampleTime_s(valid) = time(positions(valid));
end
end
