%% Inputs and options (add this checkout's src/config first; see the acquisition guide)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
roundNumber = 0; % 0: first batch; 1:10: A7 expansion rounds.
outputFolder = fullfile(dataRoot, "dataset", "instances");

%% Run one objective
instances = ecu.s4.preparation.prepareInstances(roundNumber, OutputFolder=outputFolder);
