%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
preparedFile = fullfile(dataRoot, "dataset", "prepared_dataset.mat");
prepared = ecu.s4.support.readArtifact(preparedFile);
studyRoot = fullfile(dataRoot, "studies");
referenceProfile = "reference_mirror";
timingEvidenceFile = ""; % Optional matching normalized_timing.mat; empty retains explicit unverified timing.
signalMap = ecu.s3b.offline_tools.descriptorSignalMap(); % Supply verified future channel identities.
outputFolder = fullfile(dataRoot, "dataset");
tableOutputFolder = fullfile(dataRoot, "analysis", "full_dataset", "run_write_tables");

%% Run one objective
dataset = ecu.s4.preparation.assembleDataset( ...
    prepared, ...
    studyRoot, ...
    ReferenceProfile=referenceProfile, ...
    TimingEvidenceFile=timingEvidenceFile, ...
    SignalMap=signalMap, ...
    TableOutputFolder=tableOutputFolder, ...
    OutputFolder=outputFolder);

disp(dataset.AssemblyReport);
disp(dataset.Readiness.HT);
disp(dataset.Readiness.HF);
