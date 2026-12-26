function evidence = jobPredictionErrors(selection, readable, records, source, baseIndices)
%JOBPREDICTIONERRORS Compare measured states with job-aged returned predictions.
% Temporary convention: age = current tick - usable base tick; stage = age - 1.
% baseIndices are recording indices, not array positions. No physical-time
% alignment, resampling, guess substitution or solver execution is performed.
arguments
    selection (1,1) struct
    readable (1,1) struct
    records struct
    source (1,1) struct
    baseIndices (:,1) double
end
count = numel(selection.Records);
stateCount = selection.Config.nx;

assert(numel(baseIndices) == count, ...
    'ecu:s3b:PredictionRows', 'Expected one previous-plan index per selection.');

evidence = table();
evidence.Norm = NaN(count,1);
evidence.Error = NaN(count,stateCount);
evidence.BaseJobTick = NaN(count,1);
evidence.CurrentJobTick = NaN(count,1);
evidence.Age = NaN(count,1);
evidence.ShiftSteps = NaN(count,1);
evidence.Stage = NaN(count,1);
evidence.MeasurementTime_s = [selection.Records.Time_s].';
evidence.Source = repmat("recorded_returned_job_age_temporary",count,1);
evidence.Reason = strings(count,1);
if ~source.Direct || ~source.ClocksKnown || stateCount ~= 5
    evidence.Reason(:) = "Job-based prediction error requires verified direct five-state history.";
    return
end
measured = NaN(numel(records),stateCount);
for state = 1:stateCount
    identity = struct('Name',"measurement.x["+(state-1)+"]", ...
        'PathSuffix',"/ASM_adapter");% getting state from asm recording
    signal = ecu.s3b.offline_tools.descriptorSignal(readable,identity);
    if ~signal.Available
        evidence.Reason(:) = "Measured ASM state channel is missing or ambiguous.";
        return
    end
    [found,positions] = ismember(source.Times,signal.Time_s);
    measured(found,state) = signal.Values(positions(found));
end
warmNames = ["jobTick","jobTickPrev","shiftSteps"];
warmValues = NaN(numel(records),3);
for column = 1:3
    identity = struct('Name',warmNames(column), ...
        'PathSuffix',"/warm_start/a6_warm_start Function");
    signal = ecu.s3b.offline_tools.descriptorSignal(readable,identity); % get signals(values) from raw data
    if ~signal.Available
        evidence.Reason(:) = "Warm-start tick/shift channel is missing or ambiguous.";
        return
    end
    [found,positions] = ismember(source.Times,signal.Time_s);
    warmValues(found,column) = signal.Values(positions(found));
end
% A9.1 scales for [e; psi; speed_error; vy; yaw_rate].
stateScale = [1; 0.1; 5; 1; 0.5];
recordIndices = [records.Index];
for row = 1:count
    current = find(recordIndices == selection.Records(row).Index & ...
        source.Times.' == selection.Records(row).Time_s);
    base = find(recordIndices == baseIndices(row));
    if ~isscalar(current) || ~isscalar(base)
        evidence.Reason(row) = "No unique selected launch or previous usable plan.";
        continue
    end
    currentTick = double(source.LaunchTicks.Values(current));
    baseTick = double(source.LaunchTicks.Values(base));
    age = currentTick - baseTick;
    shift = warmValues(current,3);
    stage = age - 1; % Returned stage zero predicts the base job's next sample.
    evidence.BaseJobTick(row) = baseTick;
    evidence.CurrentJobTick(row) = currentTick;
    evidence.Age(row) = age;
    evidence.ShiftSteps(row) = shift;
    evidence.Stage(row) = stage;
    if ~source.ValidSolve(base) || source.Times(base) >= source.Times(current) || ...
            ~isfinite(source.RunPerSolve(current)) || ...
            source.RunPerSolve(base) ~= source.RunPerSolve(current)
        evidence.Reason(row) = "Previous returned plan is invalid, not earlier, or from a different run.";
        continue
    end
    if any(~isfinite([age,shift,warmValues(current,1:2)])) || ...
            age < 1 || age ~= fix(age) || shift ~= age || ...
            warmValues(current,1) ~= currentTick
        evidence.Reason(row) = "Recorded warm-start ticks/shift disagree with the previous usable plan age.";
        continue
    end
    prediction = records(base).RecordedX;
    if size(prediction,1) ~= stateCount || stage >= size(prediction,2)
        evidence.Reason(row) = "Requested prediction stage is outside the returned trajectory.";
        continue
    end
    measuredState = measured(current,:).';
    predictedState = prediction(:,stage+1);
    if any(~isfinite(measuredState)) || any(~isfinite(predictedState))
        evidence.Reason(row) = "Measured state or matching returned prediction is nonfinite.";
        continue
    end
    error = measuredState - predictedState; %% a16- ds2
    evidence.Error(row,:) = error.';
    evidence.Norm(row) = norm(error ./ stateScale,2);
end
end
