function [trace, rowActivity] = computeRunActivity(readable, config)
%COMPUTERUNACTIVITY Classify every genuine returned job during Running.
% Inputs: direct readable recording and its archived solver configuration.
% Outputs: per-solve trace table and keyed row-state tables; no solver execution.

% Import frozen parameters, bounds and returned arrays on their native clock.
data = ecu.offline_analysis.import_data(readable, config);
map = ecu.s4.preparation.directSampleMap(readable, data.Records);
[found, positions] = ismember(map.RecordIndex, [data.Records.Index]);
assert(all(found) && all(diff(map.NativeTime_s) > 0), ...
    'ecu:s4:ActivityIdentity', 'Returned jobs must have unique, increasing native times.');
records = data.Records(positions);
count = height(map);
iterations = [records.RecordedIterations].';
assert(all(isfinite(iterations) & iterations >= 0 & iterations == fix(iterations)), ...
    'ecu:s4:ActivityIterations', 'Recorded SQP counts must be finite nonnegative integers.');
startTime = readable.preparation.Boundaries.RunningStart_s;
trace = table(map.RecordIndex, map.ResultRunId, map.k, map.NativeTime_s, ...
    map.NativeTime_s - startTime, iterations, [records.RecordedStatus].', ...
    false(count, 1), false(count, 1), NaN(count, 1), NaN(count, 1), ...
    NaN(count, 1), NaN(count, 1), NaN(count, 1), strings(count, 1), ...
    VariableNames={'RecordIndex', 'RunId', 'JobTick', 'NativeTime_s', 'Time_s', ...
    'Iterations', 'SolverStatus', 'ActivityAvailable', 'ComparisonAvailable', ...
    'ChangedRows', 'ObstacleChangedRows', 'EnvelopeChangedRows', 'RoadChangedRows', ...
    'InputChangedRows', 'Reason'});
rowActivity = cell(count, 1);
for row = 1:count
    try
        % Classify this job's unshifted returned X/U/slacks using existing A9.8 rules.
        activity = ecu.s3b.offline_tools.recordedActivityRows(records(row), config, ...
            ActivitySource="returned", Readable=readable, JobTick=map.k(row));
        rowActivity{row} = activity(:, {'Stage', 'Name', 'Side', 'Margin', 'Slack', 'State'});
        trace.ActivityAvailable(row) = all(ismember(string(activity.State), ...
            ["inactive", "at_bound", "violated"]));
    catch exception
        if ~strcmp(exception.identifier, 'ecu:s3b:ReturnedActivity')
            rethrow(exception)
        end
        trace.Reason(row) = string(exception.message);
    end
    if ~trace.ActivityAvailable(row)
        if trace.Reason(row) == ""
            trace.Reason(row) = "Returned activity contains invalid constraint rows.";
        end
        continue
    end
    if row == 1
        trace.Reason(row) = "First returned solve: no preceding comparison.";
        continue
    end
    if ~trace.ActivityAvailable(row - 1)
        trace.Reason(row) = "Immediately preceding returned solve has unavailable activity.";
        continue
    end
    % Compare consecutive returned jobs, including unusable-status results when verified.
    [total, groups, reason] = ecu.s4.analysis.compareActivityRows( ...
        rowActivity{row - 1}, rowActivity{row});
    trace.Reason(row) = reason;
    trace.ComparisonAvailable(row) = isfinite(total);
    trace{row, {'ChangedRows', 'ObstacleChangedRows', 'EnvelopeChangedRows', ...
        'RoadChangedRows', 'InputChangedRows'}} = [total, groups];
end
end
