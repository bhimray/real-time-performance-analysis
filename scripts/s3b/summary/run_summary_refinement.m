%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");

%% Read saved results
refinementSummary = ecu.summary.summarizeRefinement(analysisRoot);

disp(refinementSummary)
