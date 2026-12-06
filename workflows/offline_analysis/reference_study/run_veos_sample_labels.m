function summary = run_veos_sample_labels(studyFolder, outputFolder, options)
    %RUN_VEOS_SAMPLE_LABELS Reproduce labels for every selected saved recording.
    arguments
        studyFolder (1,1) string
        outputFolder (1,1) string
        options.RecordingPattern (1,1) string = "rec1_*"
        options.ReferenceFile (1,1) string = "reference_mirror.mat"
    end
    files = dir(fullfile(studyFolder, options.RecordingPattern, options.ReferenceFile));
    assert(~isempty(files), 'ecu:NoReferences', 'No saved references under %s.', studyFolder);
    summary = table(strings(numel(files),1), strings(numel(files),1), strings(numel(files),1), ...
        'VariableNames', {'ReferenceFile','OutputFile','Error'});
    summary.Solves = zeros(numel(files),1);
    summary.Labeled = zeros(numel(files),1);
    summary.ProcessingErrors = zeros(numel(files),1);
    for k = 1:numel(files)
        referenceFile = string(fullfile(files(k).folder, files(k).name));
        [~, name] = fileparts(files(k).folder);
        summary.ReferenceFile(k) = referenceFile;
        try
            [outputFile, labelSummary] = ecu.offline_analysis.labelVeosRecording( ...
                referenceFile, fullfile(outputFolder, name));
            summary.OutputFile(k) = outputFile;
            summary.Solves(k) = height(labelSummary);
            summary.Labeled(k) = nnz(labelSummary.LabelRows > 0);
            summary.ProcessingErrors(k) = nnz(labelSummary.Error ~= "");
        catch exception
            summary.Error(k) = string(exception.message);
        end
    end
end
