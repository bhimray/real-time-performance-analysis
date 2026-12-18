function summary = summarizeDescriptors(analysisRoot)
%SUMMARIZEDESCRIPTORS Summarize saved descriptors without recomputing features.

files = dir(fullfile(analysisRoot, "*", "run_descriptors", "descriptors.mat"));

assert(~isempty(files), "No saved descriptor results found.");

rows = cell(numel(files), 1);

for fileIndex = 1:numel(files)
    recordingFolder = fileparts(files(fileIndex).folder);
    [~, recordingName] = fileparts(recordingFolder);
    row = struct( ...
        "Recording", string(recordingName), ...
        "SavedRows", 0, ...
        "UniqueSamples", NaN, ...
        "DescriptorColumns", 0, ...
        "DS0Features", NaN, ...
        "DS1Features", NaN, ...
        "DS2Features", NaN, ...
        "DS0CompleteRows", NaN, ...
        "DS1CompleteRows", NaN, ...
        "DS2CompleteRows", NaN, ...
        "PreviousUsableSolveRows", NaN, ...
        "ReturnedActivityAvailableRows", NaN, ...
        "ActivitySources", "", ...
        "MissingFeatureDetails", "", ...
        "ReadError", "");

    try
        saved = load(fullfile(files(fileIndex).folder, ...
            files(fileIndex).name), "result");
        measurement = saved.result.Measurements;
        data = measurement.Table;

        assert(istable(data), "Saved descriptor Table is not a MATLAB table.");

        row.SavedRows = height(data);
        row.DescriptorColumns = width(data);
        names = string(data.Properties.VariableNames);

        if ismember("k", names)
            row.UniqueSamples = numel(unique(data.k));
        end

        sets = ["DS0", "DS1", "DS2"];

        for setIndex = 1:numel(sets)
            setName = sets(setIndex);

            if isfield(measurement, "ColumnSets") && ...
                    isfield(measurement.ColumnSets, setName)
                columns = string(measurement.ColumnSets.(setName));
                row.(setName + "Features") = numel(columns);

                % Inspect saved feature values only; do not recompute them.
                if ~isempty(columns) && all(ismember(columns, names))
                    complete = true(height(data), 1);

                    for columnIndex = 1:numel(columns)
                        values = data.(columns(columnIndex));
                        missing = ismissing(values);

                        if isnumeric(values)
                            % Preserve legitimate -Inf log10 residuals.
                            missing = isnan(values);
                        end

                        complete = complete & ~any(missing, 2);
                    end

                    row.(setName + "CompleteRows") = nnz(complete);
                end
            end

            % Prefer an explicit saved completeness flag when available.
            flagName = setName + "Complete";

            if ismember(flagName, names)
                flag = data.(flagName);
                row.(setName + "CompleteRows") = nnz(flag == 1);
            elseif isfield(measurement, "Availability") && ...
                    istable(measurement.Availability) && ...
                    height(measurement.Availability) == height(data) && ...
                    ismember(flagName, string(measurement.Availability.Properties.VariableNames))
                flag = measurement.Availability.(flagName);
                row.(setName + "CompleteRows") = nnz(flag == 1);
            end
        end

        if ismember("last_usable_record_index", names)
            previous = data.last_usable_record_index;
            row.PreviousUsableSolveRows = nnz(isfinite(previous) & previous > 0);
        end

        if ismember("returned_activity_data_available", names)
            row.ReturnedActivityAvailableRows = nnz(data.returned_activity_data_available == 1);
        end

        if ismember("activity_source", names)
            sources = string(data.activity_source);
            sources = sources(~ismissing(sources) & strlength(sources) > 0);
            row.ActivitySources = strjoin(unique(sources), "; ");
        end

        if ismember("MissingFeatures", names)
            details = string(data.MissingFeatures);
            details = details(~ismissing(details) & strlength(details) > 0);
            row.MissingFeatureDetails = strjoin(unique(details), "; ");
        end
    catch exception
        row.ReadError = string(exception.message);
    end

    rows{fileIndex} = row;
end

summary = struct2table(vertcat(rows{:}));
summary = sortrows(summary, "Recording");
end
