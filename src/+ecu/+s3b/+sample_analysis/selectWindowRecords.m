function selected = selectWindowRecords(records, bounds, count)
%SELECTWINDOWRECORDS Choose distinct nearest native observations across a window.
% No interpolation, timestamp rounding, status-based repair or solver execution.
arguments
    records (:,1) struct
    bounds (1,2) double {mustBeFinite}
    count (1,1) double {mustBeInteger,mustBePositive}
end

assert(bounds(1) < bounds(2), 'ecu:s3b:TimeWindow', 'Provide increasing native bounds.');

inside = [records.Time_s].' >= bounds(1) & [records.Time_s].' <= bounds(2);
records = records(inside);
[times, order] = sort([records.Time_s]);

assert(numel(records) >= count, 'ecu:s3b:TimeWindowShortage', ...
    'Not enough genuine recorded samples in the selected window.');

chosen = zeros(count,1);
last = 0;
targets = linspace(bounds(1),bounds(2),count);
for index = 1:count
    candidates = (last+1):(numel(records)-(count-index));
    [~, nearest] = min(abs(times(candidates)-targets(index)));
    chosen(index) = candidates(nearest);
    last = chosen(index);
end
selected = records(order(chosen));

assert(numel(unique([selected.Index])) == count, ...
    'ecu:s3b:TimeWindowIdentity', 'Selection repeats an original sample ID.');
end
