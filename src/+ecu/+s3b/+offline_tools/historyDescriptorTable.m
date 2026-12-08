function history = historyDescriptorTable(selection, readable, records, scene, signals)
%HISTORYDESCRIPTORTABLE Use recorded previous-job usability, never future solves.
times = [records.Time_s].';
usable = ecu.s3b.offline_tools.descriptorSignal(readable,signals.Usable);
resultTicks = ecu.s3b.offline_tools.descriptorSignal(readable,signals.ResultJobTick,usable.Time_s);
launchTicks = ecu.s3b.offline_tools.descriptorSignal(readable,signals.LaunchJobTick,times);
caps = ecu.s3b.offline_tools.descriptorSignal(readable,signals.Cap,times);
selectedTime = [selection.Records.Time_s].';
predictionError = ecu.s3b.offline_tools.descriptorSignal(readable,signals.PredictionErrorNorm,selectedTime);
residuals = NaN(numel(records),4);
residualNames = ["solver_kkt_stationarity","solver_kkt_equality", ...
    "solver_kkt_inequality","solver_kkt_complementarity"];
for column = 1:4
    signal = ecu.s3b.offline_tools.descriptorSignal(readable,struct('SignalName',residualNames(column)),times);
    exact = signal.SampleTime_s == times;
    residuals(exact,column) = signal.Values(exact);
end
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
clocksKnown = usable.Available && resultTicks.Available && launchTicks.Available && ...
    isequal(usable.Time_s,resultTicks.SampleTime_s) && isequal(times,launchTicks.SampleTime_s);
groups = {["obstacle 1","obstacle 2"],["vy","yaw rate"],"road",["Fx","Fy","Mz"]};
for row = 1:count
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
    startTime = windows.RunningStart_s(window);
    event = find(usable.Time_s <= currentTime & usable.Time_s >= startTime & usable.Values == 1,1,'last');
    if isempty(event)
        reason(row) = "No recorded previous usable result is available at this launch.";
        continue
    end
    base = find(launchTicks.Values == resultTicks.Values(event) & times < currentTime & ...
        times < usable.Time_s(event) & times >= startTime);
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
    if all(isfinite(residuals(base,:))) && previous.RecordedStatus ~= 4
        maximum = max(abs(residuals(base,:)));
        if maximum > 0
            values(row,3) = log10(maximum);
        elseif maximum == 0
            values(row,3) = -Inf; % Exact log10(0), not an invented residual floor.
        end
    end
    try
        if isempty(cache{base})
            [cache{base},sourceCache{base}] = ecu.s3b.offline_tools.recordedActivityRows(previous,selection.Config);
        end
        activity = cache{base};
        activitySource(row) = sourceCache{base}.ActivitySource;
        slackSource(row) = sourceCache{base}.SlackSource;
        activityJobTick(row) = launchTicks.Values(base);
        returnedAvailable(row) = double(sourceCache{base}.ReturnedDataAvailable);
        if shift.SampleTime_s(base) == times(base)
            activityShift(row) = shift.Values(base);
        end
        for group = 1:4
            states = string(activity.State(ismember(string(activity.Name),groups{group})));
            if ~isempty(states) && all(states ~= "invalid")
                values(row,3+group) = nnz(ismember(states,["at_bound","violated"]));
            end
        end
        before = find(times < previous.Time_s & times >= startTime,1,'last');
        if ~isempty(before) && launchTicks.Values(base)-launchTicks.Values(before) == 1
            if isempty(cache{before})
                [cache{before},sourceCache{before}] = ecu.s3b.offline_tools.recordedActivityRows(records(before),selection.Config);
            end
            old = cache{before};
            if isequal(activity(:,{'Stage','Name','Side'}),old(:,{'Stage','Name','Side'})) && ...
                    all(string(activity.State) ~= "invalid") && all(string(old.State) ~= "invalid")
                values(row,8) = nnz(string(activity.State) ~= string(old.State));
            end
        end
    catch exception
        reason(row) = string(exception.identifier) + ": " + string(exception.message);
    end
    if any(isnan(values(row,:)))
        reason(row) = reason(row) + " Recorded initialization snapshots, preceding solve or verified prediction-error channel are incomplete; missing features remain NaN.";
    end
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
end
