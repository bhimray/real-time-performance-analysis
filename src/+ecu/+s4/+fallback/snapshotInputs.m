function snapshot = snapshotInputs(files)
%SNAPSHOTINPUTS Record file identity for later comparison freshness checks.
files = unique(string(files(:)),'stable');
bytes = nan(numel(files),1);
modified = bytes;
for index = 1:numel(files)
    entry = dir(files(index));
    if isscalar(entry)
        bytes(index) = entry.bytes;
        modified(index) = entry.datenum;
    end
end
snapshot = table( ...
    files, ...
    bytes, ...
    modified, ...
    'VariableNames', ...
    {'File','Bytes','Modified'});
end
