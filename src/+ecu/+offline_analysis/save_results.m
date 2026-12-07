function folder = save_results(results, parent, options)
    %SAVE_RESULTS Save a new replay export replacing derived results for the same recording.
    arguments
        results (1,1) struct
        parent (1,1) string
        options.RecordingName (1,1) string = ""
    end
    assert(isfield(results,'Source') && isfield(results,'Summary'), ...
        'ecu:ResultContract','Results must contain Source and Summary.');
    assert((ischar(results.Source) || isstring(results.Source)) && ...
        isscalar(string(results.Source)) && strlength(string(results.Source)) > 0 && ...
        istable(results.Summary), 'ecu:ResultContract', ...
        'Source must be a scalar file path and Summary must be a table.');
    [sourceFolder, sourceName] = fileparts(string(results.Source));
    if sourceName == "record_readable"
        [~, sourceName] = fileparts(sourceFolder);
        sourceName = regexprep(sourceName, '_readable(?:_.*)?$', '');
    end
    if strlength(options.RecordingName) > 0
        sourceName = options.RecordingName;
    end
    folder = ecu.io.namedDirectory(string(parent), "offline_" + string(sourceName), Inputs=string(results.Source));
    results.OutputDirectory=folder;
    save(fullfile(folder,'offline_results.mat'),'results','-v7.3');
    writetable(results.Summary,fullfile(folder,'summary.csv'));
end
