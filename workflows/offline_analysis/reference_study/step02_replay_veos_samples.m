function batchSummary = step02_replay_veos_samples(resultsFolder, options)
    %STEP02_REPLAY_VEOS_SAMPLES Replay all sample files in one explicit study folder.
    arguments
        resultsFolder (1,1) string
        options.ConfigFile (1,1) string = fullfile(ecu.project.root(), "buildVEOS", ...
            "windows_workflow_manifest.json")
        options.SolverFolder (1,1) string = fullfile(getenv("LOCALAPPDATA"), ...
            "ECUControl", "offline", "replay")
    end
    projectRoot = ecu.project.root();
    sampleFiles = dir(fullfile(resultsFolder, 'samples_*.mat'));
    sampleFiles = sampleFiles(~[sampleFiles.isdir]);
    assert(~isempty(sampleFiles), 'No saved sample files found in %s. Run Step 1 first.', resultsFolder);
    sampleNames = sort(string({sampleFiles.name})).';

    % Point this at the manifest from the recording's VEOS build when available.
    configFile = options.ConfigFile;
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

    solverFolder = options.SolverFolder;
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

end
