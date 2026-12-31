function [total, counts, reason] = compareActivityRows(previous, current)
%COMPAREACTIVITYROWS Count state transitions for identical constraint-row keys.
% Inputs: Stage/Name/Side/State tables. Outputs: total and four group counts;
% unavailable comparisons return NaN with a reason, never a zero change count.
total = NaN;
counts = NaN(1, 4);
reason = "";
if isempty(previous) || isempty(current)
    reason = "No complete preceding/current activity table.";
    return
end
keys = {'Stage', 'Name', 'Side'};
assert(all(ismember([keys, {'State'}], previous.Properties.VariableNames)) && ...
    all(ismember([keys, {'State'}], current.Properties.VariableNames)), ...
    'ecu:s4:ActivityColumns', 'Activity tables require Stage, Name, Side and State.');
if height(unique(previous(:, keys))) ~= height(previous) || ...
        height(unique(current(:, keys))) ~= height(current)
    reason = "Duplicate constraint-row identities.";
    return
end
[found, order] = ismember(current(:, keys), previous(:, keys));
if height(previous) ~= height(current) || ~all(found)
    reason = "Constraint-row identities differ between consecutive solves.";
    return
end
oldState = string(previous.State(order));
newState = string(current.State);
allowed = ["inactive", "at_bound", "violated"];
if ~all(ismember(oldState, allowed) & ismember(newState, allowed))
    reason = "A constraint row has unavailable activity.";
    return
end
names = string(current.Name);
groups = {["obstacle 1", "obstacle 2"], ["vy", "yaw rate"], "road", ["Fx", "Fy", "Mz"]};
assert(all(ismember(names, [groups{:}])), ...
    'ecu:s4:ActivityGroups', 'An unrecognized constraint group requires an explicit mapping.');
changed = oldState ~= newState;
total = nnz(changed);
for group = 1:4
    counts(group) = nnz(changed & ismember(names, groups{group}));
end
end
