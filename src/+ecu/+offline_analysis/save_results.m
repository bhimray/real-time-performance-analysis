function folder = save_results(results, parent)
%SAVE_RESULTS Save a new replay export without replacing previous results.
[sourceFolder, sourceName] = fileparts(string(results.Source));
if sourceName == "record_readable"
    [~, sourceName] = fileparts(sourceFolder);
    sourceName = regexprep(sourceName, '_readable(?:_.*)?$', '');
end
identifier = string(datetime('now','Format','yyyyMMdd_HHmmssSSS')) + "_" + string(java.util.UUID.randomUUID());
folder = fullfile(parent, "offline_" + string(matlab.lang.makeValidName(char(sourceName))), identifier);
if ~isfolder(folder), mkdir(folder); end
results.OutputDirectory=folder;
save(fullfile(folder,'offline_results.mat'),'results','-v7.3');
writetable(results.Summary,fullfile(folder,'summary.csv'));
end
