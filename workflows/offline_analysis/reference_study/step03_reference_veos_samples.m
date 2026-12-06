function step03_reference_veos_samples(resultsFolder, options)
    %STEP03_REFERENCE_VEOS_SAMPLES Process saved VEOS recordings in an explicit study folder.
    arguments
        resultsFolder (1,1) string
        options.RecordingPattern (1,1) string = "rec1_*"
        options.ReferenceFolder (1,1) string = fullfile(getenv("LOCALAPPDATA"), ...
            "ECUControl", "offline", "reference_mirror")
    end
    failures = 0;
    projectRoot = ecu.project.root();
    replayFiles = dir(fullfile(resultsFolder, options.RecordingPattern, 'replay.mat'));
    assert(~isempty(replayFiles), 'Run VEOS Step 2 first to create replay.mat files.');

    starts = ["warm", "cold"];
    referenceProfile = "reference_mirror";
    referenceFolder = options.ReferenceFolder;
    onlineSolver = [];
    referenceSolver = [];
    for k = 1:numel(replayFiles)
        replayFile = fullfile(replayFiles(k).folder, replayFiles(k).name);
        try
            saved = load(replayFile, 'replay');
            replay = saved.replay;
            if isempty(replay.Events)
                fprintf('No saved events in %s.\n', replayFile);
                continue
            end

            % Keep the same compiled solvers for this batch and check each recording.
            if isempty(referenceSolver)
                config = replay.Config;
                [onlineSolver, onlineOptions] = ecu.offline_analysis.load_compiled_solver( ...
                    replay.SolverBuildFolder, projectRoot, config);
                assert(onlineOptions.store_iterates, 'The desktop replay solver must store SQP iterates.');
                [referenceSolver, referenceOptions] = ecu.offline_analysis.load_compiled_solver( ...
                    referenceFolder, projectRoot, config);
            end
            assert(isequaln(orderfields(replay.Config), orderfields(config)) && ...
                isequaln(orderfields(replay.SolverOptions), orderfields(onlineOptions)), ...
                'The saved replay used a different desktop solver configuration.');
            assert(strcmp(referenceOptions.regularize_method, 'MIRROR'), ...
                'Expected the compiled MIRROR reference solver.');

            study = run_recording(replayFile, replay, starts, onlineSolver, referenceSolver);
            study.Profile = referenceProfile;
            study.SolverOptions = referenceOptions;
            outputFile = fullfile(replayFiles(k).folder, 'reference_mirror.mat');
            ecu.io.assertNewFile(outputFile);
            save(outputFile, 'study', '-v7.3');
            disp(study.Summary);
            fprintf('Saved %s\n', outputFile);
        catch exception
            failures = failures + 1;
            warning('%s: %s', replayFile, exception.message);
        end
    end

    assert(failures == 0, 'ecu:BatchErrors', '%d VEOS batch stage failures; inspect warnings.', failures);

end

function study = run_recording(replayFile, replay, starts, onlineSolver, referenceSolver)
    % A warm start restores the recorded guess even for a cold-labeled recording.
    study.ReplayFile = string(replayFile);
    study.RecordingFile = replay.RecordingFile;
    study.StartMode = replay.StartMode;
    study.Config = replay.Config;
    study.ConfigSource = replay.ConfigSource;
    study.Results = cell(height(replay.Events) * numel(starts), 1);

    eventRows = repelem((1:height(replay.Events)).', numel(starts));
    summary = replay.Events(eventRows, {'SolveIndex','Time_s','SolverStatus'});
    summary.Start = repmat(starts(:), height(replay.Events), 1);
    summary.OnlineStatus = NaN(height(summary), 1);
    summary.ReferenceStatus = strings(height(summary), 1);
    summary.Route = strings(height(summary), 1);
    summary.Branch = strings(height(summary), 1);
    summary.FinalMaxResidual = NaN(height(summary), 1);
    summary.Error = strings(height(summary), 1);

    fprintf('\n%s | %d events | %d starting guesses per event\n', ...
        study.RecordingFile, height(replay.Events), numel(starts));
    for row = 1:height(summary)
        trial = replay.Cases(eventRows(row));
        try
            assert(trial.Error == "", 'Step 2 solve error: %s', trial.Error);
            if summary.Start(row) == "warm"
                data = struct('Config', replay.Config, 'Records', trial.Record);
                ecu.offline_analysis.require_recorded_initialization(data);
            end
            result = ecu.offline_analysis.reference_for(trial.Record, summary.Start(row), ...
                onlineSolver, referenceSolver, replay.Config);
            study.Results{row} = result;
            summary.OnlineStatus(row) = result.Online.Status;
            summary.ReferenceStatus(row) = result.ReferenceStatus;
            summary.Route(row) = result.Route;
            summary.Branch(row) = result.Branch;
            if ~isempty(result.Reference)
                summary.FinalMaxResidual(row) = result.Reference.MaxResidual;
            end
        catch exception
            summary.Error(row) = string(exception.message);
            fprintf('Solve %d, %s start: %s\n', ...
                summary.SolveIndex(row), summary.Start(row), exception.message);
        end
    end
    study.Summary = summary;
end
