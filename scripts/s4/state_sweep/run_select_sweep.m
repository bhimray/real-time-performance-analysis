%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
prepared = ecu.s4.support.readArtifact(preparedFile);
studyRoot = fullfile(dataRoot, "studies");
profile = "reference_mirror";
%select the candidate samples(k = 1, 9, 17,25) and their stage data and
%obstacle information for online solve and reference solve
candidates = ecu.s4.preparation.listTrials(prepared,studyRoot,profile);
seed = 20261116;
outputFolder = fullfile(dataRoot, "state_sweep");

%% Run to select cold: reference solve with ref_loose/resolved selected
% from training data upto 5 (could be different) candidate for each family
selection = ecu.s4.state_sweep.prepareSelection( ...
    candidates, ...
    seed, ...
    OutputFolder=outputFolder);
