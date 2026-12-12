function summary = prepareAcquisitions(acquisitionRoot, options)
%PREPAREACQUISITIONS Reuse readable preparation on genuine ControlDesk MAT exports.
% Native MF4 is retained; this does not invent an MDF-to-ControlDesk MAT converter.
arguments
    acquisitionRoot (1,1) string
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","dataset","readable")
    options.ControllerDevice (1,1) string = "Platform_3"
end
files = dir(fullfile( ...
    acquisitionRoot, ...
    'recordings', ...
    '*', ...
    'attempt_*', ...
    'run_manifest.json'));

assert(~isempty(files), 'ecu:automation:Acquisitions', 'No acquisition run manifests found.');

summary = table( ...
    strings(numel(files),1), ...
    zeros(numel(files),1), ...
    strings(numel(files),1), ...
    strings(numel(files),1), ...
    strings(numel(files),1), ...
    strings(numel(files),1), ...
    VariableNames={'Recording','Instance','Split','ReadableFile','Status','Reason'});
for row = 1:numel(files)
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
    catch exception
        summary.Status(row) = "preparation_failed";
        summary.Reason(row) = string(exception.identifier)+": "+string(exception.message);
    end
end
end
