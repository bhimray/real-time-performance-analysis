function summary = summaryOnlineReplay(analysisRoot)
%SUMMARIZEONLINEREPLAY Summarize saved results without calling a solver.

arguments
    analysisRoot (1,1) string
end

files = dir(fullfile( ...
    analysisRoot, ...
    "*", ...
    "run_online_replay", ...
    "sample_000001", ...
    "online_replay.mat"));

assert(~isempty(files), "No saved online replay results found.");

template = struct( ...
    "Recording", "", ...
    "Start", "", ...
    "RequestedSamples", NaN, ...
    "ReturnedSamples", NaN, ...
    "Status0", NaN, ...
    "Status2", NaN, ...
    "Status4", NaN, ...
    "OtherStatuses", NaN, ...
    "MissingSamples", NaN, ...
    "MedianIterations", NaN, ...
    "MaxIterations", NaN, ...
    "TimingSamples", NaN, ...
    "SolverTimeP05_ms", NaN, ...
    "SolverTimeMedian_ms", NaN, ...
    "SolverTimeP95_ms", NaN, ...
    "WallTimeMedian_ms", NaN, ...
    "SavedErrors", NaN, ...
    "Error", "");

rows = repmat(template, 0, 1);
fields = ["Status", "Iterations", "Time_s", "CallTime_s"];

for fileIndex = 1:numel(files)
    file = fullfile(files(fileIndex).folder, files(fileIndex).name);
    recordingFolder = fileparts(fileparts(files(fileIndex).folder));
    [~, recordingName] = fileparts(recordingFolder);

    try
        saved = load(file, "result");
        result = saved.result;
        m = result.Measurements;
        starts = string(m.Starts(:));
        sampleCount = numel(m.RecordIndices);

        assert(string(result.CheckId) == "online_replay", ...
            "Expected an online_replay result.");
        assert(iscell(m.Outputs) && ...
            isequal(size(m.Outputs), [sampleCount, numel(starts)]) && ...
            isequal(size(m.Errors), size(m.Outputs)), ...
            "Saved output/error dimensions do not match sample/start identities.");

        for startIndex = 1:numel(starts)
            row = template;
            row.Recording = string(recordingName);
            row.Start = starts(startIndex);
            row.RequestedSamples = sampleCount;

            values = NaN(sampleCount, numel(fields));
            errors = string(m.Errors(:, startIndex));

            for sampleIndex = 1:sampleCount
                output = m.Outputs{sampleIndex, startIndex};

                if strlength(errors(sampleIndex)) > 0 || ...
                        ~isstruct(output) || ~isscalar(output)
                    continue
                end

                for fieldIndex = 1:numel(fields)
                    name = fields(fieldIndex);

                    if isfield(output, name)
                        value = output.(name);

                        if isnumeric(value) && isreal(value) && ...
                                isscalar(value) && isfinite(value)
                            values(sampleIndex, fieldIndex) = value;
                        end
                    end
                end
            end

            status = values(:, 1);
            valid = isfinite(status);

            row.ReturnedSamples = nnz(valid);
            row.Status0 = nnz(status == 0);
            row.Status2 = nnz(status == 2);
            row.Status4 = nnz(status == 4);
            row.OtherStatuses = nnz(valid & ~ismember(status, [0 2 4]));
            row.MissingSamples = sampleCount - nnz(valid);
            row.SavedErrors = nnz(strlength(errors) > 0);

            iterations = values(valid, 2);
            iterations = iterations(isfinite(iterations) & iterations >= 0);

            if ~isempty(iterations)
                row.MedianIterations = median(iterations);
                row.MaxIterations = max(iterations);
            end

            solverTime = values(valid, 3);
            solverTime = 1000 * solverTime( ...
                isfinite(solverTime) & solverTime >= 0);
            row.TimingSamples = numel(solverTime);

            if ~isempty(solverTime)
                percentiles = prctile(solverTime, [5 50 95]);
                row.SolverTimeP05_ms = percentiles(1);
                row.SolverTimeMedian_ms = percentiles(2);
                row.SolverTimeP95_ms = percentiles(3);
            end

            wallTime = values(valid, 4);
            wallTime = 1000 * wallTime( ...
                isfinite(wallTime) & wallTime >= 0);

            if ~isempty(wallTime)
                row.WallTimeMedian_ms = median(wallTime);
            end

            messages = unique(errors(strlength(errors) > 0));
            row.Error = strjoin(messages, " / ");

            rows(end+1, 1) = row; %#ok<AGROW>
        end

    catch exception
        row = template;
        row.Recording = string(recordingName);
        row.Error = string(exception.identifier) ...
            + ": " + string(exception.message);

        rows(end+1, 1) = row; %#ok<AGROW>
    end
end

summary = struct2table(rows);
end