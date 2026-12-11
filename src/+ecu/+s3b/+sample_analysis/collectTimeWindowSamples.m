function summary = collectTimeWindowSamples(analysisRoot, recordingNames, options)
%COLLECTTIMEWINDOWSAMPLES Select recorded samples without solver execution.
arguments
    analysisRoot (1,1) string
    recordingNames (1,:) string
    options.TimeFromRunning_s (1,2) double = [2 4]
    options.SampleCount (1,1) double {mustBeInteger,mustBePositive} = 20
    options.ManeuverIndex (1,1) double {mustBeInteger,mustBePositive} = 1
    options.OutputRoot (1,1) string = analysisRoot
end

assert(all(isfinite(options.TimeFromRunning_s)) && ...
    options.TimeFromRunning_s(1) < options.TimeFromRunning_s(2), ...
    "Provide finite, increasing relative-time bounds.");

prepared = cell(numel(recordingNames), 1);
summary = table(recordingNames(:), zeros(numel(recordingNames), 1), ...
    nan(numel(recordingNames), 1), nan(numel(recordingNames), 1), ...
    'VariableNames', {'Recording','Samples','FirstFromRunning_s','LastFromRunning_s'});

% Validate every recording before saving any selection.
for recordingIndex = 1:numel(recordingNames)
    name = recordingNames(recordingIndex);
    recordingFolder = fullfile(analysisRoot, name);
    previous = ecu.s3b.preparation.loadStudySelection(recordingFolder);
    sourceFile = previous.SourceFile;
    saved = load(sourceFile, "record");
    record = saved.record;
    boundaries = record.preparation.Boundaries;

    assert(options.ManeuverIndex <= height(boundaries), "Maneuver does not exist.");

    boundary = boundaries(options.ManeuverIndex, :);
    runningStart = boundary.RunningStart_s;
    nativeBounds = runningStart + options.TimeFromRunning_s;

    assert(all(isfinite([runningStart, boundary.StoppingEnd_s])) && ...
        nativeBounds(1) >= runningStart && nativeBounds(2) <= boundary.StoppingEnd_s, ...
        "Requested time range is outside the complete maneuver.");

    view = ecu.s3b.preparation.selectTimeRange( ...
        record, TimeMode="custom", TimeRange_s=nativeBounds);
    data = ecu.offline_analysis.import_data(view, previous.Config);
    ecu.offline_analysis.require_recorded_initialization(data);
    records = data.Records;
    [times, order] = sort([records.Time_s]);
    count = options.SampleCount;

    assert(numel(records) >= count, "Not enough recorded samples for %s.", name);

    targets = linspace(nativeBounds(1), nativeBounds(2), count);
    chosen = zeros(count, 1);
    last = 0;
    for targetIndex = 1:count
        candidates = (last + 1):(numel(records) - (count - targetIndex));
        [~, nearest] = min(abs(times(candidates) - targets(targetIndex)));
        chosen(targetIndex) = candidates(nearest);
        last = chosen(targetIndex);
    end
    selected = records(order(chosen));
    indices = [selected.Index].';
    nativeTimes = [selected.Time_s].';
    statuses = [selected.RecordedStatus].';

    assert(numel(unique(indices)) == count && ...
        all(nativeTimes >= nativeBounds(1) & nativeTimes <= nativeBounds(2)), ...
        "Selection identity or time-range validation failed.");

    selection = previous;
    selection.Records = selected;
    selection.Samples = table(indices, nativeTimes, statuses, ...
        repmat("evenly_spaced_maneuver_time", count, 1), ...
        nativeTimes - runningStart, ...
        'VariableNames', {'RecordIndex','NativeTime_s','RecordedStatus', ...
        'Reason','TimeFromRunning_s'});
    selection.Seed = NaN;
    selection.RequestedSuccessCount = 0; % No success-status quota in this policy.
    selection.EligibleSuccessCount = nnz([records.RecordedStatus] == 0);
    selection.SelectedSuccessCount = nnz(statuses == 0);
    selection.SuccessShortage = 0;
    selection.Status2Count = nnz(statuses == 2);
    selection.Status4Count = nnz(statuses == 4);
    selection.TimeMode = "custom";
    selection.ManeuverIndex = options.ManeuverIndex;
    selection.TimeRange_s = nativeBounds;
    selection.TimeFromRunning_s = options.TimeFromRunning_s;
    selection.Preparation = record.preparation;
    selection.SelectionPolicy = "20-point time-window selection; no status or obstacle filter";
    selection.RequestedSampleCount = count;
    selection.GeometryRule = "Not used: selection is based only on recorded time.";
    source = dir(sourceFile);
    selection.SourceBytes = source.bytes;
    selection.SourceModified = source.datenum;
    prepared{recordingIndex} = selection;
    summary{recordingIndex, 2:4} = [count, ...
        nativeTimes(1)-runningStart, nativeTimes(end)-runningStart];
end

for recordingIndex = 1:numel(recordingNames)
    selection = prepared{recordingIndex};
    target = fullfile(options.OutputRoot, recordingNames(recordingIndex), "selection");
    if ~isfolder(target)
        mkdir(target);
    end
    save(fullfile(target, recordingNames(recordingIndex) + ...
        "_selected_records.mat"), 'selection', '-v7.3');
    report = fullfile(target, "selection_summary.md");
    fid = fopen(report, 'w', 'n', 'UTF-8');

    assert(fid >= 0, "Cannot open selection report.");

    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid, '# Selected records: %s\n\n', recordingNames(recordingIndex));
    fprintf(fid, 'Selection: %d unique samples, %.3f to %.3f seconds after Running starts.\n\n', ...
        options.SampleCount, options.TimeFromRunning_s);
    fprintf(fid, 'Nearest recorded times, distributed across the window; no interpolation, status or obstacle filtering.\n\n');
    fprintf(fid, 'Original IDs, native times and frozen inputs retained. No solver executed.\n\n');
    fprintf(fid, 'Prior analysis results are not regenerated and may describe a different selection.\n');
    clear cleanup
end
end
