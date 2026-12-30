function relocate_cache_metadata(root, oldRoot)
files = dir(fullfile(root, '**', '*.mat'));
for k = 1:numel(files)
    file = fullfile(files(k).folder, files(k).name);
    values = load(file);
    [values, changed] = updateValue(values, oldRoot, root);
    if changed
        save(file, '-struct', 'values');
        fprintf('Updated MAT paths: %s\n', file);
    end
end
end
function [value, changed] = updateValue(value, oldRoot, newRoot)
changed = false;
if ischar(value) || isstring(value)
    next = strrep(value, oldRoot, newRoot);
    next = strrep(next, strrep(oldRoot, '\', '/'), strrep(newRoot, '\', '/'));
    changed = ~isequal(value,next); value = next;
elseif isstruct(value)
    names = fieldnames(value);
    for k = 1:numel(value)
        for j = 1:numel(names)
            [value(k).(names{j}), hit] = updateValue(value(k).(names{j}),oldRoot,newRoot);
            changed = changed || hit;
        end
    end
elseif iscell(value)
    for k = 1:numel(value)
        [value{k}, hit] = updateValue(value{k},oldRoot,newRoot);
        changed = changed || hit;
    end
end
end
