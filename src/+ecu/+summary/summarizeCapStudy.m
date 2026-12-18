function summary = summarizeCapStudy(analysisRoot)
%SUMMARIZECAPSTUDY Summarize saved cap studies without solver execution.

files = dir(fullfile(analysisRoot, "*", "offline_tools", ...
    "cap_study", "cap_study.mat"));

assert(~isempty(files), "No saved cap-study results found.");

rows = struct([]);

for fileIndex = 1:numel(files)
    studyFile = fullfile(files(fileIndex).folder, files(fileIndex).name);
    saved = load(studyFile, "result");
    measurements = saved.result.Measurements;

    recordingFolder = fileparts(fileparts(files(fileIndex).folder));
    [~, recordingName] = fileparts(recordingFolder);

    caps = measurements.Caps(:);
    starts = string(measurements.Starts(:));
    sampleCount = numel(measurements.RecordIndices);

    assert(size(measurements.Outputs, 1) == sampleCount && ...
        size(measurements.Outputs, 2) == numel(caps) && ...
        size(measurements.Outputs, 3) == numel(starts), ...
        "Unexpected output dimensions in %s.", studyFile);

    for capIndex = 1:numel(caps)
        for startIndex = 1:numel(starts)
            statuses = nan(sampleCount, 1);
            iterations = nan(sampleCount, 1);
            solverTime_ms = nan(sampleCount, 1);
            savedErrors = 0;

            for sampleIndex = 1:sampleCount
                savedError = string(measurements.Errors( ...
                    sampleIndex, capIndex, startIndex));

                if ~ismissing(savedError) && strlength(savedError) > 0
                    savedErrors = savedErrors + 1;
                    continue
                end

                output = measurements.Outputs{ ...
                    sampleIndex, capIndex, startIndex};

                if ~isstruct(output) || ~isscalar(output)
                    continue
                end

                fields = ["Status", "Iterations", "Time_s"];
                values = nan(1, numel(fields));

                for fieldIndex = 1:numel(fields)
                    fieldName = fields(fieldIndex);

                    if isfield(output, fieldName)
                        value = output.(fieldName);

                        if isnumeric(value) && isscalar(value) && isfinite(value)
                            values(fieldIndex) = double(value);
                        end
                    end
                end

                statuses(sampleIndex) = values(1);
                iterations(sampleIndex) = values(2);
                solverTime_ms(sampleIndex) = 1000 * values(3);
            end

            returned = isfinite(statuses);
            validIterations = iterations(returned & ...
                isfinite(iterations) & iterations >= 0);
            validTimes = solverTime_ms(returned & ...
                isfinite(solverTime_ms) & solverTime_ms >= 0);

            row = struct( ...
                "Recording", string(recordingName), ...
                "Start", starts(startIndex), ...
                "Cap", caps(capIndex), ...
                "RequestedSamples", sampleCount, ...
                "ReturnedSamples", nnz(returned), ...
                "Status0", nnz(statuses == 0), ...
                "Status2", nnz(statuses == 2), ...
                "Status4", nnz(statuses == 4), ...
                "OtherStatuses", nnz(returned & ...
                    ~ismember(statuses, [0 2 4])), ...
                "MissingSamples", nnz(~returned), ...
                "MedianSQPIterations", NaN, ...
                "MaxSQPIterations", NaN, ...
                "TimingSamples", numel(validTimes), ...
                "SolverTimeMedian_ms", NaN, ...
                "SolverTimeP95_ms", NaN, ...
                "SavedErrors", savedErrors);

            if ~isempty(validIterations)
                row.MedianSQPIterations = median(validIterations);
                row.MaxSQPIterations = max(validIterations);
            end

            if ~isempty(validTimes)
                row.SolverTimeMedian_ms = median(validTimes);
                row.SolverTimeP95_ms = prctile(validTimes, 95);
            end

            if isempty(rows)
                rows = row;
            else
                rows(end + 1, 1) = row; %#ok<AGROW>
            end
        end
    end
end

summary = struct2table(rows);
summary = sortrows(summary, ["Recording", "Cap", "Start"]);
end
