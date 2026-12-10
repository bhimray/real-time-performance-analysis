%% Inputs
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
prepared = ecu.s4.support.readArtifact(fullfile(dataRoot,"dataset","prepared_dataset.mat"));
selection = prepared.Selections{1};
record = selection.Records(1);
config = selection.Config;
allowBuild = false;
solver = ecu.s4.gate_a.createTimingSolver(config,AllowBuild=allowBuild);
allowExecution = false;
outputFolder = fullfile(dataRoot,"gate_a","cap_check");

%% Run one objective
result = ecu.s4.gate_a.checkCaps( ...
    record, ...
    config, ...
    solver, ...
    AllowExecution=allowExecution, ...
    OutputFolder=outputFolder);
