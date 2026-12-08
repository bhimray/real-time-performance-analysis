function folder = save_results(results, parent)
%SAVE_RESULTS Replace the previous replay export for this recording.
[sourceFolder, sourceName] = fileparts(string(results.Source));
if sourceName == "record_readable"
    [~, sourceName] = fileparts(sourceFolder);
    sourceName = regexprep(sourceName, '_readable(?:_.*)?$', '');
end
folder = fullfile(parent, "offline_" + string(matlab.lang.makeValidName(char(sourceName))));
if ~isfolder(folder), mkdir(folder); end
results.OutputDirectory=folder;
save(fullfile(folder,'offline_results.mat'),'results','-v7.3');
writetable(results.Summary,fullfile(folder,'summary.csv'));
end
