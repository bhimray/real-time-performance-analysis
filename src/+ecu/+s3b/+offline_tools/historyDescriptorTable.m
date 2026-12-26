function history = historyDescriptorTable(selection, readable, records, scene, signals, options)
%HISTORYDESCRIPTORTABLE Use recorded previous-job usability, never future solves.
arguments
    selection (1,1) struct
    readable (1,1) struct
    records struct
    scene table
    signals (1,1) struct
    options.ActivitySource (1,1) string {mustBeMember(options.ActivitySource, ...
        ["returned", "initial_guess"])} = "returned"
end
%%
signals = ecu.s3b.offline_tools.resolveDescriptorSignals(readable,signals);
%% source file
source = ecu.s3b.offline_tools.descriptorHistorySignals(readable,records,signals);
times = source.Times;
usable = source.Usable;
resultTicks = source.ResultTicks;
launchTicks = source.LaunchTicks;
caps = source.Caps;
residuals = source.Residuals;
selectedTime = [selection.Records.Time_s].';
predictionError = ecu.s3b.offline_tools.descriptorSignal(readable,signals.PredictionErrorNorm,selectedTime);
count = numel(selection.Records);
values = NaN(count,9);
values(:,9) = predictionError.Values;
lastIndex = NaN(count,1);
lastTime = NaN(count,1);
reason = strings(count,1);
cache = cell(numel(records),1);
sourceCache = cell(numel(records),1);
activitySource = strings(count,1);
slackSource = strings(count,1);
activityJobTick = NaN(count,1);
activityShift = NaN(count,1);
returnedAvailable = NaN(count,1);
shift = ecu.s3b.offline_tools.descriptorSignal( ...
    readable, ...
    struct( ...
        'Name', ...
        "shiftSteps", ...
        'PathSuffix', ...
        "/warm_start/a6_warm_start Function"), ...
    times);
clocksKnown = source.ClocksKnown;
%% find number of active rows (stages); means violation of below constraints
groups = {["obstacle 1","obstacle 2"],["vy","yaw rate"],"road",["Fx","Fy","Mz"]};
for row = 1:count % iterating over number of records
    if ~clocksKnown
        reason(row) = "Previous-job usability/tick channels are missing, ambiguous or on incompatible native clocks.";
        continue
    end
    currentTime = selectedTime(row);
    windows = selection.Preparation.Boundaries;
    window = find(currentTime >= windows.RunningStart_s & currentTime <= windows.StoppingEnd_s);
    if ~isscalar(window)
        reason(row) = "Selected sample has no unique maneuver boundary.";
        continue
    end
    startTime = windows.RunningStart_s(window); %% taken from the maneuverStart index
    current = find(times == currentTime);
    if ~isscalar(current) || (source.Direct && ~isfinite(source.RunPerSolve(current)))
        reason(row) = "Selected launch lacks a unique recorded run identity.";
        continue
    end
    sameRun = true(numel(usable.Time_s),1);
    if source.Direct
        sameRun = source.RunAtEvent == source.RunPerSolve(current) & resultTicks.Values > 0;
    end
    event = find(usable.Time_s <= currentTime & usable.Time_s >= startTime & ...
        usable.Values == 1 & sameRun,1,'last');
    if isempty(event)
        reason(row) = "No recorded previous usable result is available at this launch.";
        continue
    end
    %previous time
    base = find(launchTicks.Values == resultTicks.Values(event) & times < currentTime & ...
        times < usable.Time_s(event) & times >= startTime & source.ValidSolve & ...
        source.RunPerSolve == source.RunPerSolve(current));
    if ~isscalar(base)
        reason(row) = "Recorded usable-result job tick has no unique earlier frozen solve in the full history.";
        continue
    end
    previous = records(base);
    lastIndex(row) = previous.Index;
    lastTime(row) = previous.Time_s;
    values(row,1) = previous.RecordedIterations;
    if caps.SampleTime_s(base) == times(base) && isfinite(caps.Values(base))
        values(row,2) = double(previous.RecordedStatus == 2 && previous.RecordedIterations == caps.Values(base));
    end
    if all(isfinite(residuals(base,:))) && previous.RecordedStatus ~= 4 % discarding status 4 result for residual
        maximum = max(abs(residuals(base,:)));
        if maximum > 0
            values(row,3) = log10(maximum);
        elseif maximum == 0
            values(row,3) = -Inf; % Exact log10(0), not an invented residual floor.
        end
    end
    try
        if isempty(cache{base})
            [cache{base},sourceCache{base}] = ecu.s3b.offline_tools.recordedActivityRows( ...
                previous, ...
                selection.Config, ...
                ActivitySource=options.ActivitySource, ...
                Readable=readable, ...
                JobTick=launchTicks.Values(base));
        end
        activity = cache{base};
        activitySource(row) = sourceCache{base}.ActivitySource;
        slackSource(row) = sourceCache{base}.SlackSource;
        activityJobTick(row) = launchTicks.Values(base); % jobTick time
        returnedAvailable(row) = double(sourceCache{base}.ReturnedDataAvailable);
        if shift.SampleTime_s(base) == times(base)
            activityShift(row) = shift.Values(base);
        end
        %% Constraint violation count --------------------------
        for group = 1:4
            states = string(activity.State(ismember(string(activity.Name),groups{group})));
            if ~isempty(states) && all(states ~= "invalid")
                values(row,3+group) = nnz(ismember(states,["at_bound","violated"])); % count the number of violation
            end
        end
        % selects the latest earlier valid recorded solve
        before = find(times < previous.Time_s & times >= startTime & source.ValidSolve & ...
            source.RunPerSolve == source.RunPerSolve(current),1,'last');
        if isempty(before)
            values(row,8) = 0; % A16 convention only when no earlier solve exists.
        end
        if ~isempty(before)
            if isempty(cache{before})
                [cache{before},sourceCache{before}] = ecu.s3b.offline_tools.recordedActivityRows( ...
                    records(before), ...
                    selection.Config, ...
                    ActivitySource=options.ActivitySource, ...
                    Readable=readable, ...
                    JobTick=launchTicks.Values(before));
            end
            old = cache{before};
            %% activity state change ------------------------------------
            if isequal(activity(:,{'Stage','Name','Side'}),old(:,{'Stage','Name','Side'})) && ...
                    all(string(activity.State) ~= "invalid") && all(string(old.State) ~= "invalid")
                values(row,8) = nnz(string(activity.State) ~= string(old.State)); % activity state changes a9.8
            end
        end
    catch exception
        reason(row) = string(exception.identifier) + ": " + string(exception.message);
    end
    if any(isnan(values(row,1:8)))
        reason(row) = reason(row) + " Recorded history/activity or preceding-solve evidence is incomplete.";
    end
end
predictionEvidence = table();
if source.Direct
    predictionEvidence = ecu.s3b.offline_tools.jobPredictionErrors( ...
        selection, ...
        readable, ...
        records, ...
        source, ...
        lastIndex);
    values(:,9) = predictionEvidence.Norm; % prediction norm values
    unavailable = isnan(values(:,9));
    reason(unavailable) = reason(unavailable) + " " + predictionEvidence.Reason(unavailable);
else
    unavailable = isnan(values(:,9));
    reason(unavailable) = reason(unavailable) + " Recorded prediction-error norm is unavailable.";
end
history = [scene(:,{'family','instance','k'}),array2table(values,'VariableNames', ...
    {'last_usable_iterations','last_cap_hit','last_log10_rdiag','last_obstacle_count', ...
    'last_envelope_count','last_road_count','last_input_count','activity_changes','prediction_error_norm'})];
history.last_usable_record_index = lastIndex;
history.last_usable_time_s = lastTime;
history.history_reason = reason;
history.activity_source = activitySource;
history.activity_slack_source = slackSource;
history.activity_job_tick = activityJobTick;
history.activity_recorded_shift_steps = activityShift;
history.returned_activity_data_available = returnedAvailable;
if source.Direct
    history.prediction_error_vector = predictionEvidence.Error;
    history.prediction_base_job_tick = predictionEvidence.BaseJobTick;
    history.prediction_current_job_tick = predictionEvidence.CurrentJobTick;
    history.prediction_age_jobs = predictionEvidence.Age;
    history.prediction_shift_steps = predictionEvidence.ShiftSteps;
    history.prediction_stage = predictionEvidence.Stage;
    history.prediction_measurement_time_s = predictionEvidence.MeasurementTime_s;
    history.prediction_error_source = predictionEvidence.Source;
    history.prediction_error_reason = predictionEvidence.Reason;
end
end
