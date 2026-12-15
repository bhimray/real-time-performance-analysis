
%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S4", "F1", "analysis");
previewFile = fullfile(analysisRoot, "preview_recordings.csv");

sourceModes = ["warm", "cold"]; % Use "warm" or "cold" to inspect one group.
sampleIndices = []; % Empty: inspect every saved selected sample.

%% Inspect recorded selections
preview = readtable( ...
    previewFile, ...
    Delimiter=",", ...
    ReadVariableNames=true, ...
    VariableNamingRule="preserve", ...
    TextType="string");

assert(all(ismember(["Recording","ReadableFile","Mode"], ...
    string(preview.Properties.VariableNames))), ...
    'ecu:s4:PreviewColumns', 'Expected Recording, ReadableFile and Mode in the preview CSV.');

preview = preview(ismember(preview.Mode, sourceModes), :);

for recordingIndex = 1:height(preview)
    recordingFolder = fullfile(analysisRoot, preview.Recording(recordingIndex));
    selection = ecu.s3b.preparation.loadStudySelection(recordingFolder);

    ids = sampleIndices;
    if isempty(ids)
        ids = selection.Samples.RecordIndex;
    end

    disp(selection.Samples)

    for sampleIndex = reshape(ids, 1, [])
        sample = ecu.s3b.sample_analysis.loadSample(recordingFolder, sampleIndex);
        ecu.s3b.sample_analysis.plotSample(sample);
    end
end