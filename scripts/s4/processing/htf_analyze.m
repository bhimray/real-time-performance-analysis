%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
datasetFile = fullfile(dataRoot, "dataset", "dataset_v1.mat");
dataset = ecu.s4.processing.loadDataset(datasetFile);
outputFolder = fullfile(dataRoot, "state_dependence");

%% Run one objective
result = ecu.s4.processing.analyzeStateDependence(dataset, OutputFolder=outputFolder);
