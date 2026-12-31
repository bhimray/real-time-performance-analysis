%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
configFile = fullfile(dataRoot, "dataset", "recorded_solver_config.mat");
configMatchConfirmed = true; % Owner confirmed the recorded NLP config is unchanged.

%% Create a missing manifest and prepare all saved recordings; no solver calls
prepared = ecu.s4.preparation.prepareDatasetBatch( ...
    dataRoot, ...
    ConfigFile=configFile, ...
    ConfigMatchConfirmed=configMatchConfirmed);
