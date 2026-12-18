function iterates = read_logged_iterates(raw, incoming, sample, config)
%READ_LOGGED_ITERATES Unpack genuine recorded SQP history using stage dimensions.
% No solve or reconstruction of intermediate solver values occurs.
iterates = {};
if ~isfield(raw, 'iterateHistory') || ~raw.iterateHistory.Available
    return
end
history = raw.iterateHistory;
assert(isequal(history.Time_s(:), raw.horizon.Time_s(:)), ...
    'ecu:offline:IterateClock', 'Logged iterate clock differs from frozen inputs.');
count = history.Length(sample);
if count == 0
    return
end
assert(isstruct(incoming) && isscalar(incoming) && ...
    all(isfield(incoming, {'x', 'u', 'pi', 'lam', 'sl', 'su', 'z'})), ...
    'ecu:offline:IterateLayout', 'Full incoming stage layout is required.');
assert(all(cellfun(@isempty, incoming.z)), ...
    'ecu:offline:IterateLayout', 'Recorded full-iterate contract requires nz=0.');
fields = ["x", "u", "pi", "lam", "sl", "su"];
iterates = cell(count, 1);
for iteration = 1:count
    iterate = incoming;
    for field = fields
        dimensions = cellfun(@numel, incoming.(field));
        values = history.(field)(:, iteration, sample);
        assert(sum(dimensions) == numel(values), ...
            'ecu:offline:IterateLayout', 'Logged %s dimension mismatch.', field);
        offset = 0;
        for stage = 1:numel(dimensions)
            width = dimensions(stage);
            iterate.(field){stage} = reshape( ...
                values(offset + (1:width)), size(incoming.(field){stage}));
            offset = offset + width;
        end
    end
    assert(numel(iterate.x) == config.N + 1 && numel(iterate.u) == config.N, ...
        'ecu:offline:IterateLayout', 'Logged stage count differs from configuration.');
    iterates{iteration} = iterate;
end
end
