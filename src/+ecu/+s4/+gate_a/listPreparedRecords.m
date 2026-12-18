function candidates = listPreparedRecords(prepared)
%LISTPREPAREDRECORDS Carry frozen Gate A inputs directly, without trial files.
rows = cell(0, 1);
for selectionIndex = 1:numel(prepared.Selections)
    selection = prepared.Selections{selectionIndex};
    if isempty(selection)
        continue
    end
    for recordIndex = 1:numel(selection.Records)
        rows{end + 1, 1} = struct( ...
            'Instance', selection.Instance, ...
            'Split', string(selection.Split), ...
            'Recording', string(selection.Recording), ...
            'k', selection.SampleMap.k(recordIndex), ...
            'Record', {selection.Records(recordIndex)}, ...
            'Config', {selection.Config}); %#ok<AGROW>
    end
end
assert(~isempty(rows), 'ecu:s4:GateEmpty', 'No prepared records are available.');
candidates = struct2table(vertcat(rows{:}));
candidates.Record = cellfun(@(row) row.Record, rows, UniformOutput=false);
candidates.Config = cellfun(@(row) row.Config, rows, UniformOutput=false);
end
