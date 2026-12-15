function evidence = mergeCheckEvidence(parts, cohort, checkId)
%MERGECHECKEVIDENCE Assemble indexed saved evidence without changing its measurements.
evidence = struct( ...
    'Metadata', ...
    cohort.Metadata, ...
    'Seed', ...
    cohort.Seed, ...
    'Cohort', ...
    cohort.Policy, ...
    'TestedRecordIds', ...
    strings(0,1));
switch checkId
    case "01"
        evidence.Trials = table();
    case "03"
        evidence.Pairs = repmat(struct( ...
            'Logged', ...
            struct(), ...
            'Replayed', ...
            struct(), ...
            'LoggedCap', ...
            NaN, ...
            'ReplayedCap', ...
            NaN, ...
            'RecordedInitializationComplete', ...
            false, ...
            'CapVerified', ...
            false),0,1);
        evidence.Availability = table();
        evidence.PartialComparison = cell(0,1);
    case "04"
        evidence.Pairs = repmat(struct( ...
            'Full', ...
            {{}}, ...
            'Short', ...
            {{}}),0,1);
    case "05"
        evidence.First = table();
        evidence.Second = table();
    case "09"
        evidence.Statistics = cell(0,1);
        evidence.Statuses = zeros(0,1);
        evidence.Iterations = zeros(0,1);
        evidence.ToleranceRows = zeros(0,4);
        evidence.ToleranceSource = strings(0,1);
    otherwise
        evidence.Residuals = cell(0,1);
        evidence.OnlineStatus = zeros(0,1);
        evidence.ObstacleActive = false(0,1);
end
for index = 1:numel(parts)
    part = parts{index};
    if isempty(part)
        continue
    end
    evidence.TestedRecordIds = [evidence.TestedRecordIds;part.TestedRecordIds];
    switch checkId
        case "01"
            evidence.Trials = [evidence.Trials;part.Trials];
        case "03"
            evidence.Pairs = [evidence.Pairs;part.Pairs];
            evidence.Availability = [evidence.Availability;part.Availability];
            evidence.PartialComparison = [evidence.PartialComparison;part.PartialComparison];
        case "04"
            evidence.Pairs = [evidence.Pairs;part.Pairs];
        case "05"
            evidence.First = [evidence.First;part.First];
            evidence.Second = [evidence.Second;part.Second];
        case "09"
            for field = ["Statistics","Statuses","Iterations","ToleranceRows","ToleranceSource"]
                evidence.(field) = [evidence.(field);part.(field)];
            end
        otherwise
            for field = ["Residuals","OnlineStatus","ObstacleActive"]
                evidence.(field) = [evidence.(field);part.(field)];
            end
    end
end
if checkId == "09" && ~isempty(evidence.ToleranceRows)
    assert(all(evidence.ToleranceRows == evidence.ToleranceRows(1,:),'all'), ...
        'ecu:s3b:ResidualTolerance','Selected runs have different saved stopping tolerances; do not combine them.');
    evidence.Tolerances = evidence.ToleranceRows(1,:);
end
end
