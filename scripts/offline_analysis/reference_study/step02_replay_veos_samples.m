% Step 2 (VEOS). Replay the solves selected by Step 1.
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'), fullfile(projectRoot, 'config'));

allSamples = true; % Match Step 1.
resultsFolder = fullfile(projectRoot, 'results', 'VEOS', 'A6', 'S3B');
if allSamples
    resultsFolder = fullfile(resultsFolder, 'all_samples');
end
sampleFiles = dir(fullfile(resultsFolder, 'samples_*.mat'));
sampleFiles = sampleFiles(~[sampleFiles.isdir]);
assert(~isempty(sampleFiles), 'No saved sample files found in %s. Run Step 1 first.', resultsFolder);
sampleNames = sort(string({sampleFiles.name})).';

% Point this at the manifest from the recording's VEOS build when available.
configFile = fullfile(projectRoot, 'buildVEOS', 'windows_workflow_manifest.json');
if isfile(configFile)
    manifest = jsondecode(fileread(configFile));
    config = manifest.config;
    configSource = string(configFile);
else
    config = controller_config();
    configSource = string(which('controller_config'));
    warning(['No VEOS build manifest was found. Using controller_config for this ' ...
        'diagnostic replay. The original build settings still need confirmation.']);
end

solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', 'replay');
batchSummary = table(sampleNames, NaN(size(sampleNames)), NaN(size(sampleNames)), ...
    NaN(size(sampleNames)), strings(size(sampleNames)), ...
    'VariableNames', {'SampleFile', 'Events', 'Replayed', 'SolveErrors', 'RecordingError'});

for k = 1:numel(sampleNames)
    samplesFile = fullfile(resultsFolder, sampleNames(k));
    try
        replay = ecu.offline_analysis.replay_veos_samples(samplesFile, config, ...
            configSource, solverFolder, projectRoot);
        solveErrors = nnz(replay.Summary.Error ~= "");
        batchSummary.Events(k) = height(replay.Events);
        batchSummary.Replayed(k) = height(replay.Events) - solveErrors;
        batchSummary.SolveErrors(k) = solveErrors;
    catch exception
        batchSummary.RecordingError(k) = string(exception.message);
        warning('%s: %s', sampleNames(k), exception.message);
    end
end

fprintf('\nVEOS replay batch summary\n');
disp(batchSummary);
