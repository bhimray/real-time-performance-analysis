%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
prepared = ecu.s4.support.readArtifact(preparedFile);
studyRoot = fullfile(dataRoot, "studies");
profile = "reference_mirror";
candidates = ecu.s4.preparation.listTrials(prepared,studyRoot,profile);
config = prepared.Selections{1}.Config;
allowBuild = false;
timingSolver = ecu.s4.gate_a.createTimingSolver(config, AllowBuild=allowBuild);
allowExecution = false;
seed = 20261116;
outputFolder = fullfile(dataRoot, "gate_a", "library");

%% Run one objective
library = ecu.s4.gate_a.prepareLibrary( ...
    candidates, ...
    timingSolver, ...
    AllowExecution=allowExecution, ...
    Seed=seed, ...
    OutputFolder=outputFolder);
