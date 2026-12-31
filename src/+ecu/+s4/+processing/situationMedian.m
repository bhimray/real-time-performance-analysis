function trend = situationMedian(x, y, options)
%SITUATIONMEDIAN Record-weighted, tie-safe running median or discrete-X median.
% Continuous windows expand to include all ties at their boundaries. Quantiles
% use A9.1 ceil(0.5*n), without interpolation; output retains actual window sizes.
arguments
    x (:,1) double
    y (:,1) double
    options.Window (1,1) double {mustBeInteger, mustBePositive} = 21
    options.Discrete (1,1) logical = false
end
assert(numel(x) == numel(y) && all(isfinite(x)) && all(isfinite(y)), ...
    'ecu:s4:SituationMedianInput', 'Pass equally sized finite X/Y vectors.');
assert(mod(options.Window, 2) == 1, 'ecu:s4:SituationMedianWindow', 'Use an odd running-window size.');
[x, order] = sort(x);
y = y(order);
[locations, first] = unique(x, 'first');
[~, last] = unique(x, 'last');
values = NaN(numel(locations), 1);
counts = zeros(numel(locations), 1);
lower = NaN(numel(locations), 1);
upper = lower;
half = (options.Window - 1) / 2;
for row = 1:numel(locations)
    left = first(row);
    right = last(row);
    if ~options.Discrete
        center = floor((left + right) / 2);
        left = max(1, center - half);
        right = min(numel(x), center + half);
        % Equal-X records cannot be arbitrarily included/excluded by their row order.
        left = find(x == x(left), 1, 'first');
        right = find(x == x(right), 1, 'last');
    end
    values(row) = ecu.s4.statistics.quantile(y(left:right), 0.5);
    counts(row) = right - left + 1;
    lower(row) = x(left);
    upper(row) = x(right);
end
trend = table(locations, values, counts, lower, upper, ...
    VariableNames={'X', 'MedianIterations', 'WindowRows', 'XLower', 'XUpper'});
end
