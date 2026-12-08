function [values, time] = read_recorded_grid(record, base, rows, columns)
%READ_RECORDED_GRID Read a complete, ordered assemble_problem input array.
dictionary = record.channelDictionary;
selection = find(startsWith(string(dictionary.OriginalName),base+"[") & ...
    endsWith(string(dictionary.OriginalPath),"/assemble_problem"));
requested = base+"["+string((0:rows*columns-1).')+"]";
[found, position] = ismember(requested,string(dictionary.OriginalName(selection)));
assert(all(found) && numel(selection)==numel(requested), ...
    'ecu:offline:MissingGrid','Missing or ambiguous recorded array: %s',base);
entries = selection(position);
clock = unique(dictionary.XIndex(entries));
tableName = unique(string(dictionary.Timetable(entries)));
assert(isscalar(clock) && isscalar(tableName),'Array spans multiple clocks.');
time = double(record.metadata.TimeBases(clock).Data(:));
signals = record.signals.(tableName);
values = reshape(signals{:,cellstr(dictionary.SignalName(entries))}.',rows,columns,[]);
end
