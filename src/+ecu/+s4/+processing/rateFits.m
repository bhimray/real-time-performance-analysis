function artifact = rateFits(dataset, options)
%RATEFITS Fit the longest valid warm-history tail ending at min(L,60).
arguments
    dataset (1,1) struct
    options.OutputFolder (1,1) string = ""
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
    if labels.status_online(row) == 4
        endpoint = min(endpoint, labels.n_iter_online(row)-1); % why ?
    end
    if endpoint < 1 || ~isfinite(endpoint) % if no iteration happens
        reason(row) = "no_positive_executed_iterate";
        continue
    end
    error = labels{row,cellstr("eps_"+string(0:60))}; % input quality
    residual = labels{row,cellstr("rdiag_"+string(0:60))}; % multiplier residual
    activity = labels{row,cellstr("obs_"+string(0:60))}; % constraint violation
    if isfinite(error(1)) && error(1) > 0 && isfinite(error(2))
        firstRatio(row) = error(2)/error(1); % why we need this ?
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
    if endpoint-beginning+1 < 4
        reason(row) = "fewer_than_four_tail_points";
        continue
    end
    iteration = (beginning:endpoint).';
    design = [ones(size(iteration)), iteration];
    target = [log(error(iteration+1)).', log(residual(iteration+1)).'];
    coefficient = design\target;
    fitted = design*coefficient;
    total = sum((target-mean(target,1)).^2,1);
    r2 = 1-sum((target-fitted).^2,1)./total;
    qError(row) = exp(coefficient(2,1));
    qResidual(row) = exp(coefficient(2,2));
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
artifact = struct( ...
    'Fits', ...
    fits, ...
    'Availability', ...
    nnz(reason == "fitted")/max(1,count), ...
    'ErrorQuantiles', ...
    ecu.s4.statistics.quantile(qError,[0.05 0.5 0.95]), ...
    'ResidualQuantiles', ...
    ecu.s4.statistics.quantile(qResidual,[0.05 0.5 0.95]));
ecu.s4.support.saveArtifact(options.OutputFolder, "rate_fits", artifact);
end
