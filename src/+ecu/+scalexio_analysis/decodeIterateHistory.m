function history = decodeIterateHistory(record, outputs)
%DECODEITERATEHISTORY Decode optional appended full SQP telemetry, Out27:Out33.
% Current direct contract: five states, N40, cap200, no algebraic states.
history = struct('Available', false, ...
    'Note', "Full SQP iterate ports were not recorded.");
dictionary = record.channelDictionary;
mask = endsWith(string(dictionary.OriginalPath), "/acados_solver/S-Function");
names = string(dictionary.OriginalName(mask));
ports = 27:33;
present = false(size(ports));
for index = 1:numel(ports)
    base = "Out" + ports(index);
    present(index) = any(names == base | startsWith(names, base + "["));
end
if ~any(present)
    return
end
assert(all(present), 'ecu:RecordingIteratePorts', ...
    'Full iterate telemetry requires all appended ports Out27:Out33.');
fields = ["x", "u", "pi", "lam", "sl", "su"];
widths = [205, 120, 200, 1050, 200, 200];
capacity = 201;
history.Time_s = outputs.Time_s;
for index = 1:numel(fields)
    [values, time] = ecu.scalexio_analysis.readRecordedArray( ...
        record, ...
        "Out" + ports(index), ...
        "/acados_solver/S-Function", ...
        [widths(index)*capacity, 1]);
    assert(isequal(time, outputs.Time_s), ...
        'ecu:RecordingArrayClocks', 'Full iterate output clocks differ.');
    history.(fields(index)) = reshape(values, widths(index), capacity, []);
end
[lengths, time] = ecu.scalexio_analysis.readRecordedArray( ...
    record, ...
    "Out33", ...
    "/acados_solver/S-Function", ...
    [1, 1]);
assert(isequal(time, outputs.Time_s), ...
    'ecu:RecordingArrayClocks', 'Full iterate length clock differs.');
assert(all(isfinite(lengths) & lengths == fix(lengths) & ...
    lengths >= 0 & lengths <= capacity), ...
    'ecu:RecordingIterateLength', 'Invalid full iterate lengths.');
valid = outputs.resultValid == 1;
expected = outputs.sqp_iter + 1;
failedQp = outputs.status == 4 & expected > 1;
expected(failedQp) = expected(failedQp) - 1;
assert(all(lengths(valid) == expected(valid)) && all(lengths(~valid) == 0), ...
    'ecu:RecordingIterateLength', 'Full iterate length differs from produced SQP iterates.');
history.Length = lengths(:);
history.IterationIndex = 0:capacity-1;
history.Available = true;
history.Note = "Genuine per-SQP x/u/pi/lam/sl/su; iteration zero included; status-4 non-produced tail excluded. Unused entries are invalid.";
end
