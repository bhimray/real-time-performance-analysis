function replay = replay_veos_samples(samplesFile, config, configSource, solverFolder, projectRoot)
%REPLAY_VEOS_SAMPLES Select, replay and save one recording's existing events.
saved = load(samplesFile);
if isfield(saved, 'allSamples') && saved.allSamples
    selected = true(height(saved.eventTable), 1);
else
    selected = ismember(saved.eventTable.SolverStatus, [2 4]);
end
events = saved.eventTable(selected, :);
[~, recordingName] = fileparts(saved.rawFile);
outputFolder = fullfile(fileparts(samplesFile), recordingName);
ecu.io.assertNewFile(fullfile(outputFolder, "replay.mat"));
outputFile = fullfile(outputFolder, 'replay.mat');
fprintf('\n%s | %d events for replay\n', recordingName, height(events));
disp(events);

replay = struct();
replay.RecordingFile = saved.rawFile;
replay.SamplesFile = string(samplesFile);
replay.TimeWindow_s = saved.timeWindow_s;
replay.StartMode = saved.startMode;
replay.Config = config;
replay.ConfigSource = configSource;
replay.SolverBuildFolder = string(solverFolder);
replay.IterationCap = config.max_iter;
replay.SolverOptions = struct();
replay.Events = events;
replay.Summary = events(:, {'SolveIndex','Time_s','SolverStatus','SQPIterations'});
replay.Summary.Properties.VariableNames(3:4) = {'RecordedStatus','RecordedSQPIterations'};
replay.Summary.ReplayStatus = NaN(height(events), 1);
replay.Summary.ReplaySQPIterations = NaN(height(events), 1);
replay.Summary.StatusMatch = false(height(events), 1);
replay.Summary.IterationCountMatch = false(height(events), 1);
replay.Summary.Error = strings(height(events), 1);
replay.Cases = repmat(struct('Record', [], 'Setup', [], 'Output', [], ...
    'Comparison', [], 'Error', ""), height(events), 1);

if ~isempty(events)
    records = ecu.offline_analysis.read_veos_replay_records(saved.samples(selected, :), ...
        saved.channelDictionary, events, config);
    assert(all(events.SQPIterations <= config.max_iter) && ...
        all(events.SQPIterations(events.SolverStatus == 2) == config.max_iter), ...
        'The recorded SQP counts disagree with the selected cap of %d.', config.max_iter);
    [solver, settings] = ecu.offline_analysis.load_compiled_solver(solverFolder, projectRoot, config);
    assert(strcmp(settings.nlp_solver_type, 'SQP') && ...
        strcmp(settings.hessian_approx, 'GAUSS_NEWTON') && ...
        settings.nlp_solver_max_iter == config.max_iter && ...
        settings.qp_solver_iter_max == config.qp_max_iter, ...
        'The desktop solver JSON does not match the replay profile and limits.');
    replay.SolverOptions = settings;
    for k = 1:height(events)
        replay.Cases(k) = replay_one(solver, records(k), config);
        trial = replay.Cases(k);
        replay.Summary.Error(k) = trial.Error;
        if isempty(trial.Output), continue; end
        replay.Summary.ReplayStatus(k) = trial.Output.Status;
        replay.Summary.ReplaySQPIterations(k) = trial.Output.Iterations;
        replay.Summary.StatusMatch(k) = trial.Output.Status == records(k).RecordedStatus;
        replay.Summary.IterationCountMatch(k) = trial.Output.Iterations == records(k).RecordedIterations;
    end
end

if ~isfolder(outputFolder), mkdir(outputFolder); end
save(outputFile, 'replay', '-v7.3');
disp(replay.Summary);
fprintf('Saved %s\n', outputFile);
end

function trial = replay_one(solver, record, config)
trial = struct('Record', record, 'Setup', [], 'Output', [], ...
    'Comparison', [], 'Error', "");
try
    ecu.offline_analysis.require_recorded_initialization(struct('Config', config, 'Records', record));
    % "warm" restores the recorded guess, including in a cold-labeled recording.
    trial.Setup = ecu.offline_analysis.replay_setup(solver, record, config, config.max_iter, "warm");
    trial.Output = ecu.offline_analysis.solve_record(solver, config);
    trial.Output.ReturnedPi = zeros(config.nx, config.N);
    for stage = 0:config.N-1
        trial.Output.ReturnedPi(:, stage+1) = solver.get('pi', stage);
    end
    trial.Comparison = ecu.offline_analysis.compare_recorded(trial.Output, record);
    trial.Comparison.PiMaxAbsDifference = max(abs(trial.Output.ReturnedPi - record.RecordedPi), [], 'all');
catch exception
    trial.Error = string(exception.message);
    fprintf('Solve %d at %.6f s: %s\n', record.Index, record.Time_s, trial.Error);
end
end
