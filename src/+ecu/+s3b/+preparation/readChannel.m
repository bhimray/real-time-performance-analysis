function signal = readChannel(raw, pathSuffix, options)
    %READCHANNEL Select one original channel with optional name/device qualification.
    arguments
        raw (1,1) struct
        pathSuffix (1,1) string
        options.Name (1,1) string = ""
        options.Device (1,1) string = ""
    end
    match = endsWith(string({raw.Y.Path}), pathSuffix);
    if strlength(options.Name) > 0
        match = match & string({raw.Y.Name}) == options.Name;
    end
    if strlength(options.Device) > 0
        match = match & string({raw.Y.Device}) == options.Device;
    end
    ids = find(match);

    assert(isscalar(ids), 'ecu:s3b:ChannelIdentity', ...
        'Expected one channel ending with %s; found %d.', pathSuffix, numel(ids));

    y = raw.Y(ids);
    time = double(raw.X(y.XIndex).Data(:));
    values = double(y.Data(:));

    assert(numel(time) == numel(values) && ~isempty(time) && ...
        all(isfinite(time)) && all(diff(time) > 0), ...
        'ecu:s3b:ChannelClock', 'Invalid time or sample count for %s.', pathSuffix);

    signal = struct('Time_s', time, 'Values', values, 'RawValues', y.Data(:), ...
        'SourceRows', (1:numel(time)).', 'YIndex', ids, 'XIndex', y.XIndex, ...
        'Device', string(y.Device), 'Path', string(y.Path));
end
