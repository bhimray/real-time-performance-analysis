function result = saveStudy(result, folder)
    %SAVESTUDY Save large numeric studies as MAT plus a small JSON manifest.
    % No output path means no files. publish enforces the central root/name guard.
    if strlength(folder) == 0
        return
    end
    manifest = result;
    manifest.Measurements = struct('Format', "MATLAB v7.3", ...
        'DataFile', result.CheckId + ".mat");
    manifest = ecu.s3b.support.publish(manifest, folder);
    result.OutputFile = fullfile(folder, result.CheckId + ".mat");
    result.OutputManifest = manifest.OutputFile;
    save(result.OutputFile, 'result', '-v7.3');
end
