function result = quantile(values, probabilities)
%QUANTILE A9.1 ceil(p*n)-th order statistic, without interpolation.
values = sort(values(isfinite(values)));
result = nan(size(probabilities));
if ~isempty(values)
    index = max(1, ceil(probabilities*numel(values)));
    result = reshape(values(index), size(probabilities));
end
end
