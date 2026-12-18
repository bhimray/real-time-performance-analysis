%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");

%% Read saved results
capSummary = ecu.summary.summarizeCapStudy(analysisRoot);

disp(capSummary)
