%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
datasetFile = fullfile(dataRoot, "dataset", "dataset_v1.mat");
dataset = ecu.s4.processing.loadDataset(datasetFile);
seed = 20261116;

%% Run one objective
figures = ecu.s4.plotting.plotProcessing(dataset, Seed=seed);
