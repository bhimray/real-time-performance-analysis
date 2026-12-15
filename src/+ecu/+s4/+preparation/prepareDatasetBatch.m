function prepared = prepareDatasetBatch(dataRoot, options)
%PREPAREDATASETBATCH Create a missing cohort manifest, then prepare saved data.
% No solver creation, build, replay, label or reference calculation occurs here.
arguments
    dataRoot (1,1) string
    options.ConfigFile (1,1) string
    options.ConfigMatchConfirmed (1,1) logical = false
end
folder = fullfile(dataRoot,'dataset');
manifestFile = fullfile(folder,'recordings.csv');
if isfile(manifestFile)
    manifest = readtable(manifestFile,TextType="string");
else
    manifest = ecu.s4.preparation.createRecordingManifest( ...
        fullfile(folder,'readable','readable_preparation_summary.csv'), ...
        ConfigFile=options.ConfigFile, ...
        InstanceLibrary=fullfile(folder,'instances','instance_library_v1.mat'), ...
        MetadataFolder=fullfile(dataRoot,'isolated_runs'), ...
        ConfigMatchConfirmed=options.ConfigMatchConfirmed, ...
        OutputFolder=folder);
end
prepared = ecu.s4.preparation.prepareDataset(manifest,OutputFolder=folder);
end
