%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
datasetFile = fullfile(dataRoot, "dataset", "dataset_v1.mat");
dataset = ecu.s4.processing.loadDataset(datasetFile);
outputFolder = fullfile(dataRoot, "state_dependence");

%% Fit A16 models, save results and display presentation-ready tables
% Summaries reuse the completed scores/intervals; they do not repeat fitting.
result = ecu.s4.processing.analyzeStateDependence(dataset, ...
    OutputFolder=outputFolder, DisplaySummary=true);
