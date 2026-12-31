%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
outputFolder = fullfile(dataRoot, "descriptors");
sceneMetadataFile = fullfile( ...
    dataRoot, "dataset", "instances", "recording_scene_metadata.json");
recordings = strings(0,1); % Empty processes every prepared training/calibration recording.
recompute = true; % True explicitly replaces existing descriptor artifacts.
signalMap = ecu.s3b.offline_tools.descriptorSignalMap();

%% Describe the official prepared cohort without running a solver
% Load the saved selections and resolve data references on this computer.
prepared = ecu.s4.support.readArtifact(preparedFile);
% Run one descriptor objective; the wrapper prints saved/reused/blocked counts.
result = ecu.s3b.support.runWithProgress( ...
    "run_descriptors", ...
    @() ecu.s4.preparation.runDescriptors( ...
        prepared, OutputFolder=outputFolder, ...
        SceneMetadataFile=sceneMetadataFile, SignalMap=signalMap, ...
        Recordings=recordings, Recompute=recompute));
