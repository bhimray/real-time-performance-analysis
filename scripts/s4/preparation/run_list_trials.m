%% Inputs
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
prepared = ecu.s4.support.readArtifact(fullfile(dataRoot,"dataset","prepared_dataset.mat"));
studyRoot = fullfile(dataRoot,"studies");
profile = "reference_mirror";

%% Inspect saved trial identities without solving
candidates = ecu.s4.preparation.listTrials(prepared,studyRoot,profile);
