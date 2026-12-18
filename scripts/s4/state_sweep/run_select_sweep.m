%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
prepared = ecu.s4.support.readArtifact(preparedFile);
studyRoot = fullfile(dataRoot, "studies");
profile = "reference_mirror";
candidates = ecu.s4.preparation.listTrials(prepared,studyRoot,profile);
seed = 20261116;
outputFolder = fullfile(dataRoot, "state_sweep");

%% Run one objective
selection = ecu.s4.state_sweep.prepareSelection( ...
    candidates, ...
    seed, ...
    OutputFolder=outputFolder);
