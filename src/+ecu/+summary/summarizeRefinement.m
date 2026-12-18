function summary = summarizeRefinement(analysisRoot)
%SUMMARIZEREFINEMENT Read saved refinement results; never execute a solver.

files = dir(fullfile(analysisRoot, "*", "run_refinement", ...
    "sample_*", "*", "refinement.mat"));

assert(~isempty(files), "No saved refinement results found.");

template = struct("Recording", "", "Start", "", ...
    "StudyStatus", "", "ReferenceStatus", "", ...
    "SolverStatus", NaN, "Iterations", NaN, ...
    "SolverTime_ms", NaN, "MaxResidual", NaN, "ReadError", "");
trials = repmat(template, numel(files), 1);

for fileIndex = 1:numel(files)
    [sampleFolder, startName] = fileparts(files(fileIndex).folder);
    recordingFolder = fileparts(fileparts(sampleFolder));
    [~, recordingName] = fileparts(recordingFolder);
    trials(fileIndex).Recording = string(recordingName);
    trials(fileIndex).Start = string(startName);

    try
        saved = load(fullfile(files(fileIndex).folder, ...
            files(fileIndex).name), "result");
        result = saved.result;
        trials(fileIndex).StudyStatus = string(result.Status);
        measurement = result.Measurements;

        if isfield(measurement, "ReferenceStatus")
            trials(fileIndex).ReferenceStatus = string(measurement.ReferenceStatus);
        end

        sourceFields = ["Status", "Iterations", "Time_s", "MaxResidual"];
        targetFields = ["SolverStatus", "Iterations", "SolverTime_ms", "MaxResidual"];

        for fieldIndex = 1:numel(sourceFields)
            source = sourceFields(fieldIndex);

            if isfield(measurement, source)
                value = measurement.(source);

                if isnumeric(value) && isscalar(value) && isfinite(value)
                    if source == "Time_s"
                        value = 1000 * value;
                    end

                    trials(fileIndex).(targetFields(fieldIndex)) = double(value);
                end
            end
        end
    catch exception
        trials(fileIndex).ReadError = string(exception.message);
    end
end

trialTable = struct2table(trials);
groups = unique(trialTable(:, ["Recording", "Start"]), "rows");
summary = groups;
summary.SavedSamples = zeros(height(groups), 1);
summary.Status0 = zeros(height(groups), 1);
summary.Status2 = zeros(height(groups), 1);
summary.Status4 = zeros(height(groups), 1);
summary.OtherStatuses = zeros(height(groups), 1);
summary.Resolved = zeros(height(groups), 1);
summary.RefLoose = zeros(height(groups), 1);
summary.Unresolved = zeros(height(groups), 1);
summary.Blocked = zeros(height(groups), 1);
summary.MissingSolverStatus = zeros(height(groups), 1);
summary.ReadErrors = zeros(height(groups), 1);
summary.MedianSQPIterations = nan(height(groups), 1);
summary.MaxSQPIterations = nan(height(groups), 1);
summary.TimingSamples = zeros(height(groups), 1);
summary.SolverTimeMedian_ms = nan(height(groups), 1);
summary.SolverTimeP95_ms = nan(height(groups), 1);
summary.MaxFinalResidual = nan(height(groups), 1);

for groupIndex = 1:height(groups)
    selected = trialTable.Recording == groups.Recording(groupIndex) & ...
        trialTable.Start == groups.Start(groupIndex);
    data = trialTable(selected, :);
    status = data.SolverStatus;
    summary.SavedSamples(groupIndex) = height(data);
    summary.Status0(groupIndex) = nnz(status == 0);
    summary.Status2(groupIndex) = nnz(status == 2);
    summary.Status4(groupIndex) = nnz(status == 4);
    summary.OtherStatuses(groupIndex) = nnz(isfinite(status) & ...
        ~ismember(status, [0 2 4]));
    summary.Resolved(groupIndex) = nnz(data.ReferenceStatus == "resolved");
    summary.RefLoose(groupIndex) = nnz(data.ReferenceStatus == "ref_loose");
    summary.Unresolved(groupIndex) = nnz(data.ReferenceStatus == "unresolved");
    summary.Blocked(groupIndex) = nnz(data.StudyStatus == "blocked");
    summary.MissingSolverStatus(groupIndex) = nnz(~isfinite(status));
    summary.ReadErrors(groupIndex) = nnz(strlength(data.ReadError) > 0);

    iterations = data.Iterations(isfinite(data.Iterations) & data.Iterations >= 0);
    times = data.SolverTime_ms(isfinite(data.SolverTime_ms) & data.SolverTime_ms >= 0);
    residuals = data.MaxResidual(isfinite(data.MaxResidual));

    if ~isempty(iterations)
        summary.MedianSQPIterations(groupIndex) = median(iterations);
        summary.MaxSQPIterations(groupIndex) = max(iterations);
    end

    summary.TimingSamples(groupIndex) = numel(times);

    if ~isempty(times)
        summary.SolverTimeMedian_ms(groupIndex) = median(times);
        summary.SolverTimeP95_ms(groupIndex) = prctile(times, 95);
    end

    if ~isempty(residuals)
        summary.MaxFinalResidual(groupIndex) = max(residuals);
    end
end
end
