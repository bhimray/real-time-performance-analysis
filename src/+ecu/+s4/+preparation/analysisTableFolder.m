function folder = analysisTableFolder(analysisRoot, recordings)
%ANALYSISTABLEFOLDER Resolve the existing recording/campaign export convention.
% Read-only path validation; never creates folders or changes recording names.
arguments
    analysisRoot (1,1) string
    recordings string
end
names = sort(unique(recordings(:)));

assert(~isempty(names) && all(~ismissing(names)) && ...
    all(strlength(names) > 0), ...
    'ecu:s4:AssemblyRecordings', 'Supply explicit recording names for table exports.');

for name = names.'

    assert(~isempty(regexp(name,'^[A-Za-z0-9][A-Za-z0-9_-]*$','once')), ...
        'ecu:s4:AssemblyRecordings', 'Recording names must be simple identifiers.');

end
root = fullfile(ecu.io.dataRoot(),'S4','F1','analysis');
root = string(java.io.File(char(root)).getCanonicalPath());
target = string(java.io.File(char(analysisRoot)).getCanonicalPath());

assert(strcmp(target,root) || (ispc && strcmpi(target,root)) || ...
    startsWith(target,root+filesep,IgnoreCase=ispc), ...
    'ecu:s4:AssemblyTableRoot', 'Combined table exports must remain under S4/F1/analysis.');

campaign = names(1);
if numel(names) > 1
    campaign = names(1)+"_to_"+names(end)+"_"+numel(names)+"_recordings";
end
folder = fullfile(target,campaign,'run_write_tables');
end
