function [values, time] = readRecordedArray(record, base, pathSuffix, arraySize)
%READRECORDEDARRAY Read a labelled source array in column-major index order.
% arraySize describes recorded [rows columns], not a guessed output reshape.
% values is [prod(arraySize) native samples]; time retains the original clock.
arguments
    record (1,1) struct
    base (1,1) string
    pathSuffix (1,1) string
    arraySize (1,2) double {mustBeInteger,mustBePositive}
end
dictionary = record.channelDictionary;
selection = find(endsWith(string(dictionary.OriginalPath), pathSuffix) & ...
    (string(dictionary.OriginalName) == base | ...
    startsWith(string(dictionary.OriginalName), base+"[")));
[row, column] = ndgrid(0:arraySize(1)-1, 0:arraySize(2)-1);
requested = base+"["+row(:)+"]";
if arraySize(2) > 1
    requested = requested+"["+column(:)+"]";
elseif prod(arraySize) == 1
    requested = base;
end
[found, order] = ismember(requested, string(dictionary.OriginalName(selection)));

assert( ...
    all(found) && numel(selection) == numel(requested), ...
    'ecu:RecordingGrid', ...
    'Incomplete or ambiguous %s array at %s.', ...
    base, ...
    pathSuffix);

entries = selection(order);
clocks = unique(dictionary.XIndex(entries));
tags = unique(string(dictionary.Timetable(entries)));

assert(isscalar(clocks) && isscalar(tags), ...
    'ecu:RecordingArrayClocks', 'Recorded array spans multiple native clocks.');

native = record.signals.(tags);
values = double(native{:,cellstr(dictionary.SignalName(entries))}).';
time = double(record.metadata.TimeBases(clocks).Data(:));
end
