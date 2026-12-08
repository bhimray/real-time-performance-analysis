function summary = summarizeReference(analysisRoot)
%SUMMARIZEREFERENCE Summarize saved MIRROR/PROJECT results without execution.

variants = ["reference_mirror", "reference_project"];
template = struct("Recording", "", "Variant", "", "Start", "", ...
    "ReferenceStatus", "", "Route", "", "StudyStatus", "", ...
    "SolverStatus", NaN, "Iterations", NaN, "Time_ms", NaN, ...
    "Residual", NaN, "Error", "");
trials = repmat(template, 0, 1);

for variantIndex = 1:numel(variants)
    variant = variants(variantIndex);
    files = dir(fullfile(analysisRoot, "*", "run_reference", ...
        variant, "sample_*", "*", "references.mat"));

    for fileIndex = 1:numel(files)
        [sampleFolder, folderStart] = fileparts(files(fileIndex).folder);
        recordingFolder = fileparts(fileparts(fileparts(sampleFolder)));
        [~, recordingName] = fileparts(recordingFolder);
        base = template;
        base.Recording = string(recordingName);
        base.Variant = upper(erase(variant, "reference_"));
        base.Start = string(folderStart);

        try
            saved = load(fullfile(files(fileIndex).folder, ...
                files(fileIndex).name), "result");
            base.StudyStatus = string(saved.result.Status);
            measurement = saved.result.Measurements;

            if ~isfield(measurement, "Outputs") || isempty(measurement.Outputs)
                base.Error = "Saved study contains no reference outputs.";
                trials(end + 1, 1) = base; %#ok<AGROW>
                continue
            end

            starts = string(measurement.Starts(:));

            for startIndex = 1:numel(starts)
                for sampleIndex = 1:size(measurement.Outputs, 1)
                    row = base;
                    row.Start = starts(startIndex);

                    if isfield(measurement, "Errors")
                        row.Error = string(measurement.Errors(sampleIndex, startIndex));
                    end

                    output = measurement.Outputs{sampleIndex, startIndex};

                    if isstruct(output) && isscalar(output)
                        if isfield(output, "ReferenceStatus")
                            row.ReferenceStatus = string(output.ReferenceStatus);
                        end

                        if isfield(output, "Route")
                            row.Route = string(output.Route);
                        end

                        % Only accepted Reference is summarized; continuation
                        % and from-start attempts are not counted as extra samples.
                        if isfield(output, "Reference") && ...
                                isstruct(output.Reference) && isscalar(output.Reference)
                            reference = output.Reference;
                            sources = ["Status", "Iterations", "Time_s", "MaxResidual"];
                            targets = ["SolverStatus", "Iterations", "Time_ms", "Residual"];

                            for fieldIndex = 1:numel(sources)
                                if isfield(reference, sources(fieldIndex))
                                    value = reference.(sources(fieldIndex));

                                    if isnumeric(value) && isscalar(value) && isfinite(value)
                                        if sources(fieldIndex) == "Time_s"
                                            value = 1000 * value;
                                        end

                                        row.(targets(fieldIndex)) = double(value);
                                    end
                                end
                            end
                        end
                    end

                    trials(end + 1, 1) = row; %#ok<AGROW>
                end
            end
        catch exception
            base.Error = string(exception.message);
            trials(end + 1, 1) = base; %#ok<AGROW>
        end
    end
end

assert(~isempty(trials), "No saved MIRROR or PROJECT reference results found.");

data = struct2table(trials);
summary = unique(data(:, ["Recording", "Variant", "Start"]), "rows");
countFields = ["SavedEntries", "Resolved", "RefLoose", "Unresolved", ...
    "OtherReferenceStatus", "Status0", "Status2", "Status4", ...
    "OtherSolverStatus", "MissingAcceptedSolverStatus", "Blocked", ...
    "SavedErrors", "TimingSamples"];
statFields = ["MedianSQPIterations", "MaxSQPIterations", ...
    "SolverTimeMedian_ms", "SolverTimeP95_ms", "MaxFinalResidual"];

for name = countFields
    summary.(name) = zeros(height(summary), 1);
end

for name = statFields
    summary.(name) = nan(height(summary), 1);
end

for groupIndex = 1:height(summary)
    selected = data.Recording == summary.Recording(groupIndex) & ...
        data.Variant == summary.Variant(groupIndex) & ...
        data.Start == summary.Start(groupIndex);
    group = data(selected, :);
    status = group.SolverStatus;
    refStatus = group.ReferenceStatus;
    summary.SavedEntries(groupIndex) = height(group);
    summary.Resolved(groupIndex) = nnz(refStatus == "resolved");
    summary.RefLoose(groupIndex) = nnz(refStatus == "ref_loose");
    summary.Unresolved(groupIndex) = nnz(refStatus == "unresolved");
    summary.OtherReferenceStatus(groupIndex) = nnz(~ismember( ...
        refStatus, ["resolved", "ref_loose", "unresolved"]));
    summary.Status0(groupIndex) = nnz(status == 0);
    summary.Status2(groupIndex) = nnz(status == 2);
    summary.Status4(groupIndex) = nnz(status == 4);
    summary.OtherSolverStatus(groupIndex) = nnz(isfinite(status) & ...
        ~ismember(status, [0 2 4]));
    summary.MissingAcceptedSolverStatus(groupIndex) = nnz(~isfinite(status));
    summary.Blocked(groupIndex) = nnz(group.StudyStatus == "blocked");
    summary.SavedErrors(groupIndex) = nnz(~ismissing(group.Error) & ...
        strlength(group.Error) > 0);
    iterations = group.Iterations(isfinite(group.Iterations) & group.Iterations >= 0);
    times = group.Time_ms(isfinite(group.Time_ms) & group.Time_ms >= 0);
    residuals = group.Residual(isfinite(group.Residual));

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
