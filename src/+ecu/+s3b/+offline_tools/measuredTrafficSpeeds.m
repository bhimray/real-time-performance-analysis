function evidence = measuredTrafficSpeeds(readable, record, config)
%MEASUREDTRAFFICSPEEDS Associate measured speeds with the recorded frozen actors.
% Direct ASM uses two active slots in ascending order; its first parameter node
% is one Ts ahead. Geometry validation uses tolerance, never timestamp rounding.
evidence = struct( ...
    'Values', ...
    [NaN NaN], ...
    'Slots', ...
    [NaN NaN], ...
    'Offset_s', ...
    NaN, ...
    'Source', ...
    "unavailable", ...
    'Reason', ...
    "Recorded traffic is unavailable.");
if ~isfield(readable,'traffic') || ~readable.traffic.Available
    return
end
traffic = readable.traffic;
direct = isfield(readable,'horizon') && isfield(readable.horizon,'OutputSource') && ...
    string(readable.horizon.OutputSource) == "direct_sfunction";
row = find(traffic.Time_s == record.Time_s);
if ~direct
    row = find(traffic.Time_s <= record.Time_s,1,'last');
end
if ~isscalar(row)
    evidence.Reason = "Traffic lacks a unique native sample at the frozen launch time.";
    return
end
layout = ecu.control.parameter_layout();
actorRows = {layout.obstacle1,layout.obstacle2};
slots = find(traffic.Active(row,:));
if direct && numel(slots) ~= 2
    evidence.Reason = "The recorded direct ASM convention requires exactly two active slots.";
    return
end
offset = 0;
if direct
    offset = config.Ts;
end
for actor = 1:2
    geometry = record.P(actorRows{actor},1);
    candidates = slots;
    if direct
        candidates = slots(actor);
    end
    station = traffic.Station_m(row,candidates) + offset*traffic.Speed_mps(row,candidates);
    lateral = traffic.Offset_m(row,candidates);
    if direct
        tolerance = 1e-10*max(1,max(abs([station(:);geometry(1)])));
        matched = abs(station-geometry(1)) <= tolerance & ...
            abs(lateral-geometry(2)) <= 1e-10*max(1,abs(geometry(2)));
        if size(record.P,2) > 1
            increment = record.P(actorRows{actor}(1),2)-geometry(1);
            matched = matched & abs(increment-config.Ts*traffic.Speed_mps(row,candidates)) <= tolerance;
        end
    else
        matched = station == geometry(1) & lateral == geometry(2);
    end
    chosen = candidates(matched);
    if isscalar(chosen) && isfinite(traffic.Speed_mps(row,chosen))
        evidence.Values(actor) = traffic.Speed_mps(row,chosen);
        evidence.Slots(actor) = chosen;
    end
end
evidence.Offset_s = offset;
evidence.Source = "recorded traffic.Speed_mps; raw km/h divided by 3.6";
evidence.Reason = "";
if any(~isfinite(evidence.Values))
    evidence.Reason = "Recorded actor order/geometry does not verify against the frozen parameter prediction.";
end
end
