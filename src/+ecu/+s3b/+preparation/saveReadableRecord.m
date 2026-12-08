function outputFile = saveReadableRecord(record, outputRoot)
    %SAVEREADABLERECORD Write only this recording's derived readable MAT.
    root=string(java.io.File(char(fullfile(ecu.io.dataRoot(),'S3b','analysis'))).getCanonicalPath());
    target=string(java.io.File(char(outputRoot)).getCanonicalPath());

    assert(target==root || startsWith(target,root+filesep,IgnoreCase=ispc), ...
        'ecu:s3b:OutputRoot','Readable output must stay under dataRoot/S3b/analysis.');
    assert(~isfield(record,'selection'),'ecu:s3b:SelectedOutput', ...
        'Save the complete prepared record, not a selected analysis view.');

    [~,name]=fileparts(record.sourceFile);

    assert(strlength(string(name))>0 && ~isempty(regexp(name,'^[A-Za-z0-9][A-Za-z0-9_-]*$','once')), ...
        'ecu:s3b:RecordingName','A source recording name is required.');

    folder=fullfile(target,name,'preparation');
    outputFile=fullfile(folder,string(name)+"_readable.mat");
    resolved=string(java.io.File(char(outputFile)).getCanonicalPath());

    assert(startsWith(resolved,root+filesep,IgnoreCase=ispc), ...
        'ecu:s3b:OutputRoot','Readable output resolves outside the central analysis root.');

    if ~isfolder(folder), mkdir(folder); end
    record.outputFile=outputFile;
    save(outputFile,'record','-v7.3');
end
