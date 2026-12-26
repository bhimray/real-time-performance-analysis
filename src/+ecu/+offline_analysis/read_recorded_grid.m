function [values, time] = read_recorded_grid(record, base, rows, columns, options)
%READ_RECORDED_GRID Read a complete, ordered assemble_problem input array.
arguments
    record (1,1) struct
    base (1,1) string
    rows (1,1) double {mustBeInteger,mustBePositive} % number of states
    columns (1,1) double {mustBeInteger,mustBePositive} % number of horizon
    options.PathSuffix (1,1) string = "/assemble_problem"
    options.IndexStyle (1,1) string {mustBeMember(options.IndexStyle,["flat","matrix"])} = "flat"
end

dictionary = record.channelDictionary;
%% select variable that start with "base+[" from originalName field
%% and end with pathSuffix from originalPath (field)
% all possible matching rows
selection = find(startsWith(string(dictionary.OriginalName),base+"[") & ...
    endsWith(string(dictionary.OriginalPath),options.PathSuffix));
requested = base+"["+string((0:rows*columns-1).')+"]";
if options.IndexStyle=="matrix"
    [rowIndex,columnIndex]=ndgrid(0:rows-1,0:columns-1);
    requested=base+"["+string(rowIndex(:))+"]["+string(columnIndex(:))+"]";
end
%% find the position of requested name inside selected names
% i.e."solverInputs.u_init[row*col]"
%inside field "OriginalName"
[found, position] = ismember(requested,string(dictionary.OriginalName(selection)));
assert(all(found) && numel(selection)==numel(requested), ...
    'ecu:offline:MissingGrid','Missing or ambiguous recorded array: %s',base);
%% once position is found for that variable. Get all the entries 
% corresponding to that position
entries = selection(position);
clock = unique(dictionary.XIndex(entries));
%get the table name of signals: plant, controller (where data is stored)
tableName = unique(string(dictionary.Timetable(entries)));
assert(isscalar(clock) && isscalar(tableName),'Array spans multiple clocks.');
time = double(record.metadata.TimeBases(clock).Data(:));
%% get the recorded value from the signals field during simulation
signals = record.signals.(tableName);
values = reshape(signals{:,cellstr(dictionary.SignalName(entries))}.',rows,columns,[]);
end
