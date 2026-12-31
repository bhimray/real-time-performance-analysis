function artifact = summarizeTable1(labels, options)
%SUMMARIZETABLE1 Compare warm/cold required-iteration labels for S4 Table 1.
% Input: saved Labels table. Output: three presentation tables, printed by default.
% Exact labels define iteration quantiles; all cohort rows define percentages.
arguments
    labels table
    options.Cohort (1,1) string {mustBeMember(options.Cohort, ...
        ["development", "training", "calibration"])} = "development"
    options.DisplaySummary (1,1) logical = true
    options.OutputFolder (1,1) string = ""
end
required = ["family", "split", "start", "l_needed", "l_needed_plus", ...
    "l_needed_status", "l_needed_plus_status", "no_hit_reason", ...
    "no_hit_reason_plus", "branch", "basin_flag"];
assert(all(ismember(required, string(labels.Properties.VariableNames))), ...
    'ecu:s4:Table1Columns', 'Table 1 requires the saved label/status/reason/branch/basin columns.');
assert(all(ismember(string(labels.split), ["training", "calibration"])) && ...
    all(ismember(string(labels.start), ["warm", "cold"])), ...
    'ecu:s4:Table1Cohort', 'Use declared development labels with warm/cold starts.');
if options.Cohort ~= "development"
    labels = labels(string(labels.split) == options.Cohort, :);
end
assert(~isempty(labels), 'ecu:s4:Table1Empty', 'The selected cohort has no labels.');
assert(isnumeric(labels.basin_flag) || islogical(labels.basin_flag), ...
    'ecu:s4:Table1Basin', 'Expected numeric basin flags: 0, 1 or NaN.');
assert(all(ismember(labels.basin_flag, [0 1]) | isnan(labels.basin_flag)), ...
    'ecu:s4:Table1Basin', 'Unexpected basin flag value; do not merge it into unflagged.');
families = unique(string(labels.family), 'stable');
iterationTables = cell(numel(families), 1);
labelTables = cell(numel(families), 1);
evidenceTables = cell(numel(families), 1);
for family = 1:numel(families)
    data = labels(string(labels.family) == families(family), :);
    % Place both target definitions beside each other for warm and cold starts.
    iterationTables{family} = iterationSummary(data, families(family), options.Cohort);
    labelTables{family} = labelSummary(data, families(family), options.Cohort);
    evidenceTables{family} = evidenceSummary(data, families(family), options.Cohort);
end
artifact = struct('Table1A', vertcat(iterationTables{:}), ...
    'Table1B', vertcat(labelTables{:}), 'Table1C', vertcat(evidenceTables{:}), ...
    'Cohort', options.Cohort, ...
    'Definitions', "Needed = l_needed (iteration zero allowed); NeededPlus = l_needed_plus (positive iterations).", ...
    'Denominators', "All percentages use every label of the same family/start/cohort. Quantiles use finite exact labels only.", ...
    'QuantileRule', "A9.1: sorted value at ceil(p*n), without interpolation.");
if options.DisplaySummary
    fprintf('\nS4 Table 1 | cohort: %s\n', options.Cohort);
    fprintf('%s\n', artifact.Definitions);
    fprintf('Table 1A: required SQP iterations; median/P90/max use exact labels only.\n');
    disp(artifact.Table1A);
    fprintf('Table 1B: label statuses and no-hit reasons, count (%% of all labels).\n');
    disp(artifact.Table1B);
    fprintf('Table 1C: branch and basin evidence, count (%% of all labels).\n');
    disp(artifact.Table1C);
    fprintf('%s\n', artifact.Denominators);
    fprintf('No-hit reasons apply only to lower-bound labels; exact/unresolved are reported as statuses.\n');
end
% Save only this named presentation summary; source labels and v1_processing stay intact.
ecu.s4.support.saveArtifact(options.OutputFolder, "table1_" + options.Cohort, artifact);
end

function result = iterationSummary(data, family, cohort)
metrics = ["Total labelled records"; "Exact records"; "Confirmed zero-count share"; ...
    "Median iterations"; "90th-percentile iterations"; "Maximum iterations"];
units = ["records"; "records"; "% of all records"; "iterations"; "iterations"; "iterations"];
values = NaN(6, 4);
starts = ["warm", "warm", "cold", "cold"];
targets = ["l_needed", "l_needed_plus", "l_needed", "l_needed_plus"];
for column = 1:4
    selected = data(string(data.start) == starts(column), :);
    count = height(selected);
    exact = string(selected.(targets(column) + "_status")) == "exact";
    counts = double(selected.(targets(column)));
    assert(all(isfinite(counts(exact)) & counts(exact) >= 0 & ...
        counts(exact) == fix(counts(exact))), ...
        'ecu:s4:Table1Exact', 'Exact labels must have finite nonnegative integer counts.');
    % A9.1 quantiles use only exact labels, without interpolation or censor substitution.
    quantiles = ecu.s4.statistics.quantile(counts(exact), [0.5 0.9 1]);
    zeroPercent = NaN;
    if count > 0
        zeroPercent = 100 * nnz(exact & counts == 0) / count;
    end
    values(:, column) = [count; nnz(exact); zeroPercent; quantiles(:)];
end
result = table(repmat(family, 6, 1), repmat(cohort, 6, 1), metrics, units, ...
    values(:, 1), values(:, 2), values(:, 3), values(:, 4), ...
    VariableNames={'Family', 'Cohort', 'Statistic', 'Unit', ...
    'WarmNeeded', 'WarmNeededPlus', 'ColdNeeded', 'ColdNeededPlus'});
end

function result = labelSummary(data, family, cohort)
sections = strings(0, 1);
categories = strings(0, 1);
values = strings(0, 4);
fields = ["l_needed_status", "l_needed_plus_status", "no_hit_reason", "no_hit_reason_plus"];
for section = 1:2
    columns = fields(2 * section - 1:2 * section);
    if section == 1
        categoriesHere = unique(["exact"; "lower_bound"; "unresolved"; ...
            categoryValues(data.(columns(1))); categoryValues(data.(columns(2)))], 'stable');
    else
        % A9.5 defines no-hit reasons for lower bounds, not exact/unresolved labels.
        firstBounds = string(data.l_needed_status) == "lower_bound";
        plusBounds = string(data.l_needed_plus_status) == "lower_bound";
        firstReasons = noHitValues(data.(columns(1)));
        plusReasons = noHitValues(data.(columns(2)));
        categoriesHere = unique(["limit60"; "stopped_converged"; "stopped_min_step"; ...
            "stopped_failed"; firstReasons(firstBounds); plusReasons(plusBounds)], 'stable');
    end
    for category = categoriesHere.'
        starts = ["warm", "warm", "cold", "cold"];
        sources = columns([1 2 1 2]);
        cells = strings(1, 4);
        for column = 1:4
            selected = string(data.start) == starts(column);
            denominator = nnz(selected);
            source = categoryValues(data.(sources(column)));
            if section == 2
                targets = ["l_needed", "l_needed_plus", "l_needed", "l_needed_plus"];
                selected = selected & string(data.(targets(column) + "_status")) == "lower_bound";
                source = noHitValues(data.(sources(column)));
            end
            cells(column) = countPercent(nnz(selected & source == category), denominator);
        end
        names = ["Label status", "No-hit reason"];
        sections(end + 1, 1) = names(section); %#ok<AGROW>
        categories(end + 1, 1) = category; %#ok<AGROW>
        values(end + 1, :) = cells; %#ok<AGROW>
    end
end
result = table(repmat(family, numel(categories), 1), repmat(cohort, numel(categories), 1), ...
    sections, categories, values(:, 1), values(:, 2), values(:, 3), values(:, 4), ...
    VariableNames={'Family', 'Cohort', 'Section', 'Category', ...
    'WarmNeeded', 'WarmNeededPlus', 'ColdNeeded', 'ColdNeededPlus'});
end

function result = evidenceSummary(data, family, cohort)
branch = categoryValues(data.branch);
basin = repmat("Unavailable", height(data), 1);
basin(data.basin_flag == 0) = "Unflagged (0)";
basin(data.basin_flag == 1) = "Flagged (1)";
categories = [unique(branch); "Flagged (1)"; "Unflagged (0)"; "Unavailable"];
branchCount = numel(unique(branch));
sections = [repmat("Branch", branchCount, 1); repmat("Basin flag", 3, 1)];
values = strings(numel(categories), 2);
starts = ["warm", "cold"];
for row = 1:numel(categories)
    source = branch;
    if row > branchCount
        source = basin;
    end
    for column = 1:2
        selected = string(data.start) == starts(column);
        values(row, column) = countPercent(nnz(selected & source == categories(row)), nnz(selected));
    end
end
result = table(repmat(family, numel(categories), 1), repmat(cohort, numel(categories), 1), ...
    sections, categories, values(:, 1), values(:, 2), ...
    VariableNames={'Family', 'Cohort', 'Section', 'Category', 'Warm', 'Cold'});
end

function values = noHitValues(input)
values = string(input);
values(ismissing(values) | strlength(values) == 0) = "Missing lower-bound reason";
end

function values = categoryValues(input)
values = string(input);
values(ismissing(values) | strlength(values) == 0) = "None recorded";
end

function text = countPercent(count, denominator)
if denominator == 0
    text = string(sprintf('%d (n/a)', count));
else
    text = string(sprintf('%d (%.1f%%)', count, 100 * count / denominator));
end
end
