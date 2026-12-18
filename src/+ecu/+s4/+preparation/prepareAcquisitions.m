function summary = prepareAcquisitions(sourceFolder, options)
%PREPAREACQUISITIONS Reuse readable preparation on genuine ControlDesk MAT exports.
% SourceLayout selects acquisition manifests or recursive MeasurementData MAT files.
% Native MF4 is retained; this does not invent an MDF-to-ControlDesk MAT converter.
arguments
    sourceFolder (1,1) string
    options.SourceLayout (1,1) string {mustBeMember(options.SourceLayout,["acquisition","measurement_data"])} = "acquisition"
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","dataset","readable")
    options.ControllerDevice (1,1) string = "Platform_3"
end
if options.SourceLayout == "measurement_data"
    recordings = ecu.s4.preparation.findMeasurementRecordings(sourceFolder);
    fileCount = height(recordings);
else
    files = dir(fullfile( ...
        sourceFolder, ...
        'recordings', ...
        '*', ...
        'attempt_*', ...
        'run_manifest.json'));
    fileCount = numel(files);

    assert(fileCount > 0, 'ecu:automation:Acquisitions', ...
        'No acquisition run manifests found. Use SourceLayout="measurement_data" for raw MAT folders.');
end

summary = table( ...
    strings(fileCount,1), ...
    zeros(fileCount,1), ...
    strings(fileCount,1), ...
    strings(fileCount,1), ...
    strings(fileCount,1), ...
    strings(fileCount,1), ...
    VariableNames={'Recording','Instance','Split','ReadableFile','Status','Reason'});
for row = 1:fileCount
    ecu.s3b.support.reportProgress("S4 readable preparation", row-1, fileCount);
    if options.SourceLayout == "measurement_data"
        name = recordings.Recording(row);
        rawMatFile = recordings.RawMatFile(row);
        summary.Recording(row) = name;
        summary.Instance(row) = recordings.Instance(row);
        summary.Split(row) = recordings.Split(row);
    else
        folder = string(files(row).folder);
        manifest = jsondecode(fileread(fullfile(folder,'run_manifest.json')));
        summary.Recording(row) = string(manifest.recording);
        summary.Instance(row) = manifest.instance_id;
        summary.Split(row) = string(manifest.split);
        if string(manifest.phase) ~= "capture_complete"
            summary.Status(row) = "acquisition_incomplete";
            summary.Reason(row) = "Inspect retained native evidence before an explicit new attempt.";
            continue
        end
        [~,name] = fileparts(string(manifest.native_recording.path));
        rawMatFile = fullfile(folder,'raw',name+".mat");
        if ~isfile(rawMatFile)
            summary.Status(row) = "mat_export_pending";
            summary.Reason(row) = "Use the installed verified ControlDesk MAT export; an MF4 rename is not a conversion.";
            continue
        end
    end
    try
        record = ecu.s3b.preparation.prepareRecording( ...
            rawMatFile, ...
            RunningState=3, ...
            StoppingState=4, ...
            ControllerDevice=options.ControllerDevice);
        output = fullfile(options.OutputFolder,name);
        ecu.s4.support.ensureReadmeMap(output);
        readableFile = fullfile(output,name+"_readable.mat");
        save(readableFile,'record','-v7.3');
        summary.ReadableFile(row) = readableFile;
        summary.Status(row) = "readable_prepared";
        summary.Reason(row) = "Full preparation retained; S4 sample/feature/frozen-evidence validation remains separate.";
        if any(~record.preparation.Boundaries.StoppingExitObserved)
            summary.Reason(row) = summary.Reason(row)+ ...
                " Stopping exit was not observed; a complete stopping tail is not established.";
        end
    catch exception
        summary.Status(row) = "preparation_failed";
        summary.Reason(row) = string(exception.identifier)+": "+string(exception.message);
    end
end
ecu.s3b.support.reportProgress("S4 readable preparation", fileCount, fileCount);
if strlength(options.OutputFolder) > 0
    ecu.s4.support.ensureReadmeMap(options.OutputFolder);
    writetable(summary,fullfile(options.OutputFolder,"readable_preparation_summary.csv"));
end
end
