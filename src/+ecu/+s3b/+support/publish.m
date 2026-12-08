function result = publish(result, folder)
    %PUBLISH Save only an explicitly requested objective JSON in the central data tree.
    if strlength(folder) == 0
        return
    end
    assert(isscalar(result.CheckId) && ...
        ~isempty(regexp(result.CheckId, '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once')), ...
        'ecu:s3b:OutputName', 'Objective output names must be simple identifiers.');

    root = string(java.io.File(char(fullfile(ecu.io.dataRoot(), 'S3b', 'analysis'))).getCanonicalPath());
    target = string(java.io.File(char(folder)).getCanonicalPath());

    assert(startsWith(target, root + filesep, IgnoreCase=ispc), ...
        'ecu:s3b:OutputRoot', 'Choose a recording/campaign folder under dataRoot/S3b/analysis.');

    if ~isfolder(target)
        mkdir(target);
    end
    result.OutputFile = fullfile(target, result.CheckId + '.json');
    fid = fopen(result.OutputFile, 'w', 'n', 'UTF-8');

    assert(fid >= 0, 'ecu:s3b:OutputFile', 'Cannot open objective output.');

    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid, '%s\n', jsonencode(result, PrettyPrint=true));
end
