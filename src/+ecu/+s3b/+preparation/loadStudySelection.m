function selection = loadStudySelection(recordingFolder, options)
%LOADSTUDYSELECTION Load persisted frozen records;
arguments
    recordingFolder (1,1) string
    options.Config (1,1) struct = struct()
    options.SampleIndices double = []
end
[~,name] = fileparts(recordingFolder);
%select the file corresponding to the folder
file = fullfile(recordingFolder,'selection',name + "_selected_records.mat");
assert( ...
    isfile(file), ...
    'ecu:s3b:SelectionMissing', ...
    'Run run_prepare_selected_records first: %s', ...
    file);
saved = load(file,'selection');
assert(isfield(saved,'selection'),'ecu:s3b:SelectionFile','Missing selection variable.');
selection = saved.selection;
assert(isequal([selection.Records.Index].',selection.Samples.RecordIndex), ...
    'ecu:s3b:SelectionIdentity','Saved records and sample identities differ.');
if ~isempty(fieldnames(options.Config))
    assert(isequaln(selection.Config,options.Config),'ecu:s3b:SelectionConfig', ...
        'Study configuration differs from saved selected-record configuration.');
end
source = dir(selection.SourceFile);
% checking the source file date and modified date, if they doesn't match
% means source data has changed and need to take an action.
assert(isscalar(source) && source.bytes == selection.SourceBytes && ...
    source.datenum == selection.SourceModified, 'ecu:s3b:SelectionStale', ...
    'Readable source changed or disappeared; prepare the selection again.');
if ~isempty(options.SampleIndices)
    assert(all(ismember(options.SampleIndices,selection.Samples.RecordIndex)), ...
        'ecu:s3b:SelectionSubset','Requested source indices are not in the saved selection.');
    [~,rows] = ismember(options.SampleIndices,selection.Samples.RecordIndex);
    selection.Records = selection.Records(rows);
    selection.Samples = selection.Samples(rows,:);
end
assert(~isempty(selection.Records),'ecu:s3b:SelectionEmpty','Saved selection contains no eligible records.');
end
