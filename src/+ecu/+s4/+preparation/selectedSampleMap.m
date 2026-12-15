function map = selectedSampleMap(selection, readable)
%SELECTEDSAMPLEMAP Reuse verified direct job mapping for saved selected samples.
% Preserve native source rows; k is resultJobTick, never a selected-row ordinal.
arguments
    selection (1,1) struct
    readable (1,1) struct
end

assert(~isfield(readable,'selection') && isfield(readable,'solverOutputs'), ...
    'ecu:s4:AssemblySource', 'Use the full original readable source, not a truncated view.');

time = readable.solverOutputs.Time_s(:);
mappingRecords = struct( ...
    'Index', ...
    num2cell((1:numel(time)).'), ...
    'Time_s', ...
    num2cell(time));
native = ecu.s4.preparation.directSampleMap(readable,mappingRecords);
[present,rows] = ismember([selection.Records.Index].',native.RecordIndex);

assert(all(present), 'ecu:s4:AssemblyMap', ...
    'Every selected source row must identify a genuine returned Running job.');

map = native(rows,:);

assert(isequal(map.NativeTime_s,[selection.Records.Time_s].') && ...
    numel(unique(map.k)) == height(map), 'ecu:s4:AssemblyMap', ...
    'Native times or job identities differ from the saved selected problems.');
end
