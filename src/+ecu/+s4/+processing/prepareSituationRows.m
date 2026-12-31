function result = prepareSituationRows(data, options)
%PREPARESITUATIONROWS Select Figure 2 points independently for each panel/start.
% Input: identity-bearing label/descriptor table with current_noninactive_count.
% Outputs: plotted records, running medians and explicit panel coverage.
arguments
    data table
    options.Window (1,1) double {mustBeInteger, mustBePositive} = 21
end
fields = ["vx_mps", "obstacle1_distance", "current_noninactive_count", "prediction_error_norm"];
required = ["family", "instance", "recording", "k", "start", "split", "l_needed", "l_needed_status", fields];
assert(all(ismember(required, string(data.Properties.VariableNames))), ...
    'ecu:s4:SituationColumns', 'Missing Figure 2 identity, label or predictor columns.');
assert(isscalar(unique(string(data.family))), ...
    'ecu:s4:SituationFamily', 'Plot one family at a time.');
points = cell(8, 1);
medians = cell(8, 1);
coverage = cell(8, 1);
starts = ["warm", "cold"];
for panel = 1:4
    for mode = 1:2
        index = 2 * panel - 2 + mode;
        group = string(data.start) == starts(mode);
        exact = group & string(data.l_needed_status) == "exact" & isfinite(data.l_needed);
        keep = exact & isfinite(data.(fields(panel)));
        row = data(keep, {'family', 'instance', 'recording', 'k', 'start', 'split'});
        row.Panel = repmat(fields(panel), height(row), 1);
        row.X = data.(fields(panel))(keep);
        row.RequiredIterations = data.l_needed(keep);
        points{index} = row;
        % Smooth only this start's eligible records; activity counts use discrete medians.
        trend = ecu.s4.processing.situationMedian(row.X, row.RequiredIterations, ...
            Window=options.Window, Discrete=(panel == 3));
        trend.Panel = repmat(fields(panel), height(trend), 1);
        trend.Start = repmat(starts(mode), height(trend), 1);
        medians{index} = trend;
        coverage{index} = table(fields(panel), starts(mode), nnz(group), nnz(exact), ...
            nnz(keep), nnz(group & ~exact), nnz(exact & ~keep), ...
            numel(unique(data.instance(keep))), ...
            VariableNames={'Panel', 'Start', 'TotalLabels', 'ExactLabels', 'PlottedRecords', ...
            'ExcludedNonExact', 'ExcludedMissingX', 'IncludedInstances'});
    end
end
result = struct('PlottedRows', vertcat(points{:}), 'Medians', vertcat(medians{:}), ...
    'Coverage', vertcat(coverage{:}), 'MedianWindow', options.Window, ...
    'MedianRule', "A9.1 noninterpolated median; continuous sorted-record windows expand boundary ties; discrete X uses each distinct count.", ...
    'Weighting', "Each eligible record contributes equally; instances are not given equal total weight.");
end
