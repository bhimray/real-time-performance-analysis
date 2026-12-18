function [labels, history] = make_labels(warm, cold)
%MAKE_LABELS Calculate warm and cold labels for one saved reference event.
% Read stored online SQP iterates. No solver calls or file writes occur here.
% A cold-only call supports S4 sweeps using exactly the existing label rules.
if isempty(warm)
    settings = struct('InputScale', [9000;9000;6000], ...
        'ErrorTarget', 0.01, 'LastIteration', 60);

    assert(cold.Online.Initialization.Start == "cold", ...
        'ecu:s4:ColdLabel', 'The single-start input must be a genuine cold result.');

    [label, coldHistory] = label_start(cold, settings, NaN);
    labels = struct2table(label);
    history = struct('cold', coldHistory);
    return
end
assert(warm.Online.Initialization.Start == "warm" && ...
    cold.Online.Initialization.Start == "cold", 'Pass the warm and cold results in that order.');
assert(isequaln(warm.Online.Record, cold.Online.Record) && ...
    isequaln(warm.Online.Config, cold.Online.Config), ...
    'The warm and cold results must come from the same recorded problem.');

settings.InputScale = [9000; 9000; 6000];
settings.ErrorTarget = 0.01;
settings.LastIteration = 60;
basinFlag = compare_basins(warm.Reference, cold.Reference, settings.InputScale);

[warmLabel, warmHistory] = label_start(warm, settings, basinFlag);
[coldLabel, coldHistory] = label_start(cold, settings, basinFlag);
labels = struct2table([warmLabel; coldLabel]);
history = struct('warm', warmHistory, 'cold', coldHistory);
end

function [label, history] = label_start(result, settings, basinFlag)
online = result.Online;
record = online.Record;
reference = result.Reference;
last = min(online.Iterations, settings.LastIteration);
sqp_iter = (0:settings.LastIteration).';
count = numel(sqp_iter);
epsilon = NaN(count, 1);
rdiag = NaN(count, 1);
obs = NaN(count, 1);

hasReference = ismember(result.ReferenceStatus, ["resolved", "ref_loose"]) && ...
    ~isempty(reference) && all(isfinite(reference.FirstInput));
observed = online.IterationIndex >= 0 & online.IterationIndex <= last;
observedIterations = online.IterationIndex(observed);
if hasReference
    scaledDifference = (online.FirstInputs(:, observed) - reference.FirstInput) ./ settings.InputScale;
    epsilon(observedIterations + 1) = vecnorm(scaledDifference, 2, 1);
end
for column = reshape(find(observed), 1, [])
    obs(online.IterationIndex(column) + 1) = obstacle_state(online.Iterates{column}, record);
end

% Fixed diagnostic scales are all one. Preserve gaps in the saved statistics.
stats = online.Statistics;
valid = ismember(stats(:,1), observedIterations) & all(isfinite(stats(:,2:5)), 2);
if online.Status == 4
    % On QP failure the final statistics row has no evaluated outer residual.
    valid = valid & stats(:,1) ~= online.Iterations;
end
rdiag(stats(valid,1) + 1) = max(abs(stats(valid,2:5)), [], 2);
history = table(sqp_iter, epsilon, rdiag, obs);

label.k = record.Index;
label.t = record.Time_s;
label.start = online.Initialization.Start;
label.status_online = online.Status;
label.n_iter_online = online.Iterations;
label.converged_online = online.Status == 0;
label.ref_status = result.ReferenceStatus;
label.ref_route = result.Route;
label.refine_moved = result.RefineMoved;
label.branch = result.Branch;
label.eps_kind = "";
[label.l_needed, label.l_needed_status, label.no_hit_reason] = ...
    first_hit(epsilon, last, 0, online.Status, settings);
[label.l_needed_plus, label.l_needed_plus_status, label.no_hit_reason_plus] = ...
    first_hit(epsilon, last, 1, online.Status, settings);
label.basin_flag = basinFlag;
label.side_1 = NaN;
label.side_2 = NaN;
label.branch_id = "";
label.weakly_active = NaN;
label.J_ref = NaN;
label.uref_1 = NaN;
label.uref_2 = NaN;
label.uref_3 = NaN;

if hasReference
    label.eps_kind = "external";
    if ismember(result.Branch, ["same", "by_continuation"])
        label.eps_kind = "inst";
    end
    sides = reference.Metadata.PassingSides;
    label.side_1 = sides(1);
    label.side_2 = sides(2);
    rows = reference.Metadata.Rows;
    activeRows = find(ismember(rows.State, ["at_bound", "violated"]));
    label.branch_id = join(string(sides), ",") + "|" + join(string(activeRows.'), ",");
    label.weakly_active = double(reference.Metadata.WeaklyActive);
    label.J_ref = reference.Cost;
    label.uref_1 = reference.FirstInput(1);
    label.uref_2 = reference.FirstInput(2);
    label.uref_3 = reference.FirstInput(3);
end
end

function [iteration, status, reason] = first_hit(epsilon, last, first, onlineStatus, settings)
iteration = NaN;
status = "unresolved";
reason = "";
if ~isfinite(epsilon(1)), return; end
if first == 1 && last == 0 && onlineStatus == 0 && epsilon(1) <= settings.ErrorTarget
    iteration = 1;
    status = "exact";
    return
end

for j = first:last
    if ~isfinite(epsilon(j+1)), return; end
    if epsilon(j+1) <= settings.ErrorTarget
        iteration = j;
        status = "exact";
        return
    end
end

iteration = last;
status = "lower_bound";
if last == settings.LastIteration
    reason = "limit60";
elseif onlineStatus == 0
    reason = "stopped_converged";
elseif onlineStatus == 3
    reason = "stopped_min_step";
else
    reason = "stopped_failed";
end
end

function state = obstacle_state(iterate, record)
% A9.8 uses stages 1 through N. This OCP has obstacle rows at stages 0
% through N-1 and no terminal obstacle row, so use internal stages 1:N-1.
state = NaN;
if isempty(iterate), return; end
state = 0;
for column = 2:size(record.LowerBounds, 2)
    x = iterate.x{column};
    sl = iterate.sl{column};
    su = iterate.su{column};
    if isempty(x) || numel(sl) < 5 || numel(su) < 5
        state = NaN;
        return
    end
    h = ecu.control.constraint_expressions(x, record.P(:, column));
    upper = record.UpperBounds(4:5, column);
    finiteUpper = upper < 1e14; % Same inactive upper-side convention as reference_metadata.
    margin = [h(4:5) - record.LowerBounds(4:5, column); upper(finiteUpper) - h(3 + find(finiteUpper))];
    upperSlack = su(4:5);
    slack = [sl(4:5); upperSlack(finiteUpper)];
    if any(~isfinite([margin; slack]))
        state = NaN;
        return
    end
    if any(margin < -1e-4 | slack > 1e-6)
        state = 2;
    elseif any(abs(margin) <= 1e-4)
        state = max(state, 1);
    end
end
end

function flag = compare_basins(warm, cold, inputScale)
flag = NaN;
if isempty(warm) || isempty(cold), return; end
inputDifference = norm((warm.FirstInput - cold.FirstInput) ./ inputScale);
sidesDiffer = any(warm.Metadata.PassingSides ~= cold.Metadata.PassingSides);
costDifference = abs(warm.Cost - cold.Cost);
costScale = max(abs([warm.Cost, cold.Cost]));
flag = double(inputDifference > 0.05 || sidesDiffer || costDifference > 0.01 * costScale);
end
