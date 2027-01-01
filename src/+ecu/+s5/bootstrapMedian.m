function [ci,draws] = bootstrapMedian(values,trajectory)
%BOOTSTRAPMEDIAN Resample whole trajectories with replacement per A9.1.
% Sorted rank ceil(n/2) gives the prescribed noninterpolated median.
ci = [NaN NaN];
draws = nan(2000,1);
if isempty(values)
    return
end
[values,order] = sort(values(:));
[~,~,id] = unique(trajectory(order));
n = max(id);
% A single trajectory provides no between-trajectory uncertainty estimate.
if n < 2
    return
end
stream = RandStream('mt19937ar','Seed',20261116);
idx = randi(stream,n,n,2000);
weights = full(sparse(idx(:),repelem((1:2000)',n),1,n,2000));
cumulative = cumsum(weights(id,:),1);
valid = cumulative(end,:) > 0;
[~,rank] = max(cumulative(:,valid) >= ceil(cumulative(end,valid)/2),[],1);
draws(valid) = values(rank);
if all(valid)
    sorted = sort(draws);
    ci = sorted([50 1950])';
end
end
