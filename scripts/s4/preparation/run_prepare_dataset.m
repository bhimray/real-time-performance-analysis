%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
manifestFile = fullfile(dataRoot, "dataset", "recordings.csv");
manifest = readtable(manifestFile, TextType="string");
outputFolder = fullfile(dataRoot, "dataset");

%% Run one objective
prepared = ecu.s4.preparation.prepareDataset(manifest, OutputFolder=outputFolder);
