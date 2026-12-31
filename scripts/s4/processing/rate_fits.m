%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
datasetFile = fullfile(dataRoot, "dataset", "dataset_v1.mat");
dataset = ecu.s4.processing.loadDataset(datasetFile);
outputFolder = fullfile(dataRoot, "rate_fits");

%% Fit warm-history tails and display the presentation summaries
% Saves per-record fits plus availability, metric percentiles and exclusion tables.
result = ecu.s4.processing.rateFits(dataset, ...
    OutputFolder=outputFolder, DisplaySummary=true);
