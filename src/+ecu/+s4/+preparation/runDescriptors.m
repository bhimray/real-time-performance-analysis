function summary = runDescriptors(prepared, options)
%RUNDESCRIPTORS Describe every prepared recording, with explicit subset and reuse.
arguments
    prepared (1,1) struct
    options.OutputFolder (1,1) string
    options.SceneMetadataFile (1,1) string
    options.SignalMap (1,1) struct = ecu.s3b.offline_tools.descriptorSignalMap()
    options.Recordings (:,1) string = strings(0,1)
    options.Recompute (1,1) logical = false
end
count = height(prepared.Manifest);
assert(numel(prepared.Selections) == count && numel(prepared.Issues) == count && ...
    isfield(prepared, 'PreparedHash'), 'ecu:s4:DescriptorPreparation', ...
    'Load prepared_dataset.mat using ecu.s4.support.readArtifact.');
chosen = true(count,1);
if ~isempty(options.Recordings)
    assert(all(ismember(options.Recordings, string(prepared.Manifest.Recording))), ...
        'ecu:s4:DescriptorFilter', 'A requested recording is absent from the prepared manifest.');
    chosen = ismember(string(prepared.Manifest.Recording), options.Recordings);
end
indices = find(chosen);
summary = table(string(prepared.Manifest.Recording(indices)), ...
    string(prepared.Manifest.Split(indices)), repmat("pending",numel(indices),1), ...
    zeros(numel(indices),1), zeros(numel(indices),1), zeros(numel(indices),1), ...
    zeros(numel(indices),1), strings(numel(indices),1), strings(numel(indices),1), ...
    VariableNames={'Recording','Split','Status','Samples','DS0Complete', ...
    'DS1Complete','DS2Complete','OutputFile','Error'});
for row = 1:numel(indices)
    index = indices(row);
    ecu.s3b.support.reportProgress("S4 descriptors", row-1, numel(indices), ...
        Message=summary.Recording(row));
    try
        assert(strlength(string(prepared.Issues(index))) == 0 && ...
            ~isempty(prepared.Selections{index}), 'ecu:s4:DescriptorPreparation', ...
            'Recording preparation is blocked: %s', prepared.Issues(index));
        selection = prepared.Selections{index};
        % Fingerprints include the prepared snapshot, readable data, metadata and code.
        identity = ecu.s4.preparation.descriptorIdentity( ...
            selection, prepared.PreparedHash, options.SignalMap, options.SceneMetadataFile);
        folder = "";
        file = "";
        if strlength(options.OutputFolder) > 0
            folder = fullfile(options.OutputFolder, selection.Recording);
            file = fullfile(folder, 'descriptors.mat');
        end
        if isfile(file) && ~options.Recompute
            % Existing results are reused only after their full identity matches.
            descriptor = ecu.s4.preparation.readDescriptors(file, identity);
            summary.Status(row) = "reused";
        else
            readable = load(ecu.s4.support.dataPath(selection.SourceFile), 'record');
            % Shared feature builders use prepared full history; no repeated import.
            descriptor = ecu.s4.preparation.buildDescriptors( ...
                selection, readable.record, options.SignalMap, ...
                SceneMetadataFile=options.SceneMetadataFile);
            descriptor.Identity = identity;
            % Publish one recording artifact after all calculations finish successfully.
            ecu.s4.support.saveArtifact(folder, "descriptors", descriptor);
            summary.Status(row) = "saved";
            if strlength(file) == 0
                summary.Status(row) = "computed";
            end
            clear readable
        end
        availability = descriptor.Availability;
        summary.Samples(row) = height(descriptor.Table);
        summary{row,5:7} = [nnz(availability.DS0Complete), ...
            nnz(availability.DS1Complete), nnz(availability.DS2Complete)];
        summary.OutputFile(row) = ecu.s4.support.dataPath(file, Relative=true);
    catch exception
        summary.Status(row) = "blocked";
        summary.Error(row) = string(exception.identifier) + ": " + string(exception.message);
        fprintf(2, '[%s] %s\n', summary.Recording(row), summary.Error(row));
    end
end
% The summary always retains requested recordings, including blocked preparation.
ecu.s4.support.saveArtifact(options.OutputFolder, "descriptor_progress", ...
    struct('Summary', summary));
ecu.s3b.support.reportProgress("S4 descriptors",numel(indices),numel(indices));
end
