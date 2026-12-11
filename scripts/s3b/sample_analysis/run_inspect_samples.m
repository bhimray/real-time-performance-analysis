%% Inputs: original sample IDs, not selection row numbers
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");
recordingName = "rec1_048_cold";
sampleIndices = []; % Empty: every saved selected sample in this recording.

%% Load recorded selection only
recordingFolder = fullfile(analysisRoot, recordingName);
selection = ecu.s3b.preparation.loadStudySelection(recordingFolder);
if isempty(sampleIndices)
    sampleIndices = selection.Samples.RecordIndex;
end

%% One inspection figure per sample; no files saved and no solver calls
for sampleIndex = reshape(sampleIndices, 1, [])
    sample = ecu.s3b.sample_analysis.loadSample(recordingFolder, sampleIndex);
    ecu.s3b.sample_analysis.plotSample(sample);
end
