function summary = summarizeLabels(analysisRoot)
%SUMMARIZELABELS Summarize saved label tables without executing analysis.

files = dir(fullfile(analysisRoot, "*", "run_labels", "labels.mat"));

assert(~isempty(files), "No saved label results found.");

rows = cell(0, 1);

for fileIndex = 1:numel(files)
    recordingFolder = fileparts(files(fileIndex).folder);
    [~, recordingName] = fileparts(recordingFolder);
    saved = load(fullfile(files(fileIndex).folder, files(fileIndex).name), "result");
    measurement = saved.result.Measurements;
    tables = measurement.Tables;
    labelTable = table();

    for sampleIndex = 1:numel(tables)
        if istable(tables{sampleIndex}) && ~isempty(tables{sampleIndex})
            labelTable = [labelTable; tables{sampleIndex}]; %#ok<AGROW>
        end
    end

    if isempty(labelTable)
        warning("ecu:summary:NoLabels", ...
            "No saved label rows for %s.", recordingName);
        continue
    end

    starts = unique(string(labelTable.start));

    for startIndex = 1:numel(starts)
        selected = string(labelTable.start) == starts(startIndex);
        data = labelTable(selected, :);
        required = double(data.l_needed);
        positiveRequired = double(data.l_needed_plus);
        hit = isfinite(required) & required >= 0;
        positiveHit = isfinite(positiveRequired) & positiveRequired >= 0;
        refStatus = string(data.ref_status);
        status = double(data.status_online);
        row = struct( ...
            "Recording", string(recordingName), ...
            "Start", starts(startIndex), ...
            "LabelRows", height(data), ...
            "UniqueSamples", numel(unique(data.k)), ...
            "OnlineStatus0", nnz(status == 0), ...
            "OnlineStatus2", nnz(status == 2), ...
            "OnlineStatus4", nnz(status == 4), ...
            "ReferenceResolved", nnz(refStatus == "resolved"), ...
            "ReferenceLoose", nnz(refStatus == "ref_loose"), ...
            "ReferenceUnresolved", nnz(refStatus == "unresolved"), ...
            "OtherReferenceStatus", nnz(~ismember(refStatus, ...
                ["resolved", "ref_loose", "unresolved"])), ...
            "Hits", nnz(hit), ...
            "InitialIterateHits", nnz(required == 0), ...
            "NoFiniteLabel", nnz(~hit), ...
            "PositiveIterationHits", nnz(positiveHit), ...
            "MedianRequiredSQPIterations", NaN, ...
            "MaxRequiredSQPIterations", NaN, ...
            "MedianPositiveRequiredSQPIterations", NaN);

        if any(hit)
            row.MedianRequiredSQPIterations = median(required(hit));
            row.MaxRequiredSQPIterations = max(required(hit));
        end

        if any(positiveHit)
            row.MedianPositiveRequiredSQPIterations = median(positiveRequired(positiveHit));
        end

        rows{end + 1, 1} = row; %#ok<AGROW>
    end
end

assert(~isempty(rows), "No nonempty saved label tables found.");

summary = struct2table(vertcat(rows{:}));
summary = sortrows(summary, ["Recording", "Start"]);
end
