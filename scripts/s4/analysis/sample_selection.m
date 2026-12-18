%% Inputs
s4Root = fullfile(ecu.io.dataRoot(), "S4", "F1");
analysisRoot = fullfile(s4Root, "analysis");
summaryFile = fullfile( ...
    s4Root, ...
    "dataset", ...
    "readable", ...
    "readable_preparation_summary.csv");
configFile = fullfile(s4Root, "dataset", "recorded_solver_config.mat");

instanceId = 1;
sourceModes = ["warm", "cold"];

%% Read existing prepared data
summary = readtable(summaryFile, TextType="string");
config = ecu.s3b.offline_tools.loadStudyConfig(configFile);
chosenRows = zeros(numel(sourceModes), 1);

for modeIndex = 1:numel(sourceModes)
    match = summary.Instance == instanceId & ...
        summary.Split == "training" & ...
        summary.Status == "readable_prepared" & ...
        contains(summary.Recording, "_" + sourceModes(modeIndex) + "_");

    assert(nnz(match) == 1, ...
        "Expected one successful recording for each requested mode.");

    chosenRows(modeIndex) = find(match);
    recordingName = summary.Recording(match);
    readableFile = summary.ReadableFile(match);

    saved = load(readableFile, "record");
    record = saved.record;
    data = ecu.offline_analysis.import_data(record, config);
    ecu.offline_analysis.require_recorded_initialization(data);

    valid = record.solverOutputs.resultValid(:) == 1;
    records = data.Records(valid);

    assert(~isempty(records), "No actual solver results were recorded.");

    selection = struct();
    selection.Recording = recordingName;
    selection.Config = config;
    selection.SourceFile = readableFile;
    selection.Records = records;
    selection.AllRecords = records;
    selection.Preparation = record.preparation;
    selection.JobTiming = record.jobTiming;
    selection.Task2 = record.task2;

    selection.Samples = table( ...
        [records.Index].', ...
        [records.Time_s].', ...
        [records.RecordedStatus].', ...
        repmat("initial_valid_record_pool", numel(records), 1), ...
        VariableNames={'RecordIndex','NativeTime_s','RecordedStatus','Reason'});

    source = dir(readableFile);
    selection.SourceBytes = source.bytes;
    selection.SourceModified = source.datenum;

    selectionFolder = fullfile(analysisRoot, recordingName, "selection");
    if ~isfolder(selectionFolder)
        mkdir(selectionFolder);
    end

    selectionFile = fullfile( ...
        selectionFolder, recordingName + "_selected_records.mat");
    save(selectionFile, "selection", "-v7.3");
end

preview = summary(chosenRows, {'Recording','ReadableFile'});
preview.Mode = sourceModes.';
writetable(preview, fullfile(analysisRoot, "preview_recordings.csv"));

disp(preview)