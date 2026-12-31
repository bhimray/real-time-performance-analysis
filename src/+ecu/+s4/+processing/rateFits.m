function artifact = rateFits(dataset, options)
%RATEFITS Fit the longest valid warm-history tail ending at min(L,60).
arguments
    dataset (1,1) struct
    options.OutputFolder (1,1) string = ""
    options.DisplaySummary (1,1) logical = true
end
labels = dataset.Labels;
labels = labels(string(labels.start) == "warm",:); % only warm start data
count = height(labels);
first = nan(count,1);
last = nan(count,1);
qError = nan(count,1);
qResidual = nan(count,1);
r2Error = nan(count,1);
r2Residual = nan(count,1);
firstRatio = nan(count,1);
reason = strings(count,1);
for row = 1:count
    endpoint = min(labels.n_iter_online(row),60); %sqp iteration for l-needed
    %For solver status 4, exclude the final iteration:
    if labels.status_online(row) == 4
        endpoint = min(endpoint, labels.n_iter_online(row)-1);
    end
    if endpoint < 1 || ~isfinite(endpoint) % if no iteration happens
        reason(row) = "no_positive_executed_iterate";
        continue
    end
    error = labels{row,cellstr("eps_"+string(0:60))}; % input quality
    residual = labels{row,cellstr("rdiag_"+string(0:60))}; % multiplier residual
    activity = labels{row,cellstr("obs_"+string(0:60))}; % constraint violation
    if isfinite(error(1)) && error(1) > 0 && isfinite(error(2))
        firstRatio(row) = error(2)/error(1); % why we need this ? as requirements of e(1)/e(0): first ratio
    end
    eligible = isfinite(error) & error > 1e-12 & ...
        isfinite(residual) & residual > 0 & isfinite(activity);
    if ~eligible(endpoint+1)
        reason(row) = "invalid_tail_endpoint";
        continue
    end
    beginning = endpoint;
    while beginning > 1 && eligible(beginning) && ...
            activity(beginning) == activity(endpoint+1)
        beginning = beginning-1;
    end
    first(row) = beginning;
    last(row) = endpoint;
    %At least four tail points are required.
    if endpoint-beginning+1 < 4
        reason(row) = "fewer_than_four_tail_points";
        continue
    end
    iteration = (beginning:endpoint).';
    design = [ones(size(iteration)), iteration];
    target = [log(error(iteration+1)).', log(residual(iteration+1)).']; %target
    coefficient = design\target;% coefficient
    fitted = design*coefficient; %fitting
    total = sum((target-mean(target,1)).^2,1); % variation in recorded value

    %%
    %R²=1 Perfect exponential fit
    %R²=0.9 Strong fit over the selected tail
    %R² near 0 exponential fit explains little of the variation
    r2 = 1-sum((target-fitted).^2,1)./total;

    qError(row) = exp(coefficient(2,1)); % slope qe (fitted)
    qResidual(row) = exp(coefficient(2,2)); % slope qr (fitted)
    r2Error(row) = r2(1);
    r2Residual(row) = r2(2);
    reason(row) = "fitted";
end
fits = [labels(:,{'instance','recording','k','split'}), ...
    table( ...
        first, ...
        last, ...
        qError, ...
        qResidual, ...
        r2Error, ...
        r2Residual, ...
        firstRatio, ...
        reason)];
% Retain family and basin evidence alongside every fitted or excluded record.
fits.family = repmat("F1",count,1); % Current S4 runner is Family 1.
if ismember('family',labels.Properties.VariableNames)
    fits.family = string(labels.family);
end
fits.basin_flag = nan(count,1);
if ismember('basin_flag',labels.Properties.VariableNames)
    fits.basin_flag = double(labels.basin_flag);
end
artifact = struct( ...
    'Fits', ...
    fits, ...
    'Availability', ...
    nnz(reason == "fitted")/max(1,count), ...
    'ErrorQuantiles', ...
    ecu.s4.statistics.quantile(qError,[0.05 0.5 0.95]), ...
    'ResidualQuantiles', ...
    ecu.s4.statistics.quantile(qResidual,[0.05 0.5 0.95]));
% Summaries expose availability, percentile rates and exclusions without refitting.
summary = ecu.s4.processing.summarizeRateFits(fits);
artifact.FitSummary = summary.FitSummary;
artifact.MetricSummary = summary.MetricSummary;
artifact.ExclusionSummary = summary.ExclusionSummary;
ecu.s4.support.saveArtifact(options.OutputFolder, "rate_fits", artifact);
if options.DisplaySummary
    fprintf('\nRate-fit availability: warm starts, per family\n');
    disp(artifact.FitSummary);
    fprintf('Rate distributions: input error, residual, first-step ratio and fit quality\n');
    disp(artifact.MetricSummary);
    fprintf('Excluded records: reasons retained; shares use all warm rows in each family\n');
    disp(artifact.ExclusionSummary);
    fprintf('qError and qResidual are tail rates; firstRatio is eps_1 / eps_0.\n');
    fprintf('Per-record paired values, fitted windows and R-squared remain in Fits.\n');
end
end
