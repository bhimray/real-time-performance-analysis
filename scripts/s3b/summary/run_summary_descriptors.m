%% Inputs
analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");

%% Read saved descriptors
 descriptorsSummary = ecu.summary.summarizeDescriptors(analysisRoot);

disp(descriptorsSummary)
