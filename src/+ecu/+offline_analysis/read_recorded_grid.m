function [values, time] = read_recorded_grid(record, base, rows, columns, options)
%READ_RECORDED_GRID Read a complete, ordered assemble_problem input array.
arguments
    record (1,1) struct
    base (1,1) string
    rows (1,1) double {mustBeInteger,mustBePositive}
    columns (1,1) double {mustBeInteger,mustBePositive}
    options.PathSuffix (1,1) string = "/assemble_problem"
    options.IndexStyle (1,1) string {mustBeMember(options.IndexStyle,["flat","matrix"])} = "flat"
end

dictionary = record.channelDictionary;
selection = find(startsWith(string(dictionary.OriginalName),base+"[") & ...
    endsWith(string(dictionary.OriginalPath),options.PathSuffix));
requested = base+"["+string((0:rows*columns-1).')+"]";
if options.IndexStyle=="matrix"
    [rowIndex,columnIndex]=ndgrid(0:rows-1,0:columns-1);
    requested=base+"["+string(rowIndex(:))+"]["+string(columnIndex(:))+"]";
end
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
