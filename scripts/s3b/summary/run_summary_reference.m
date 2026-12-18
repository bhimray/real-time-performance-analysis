%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");

%% Read saved MIRROR and PROJECT results
referenceSummary = ecu.summary.summarizeReference(analysisRoot);

disp(referenceSummary)
