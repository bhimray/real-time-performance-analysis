function readiness = datasetReadiness(dataset)
%DATASETREADINESS Report eligibility counts without fitting any statistical model.
data = ecu.s4.processing.joinDescriptors(dataset);
rows = cell(0,1);
for start = ["warm","cold"]
    for target = ["l_needed","l_needed_plus"]
        for hardOnly = [false true]
            subset = data(string(data.start) == start,:);
            if hardOnly
                subset = subset(subset.l_needed_plus >= 2,:);
            end
            exact = string(subset.(target+"_status")) == "exact" & isfinite(subset.(target));
            columns = string(dataset.ColumnSets.DS2);
            complete = all(isfinite(subset{:,cellstr(columns)}),2);
            fprintf('start %s - target %s: exact %d\n complete %\n', start, target, exact, complete)
            if ismember('ActivityVerified',subset.Properties.VariableNames)
                complete = complete & subset.ActivityVerified;
                fprintf('%s - %s: %d\n %\n', start, target, exact, complete)
            end
            train = string(subset.split) == "training" & exact & complete;
            calibration = string(subset.split) == "calibration" & exact & complete;
            folds = unique(mod(subset.instance(train)-1,5));
            ready = any(train) && any(calibration) && numel(folds) == 5;
            reason = "eligible counts present; statistical fits have not been run";
            if ~ready
                reason = "Needs exact DS2-complete training/calibration rows and all five eligible instance folds.";
            end
            row = table( ...
                start, ...
                target, ...
                hardOnly, ...
                nnz(train), ...
                nnz(calibration), ...
                numel(folds), ...
                nnz(exact & ~complete), ...
                ready, ...
                reason, ...
                'VariableNames', ...
                {'Start','Target','RestrictToLNeededPlusGE2','TrainingRows','CalibrationRows', ...
                'TrainingFoldCount','DescriptorRowsExcluded','HTReadyForFitting','Reason'});
            rows{end+1,1} = row; %#ok<AGROW> % Exactly eight target/start/subset rows.
        end
    end
end
hfRows = cell(0,1);
for start = ["warm","cold"]
    subset = data(string(data.start) == start,:);
    subset = subset(string(subset.ref_status) ~= "unresolved",:);
    complete = all(isfinite(subset{:,cellstr(dataset.ColumnSets.DS1)}),2);
    train = string(subset.split) == "training" & complete;
    calibration = string(subset.split) == "calibration" & complete;
    folds = unique(mod(subset.instance(train)-1,5));
    historyReady = false;
    reason = "Needs finite quality histories, DS1-complete training/calibration rows and five training folds.";
    try
        [quality,charged] = ecu.s4.statistics.qualityGrid(subset,[1 2 4 8 16 32 60]);
        historyReady = all(isfinite(quality),'all') && all(quality >= 0,'all') && ...
            all(isfinite(charged),'all');
    catch exception
        reason = string(exception.message);
    end
    eligible = historyReady && any(train) && any(calibration) && numel(folds) == 5;
    if eligible
        reason = "Eligible counts and quality histories present; statistical fits have not been run.";
    end
    hfRows{end+1,1} = table(start,nnz(train),nnz(calibration),numel(folds), ...
        nnz(~complete),historyReady,eligible,reason, ...
        VariableNames={'Start','TrainingRows','CalibrationRows','TrainingFoldCount', ...
        'DescriptorRowsExcluded','HistoryReady','HFReadyForFitting','Reason'}); %#ok<AGROW>
end
readiness = struct( ...
    'ProcessingSchema', ...
    "Labels, descriptors and processing schema assembled; no processing executed.", ...
    'HT', ...
    vertcat(rows{:}), ...
    'HF', ...
    vertcat(hfRows{:}), ...
    'Scope', ...
    "Family 1 assembled cohort only; inspect manifest, exclusions and required sample coverage.");
end
