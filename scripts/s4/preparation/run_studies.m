%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
prepared = ecu.s4.support.readArtifact(preparedFile);
referenceProfile = "reference_mirror"; % Set the campaign choice, not a per-sample switch.
outputFolder = fullfile(dataRoot, "studies");
allowExecution = true; % Set true only when ready to execute studies.
allowBuild = false;

%% Run online and reference solver
% create a labels on selected recorded data
progress = ecu.s4.preparation.runStudies( ...
    prepared, ...
    OutputFolder=outputFolder, ...
    ReferenceProfile=referenceProfile, ...
    AllowExecution=allowExecution, ...
    AllowBuild=allowBuild);
