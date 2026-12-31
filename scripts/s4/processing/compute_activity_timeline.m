function artifact = compute_activity_timeline(options)
%COMPUTE_ACTIVITY_TIMELINE Save full-run SQP counts and constraint transitions.
% Reads ten direct recordings (five warm/cold pairs); never modifies inputs.
arguments
    options.ManifestFile (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "dataset", "recordings.csv")
    options.InstanceIds (1,:) double {mustBeInteger, mustBePositive} = 1:5
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "processing")
end
manifest = readtable(options.ManifestFile, TextType="string");
manifest = ecu.s4.preparation.validateManifest(manifest);
assert(numel(options.InstanceIds) == 5 && numel(unique(options.InstanceIds)) == 5, ...
    'ecu:s4:ActivityCohort', 'Specify five distinct development instance IDs for ten paired runs.');
mode = repmat("", height(manifest), 1);
mode(contains(manifest.Recording, "_warm_")) = "warm";
mode(contains(manifest.Recording, "_cold_")) = "cold";
chosen = zeros(10, 1);
for pair = 1:5
    starts = ["warm", "cold"];
    for column = 1:2
        rows = find(manifest.Instance == options.InstanceIds(pair) & mode == starts(column));
        assert(isscalar(rows), 'ecu:s4:ActivityCohort', ...
            'Require exactly one %s recording for instance %d; found %d.', ...
            starts(column), options.InstanceIds(pair), numel(rows));
        chosen(2 * pair - 2 + column) = rows;
    end
end
runs = manifest(chosen, {'Recording', 'Instance', 'Split', 'ReadableFile', 'ConfigFile', 'BuildIdentity'});
runs.Start = mode(chosen);
traces = cell(10, 1);
rowActivity = cell(10, 1);
summary = cell(10, 1);
for run = 1:height(runs)
    fprintf('[activity timeline] %d/%d | %s\n', run, height(runs), runs.Recording(run));
    saved = load(runs.ReadableFile(run), 'record');
    config = ecu.s3b.offline_tools.loadStudyConfig(runs.ConfigFile(run));
    % Evaluate all returned jobs, not only the selected label/descriptor samples.
    [traces{run}, rowActivity{run}] = ecu.s4.analysis.computeRunActivity(saved.record, config);
    trace = traces{run};
    assert(isscalar(unique(trace.RunId)), 'ecu:s4:ActivityRun', 'Do not combine acquisition runs.');
    summary{run} = table(runs.Recording(run), runs.Instance(run), runs.Start(run), ...
        height(trace), nnz(trace.ActivityAvailable), nnz(trace.ComparisonAvailable), ...
        nnz(trace.ChangedRows > 0), nnz(~trace.ActivityAvailable), ...
        VariableNames={'Recording', 'Instance', 'Start', 'ReturnedSolves', ...
        'ActivityAvailableSolves', 'ComparedSolves', 'SolvesWithChanges', 'ActivityUnavailableSolves'});
    runs.ReadableFile(run) = ecu.s4.support.dataPath(runs.ReadableFile(run), Relative=true);
    runs.ConfigFile(run) = ecu.s4.support.dataPath(runs.ConfigFile(run), Relative=true);
    clear saved config
end
artifact = struct('Runs', runs, 'Traces', {traces}, 'RowActivity', {rowActivity}, ...
    'Summary', vertcat(summary{:}), 'InstanceIds', options.InstanceIds, ...
    'Scope', "F1 development; genuine returned solves in Running; input/nonlinear rows at stages 0 through N-1; no terminal rows.", ...
    'TimeConvention', "Native recorded solve-snapshot time minus RunningStart_s; not an estimated hardware launch/completion time.", ...
    'ComparisonRule', "Same Stage/Name/Side between consecutive returned solves; first/missing/invalid comparisons stay NaN.");
% Persist derived evidence separately from labels/descriptors and readable recordings.
ecu.s4.support.saveArtifact(options.OutputFolder, "activity_timeline", artifact);
disp(artifact.Summary);
end
