%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");

%% Read saved labels
labelsSummary = ecu.summary.summarizeLabels(analysisRoot);

disp(labelsSummary)
