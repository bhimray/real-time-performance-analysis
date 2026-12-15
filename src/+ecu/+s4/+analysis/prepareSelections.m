function artifact = prepareSelections(trainingFolder, configSource, options)
%PREPARESELECTIONS Prepare the small S4 study subset without solver execution.
% Actual valid returned jobs are selected from native time; full readable sources
% remain unchanged. Five per source mode recording gives 25 warm-source/25 cold-source.
arguments
    trainingFolder (1,1) string
    configSource (1,1) string
    options.InstanceIds (1,:) double = 1:5
    options.TimeFromRunning_s (1,2) double = [3 6]
    options.SamplesPerRecording (1,1) double {mustBeInteger,mustBePositive} = 5
    options.ManeuverIndex (1,1) double {mustBeInteger,mustBePositive} = 1
    options.CohortSeed (1,1) double {mustBeInteger,mustBeNonnegative} = 20261207
    options.ReadableSummary (1,1) string = fullfile( ...
        ecu.io.dataRoot(), ...
        "S4", ...
        "F1", ...
        "dataset", ...
        "readable", ...
        "readable_preparation_summary.csv")
    options.OutputRoot (1,1) string = fullfile( ...
        ecu.io.dataRoot(), ...
        "S4", ...
        "F1", ...
        "analysis")
    options.SaveOutput (1,1) logical = true
end
index = ecu.s4.analysis.listRecordings( ...
    trainingFolder, ...
    configSource, ...
    InstanceIds=options.InstanceIds, ...
    ReadableSummary=options.ReadableSummary);
config = ecu.s3b.offline_tools.loadStudyConfig(configSource);
selections = cell(height(index),1);
rows = cell(height(index),1);
summaries = cell(height(index),1);
for sourceIndex = 1:height(index)
    ecu.s3b.support.reportProgress("S4 subset preparation",sourceIndex-1,height(index));
    saved = load(index.ReadableFile(sourceIndex),'record');
    record = saved.record;
    data = ecu.offline_analysis.import_data(record,config);
    ecu.offline_analysis.require_recorded_initialization(data);
    map = ecu.s4.preparation.directSampleMap(record,data.Records);
    boundary = record.preparation.Boundaries(options.ManeuverIndex,:);
    bounds = boundary.RunningStart_s+options.TimeFromRunning_s;

    assert(bounds(1) >= boundary.RunningStart_s && bounds(2) <= boundary.StoppingStart_s, ...
        'ecu:s4:SubsetWindow', 'The requested window must lie inside recorded Running.');

    [found, positions] = ismember(map.RecordIndex,[data.Records.Index]);

    assert(all(found), 'ecu:s4:SubsetIdentity', 'A genuine solver job is absent from imported inputs.');

    selected = ecu.s3b.sample_analysis.selectWindowRecords( ...
        data.Records(positions), bounds, options.SamplesPerRecording);
    ids = [selected.Index].';
    times = [selected.Time_s].';
    statuses = [selected.RecordedStatus].';
    selection = struct();
    selection.Records = selected;
    activeRun = unique(map.ResultRunId);
    actualHistory = record.solverOutputs.resultValid(:) == 1 & ...
        record.solverOutputs.resultRunId(:) == activeRun;
    selection.AllRecords = data.Records(actualHistory);
    selection.Samples = table( ...
        ids, ...
        times, ...
        statuses, ...
        repmat("evenly_spaced_valid_running_result",numel(ids),1), ...
        times-boundary.RunningStart_s, ...
        VariableNames={'RecordIndex','NativeTime_s','RecordedStatus','Reason','TimeFromRunning_s'});
    selection.Config = config;
    selection.Preparation = record.preparation;
    selection.SourceFile = index.ReadableFile(sourceIndex);
    source = dir(selection.SourceFile);
    selection.SourceBytes = source.bytes;
    selection.SourceModified = source.datenum;
    selection.Recording = index.Recording(sourceIndex);
    selection.SourceMode = index.SourceMode(sourceIndex);
    selection.Instance = index.Instance(sourceIndex);
    selection.Seed = options.CohortSeed;
    selection.SeedUse = "Cohort marker; time-window selection is deterministic, not a random draw.";
    selection.TimeMode = "custom";
    selection.ManeuverIndex = options.ManeuverIndex;
    selection.TimeRange_s = bounds;
    selection.TimeFromRunning_s = options.TimeFromRunning_s;
    selection.JobTiming = record.jobTiming;
    selection.Task2 = record.task2;
    selection.SelectionPolicy = "Distinct genuine returned jobs spread across the declared native-time window.";
    selection.GeometryRule = "No status/obstacle selection quota; original diagnostics remain available.";
    selection.RequestedSampleCount = options.SamplesPerRecording;
    selection.RequestedSuccessCount = 0;
    selection.EligibleSuccessCount = nnz([data.Records(positions).RecordedStatus] == 0);
    selection.SelectedSuccessCount = nnz(statuses == 0);
    selection.SuccessShortage = 0;
    selection.Status2Count = nnz(statuses == 2);
    selection.Status4Count = nnz(statuses == 4);
    selections{sourceIndex} = selection;
    row = selection.Samples;
    row.Recording = repmat(selection.Recording,height(row),1);
    row.SourceMode = repmat(selection.SourceMode,height(row),1);
    row.Instance = repmat(selection.Instance,height(row),1);
    rows{sourceIndex} = row;
    summaries{sourceIndex} = table( ...
        selection.Recording, ...
        selection.SourceMode, ...
        numel(ids), ...
        min(times)-boundary.RunningStart_s, ...
        max(times)-boundary.RunningStart_s, ...
        boundary.StoppingExitObserved, ...
        VariableNames={'Recording','SourceMode','Samples','FirstFromRunning_s','LastFromRunning_s','StoppingExitObserved'});
    clear saved record data
end
artifact = struct();
artifact.Recordings = index;
artifact.Samples = vertcat(rows{:});
artifact.Summary = vertcat(summaries{:});
artifact.Selections = selections;
if options.SaveOutput
    ecu.s4.support.ensureReadmeMap(options.OutputRoot);
    writetable(index,fullfile(options.OutputRoot,'selected_recordings.csv'));
    writetable(artifact.Samples,fullfile(options.OutputRoot,'selected_samples.csv'));
    writetable(artifact.Summary,fullfile(options.OutputRoot,'selection_summary.csv'));
    for sourceIndex = 1:height(index)
        selection = selections{sourceIndex};
        folder = fullfile(options.OutputRoot,selection.Recording,'selection');
        ecu.s4.support.ensureReadmeMap(folder);
        save(fullfile(folder,selection.Recording+"_selected_records.mat"),'selection','-v7.3');
    end
end
ecu.s3b.support.reportProgress("S4 subset preparation",height(index),height(index));
end
