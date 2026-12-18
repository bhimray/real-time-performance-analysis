function records = attachGateEvidence(records, config)
%ATTACHGATEEVIDENCE Classify returned logged obstacle rows without solver calls.
% Preserve the five-state stage layout and A9 margin/slack thresholds.
for index = 1:numel(records)
    record = records(index);
    active = [];
    reason = "Incomplete returned obstacle states, slacks, parameters or bounds.";
    valid = isequal(size(record.RecordedX), [config.nx, config.N + 1]) && ...
        isequal(size(record.P), [config.np, config.N + 1]) && ...
        isequal(size(record.RecordedLowerSlack), [5, config.N]) && ...
        isequal(size(record.RecordedUpperSlack), [5, config.N]) && ...
        isequal(size(record.LowerBounds), [5, config.N]) && ...
        isequal(size(record.UpperBounds), [5, config.N]);
    if valid
        states = strings(2, config.N);
        for stage = 1:config.N
            values = ecu.control.constraint_expressions( ...
                record.RecordedX(:, stage), record.P(:, stage));
            lower = values(4:5) - record.LowerBounds(4:5, stage);
            upper = record.UpperBounds(4:5, stage) - values(4:5);
            sl = record.RecordedLowerSlack(4:5, stage);
            su = record.RecordedUpperSlack(4:5, stage);
            finiteUpper = record.UpperBounds(4:5, stage) < 1e14;
            finite = isfinite(lower) & isfinite(sl) & ...
                (~finiteUpper | (isfinite(upper) & isfinite(su)));
            atBound = (abs(lower) <= 1e-4 & sl <= 1e-6) | ...
                (finiteUpper & abs(upper) <= 1e-4 & su <= 1e-6);
            violated = lower < -1e-4 | sl > 1e-6 | ...
                (finiteUpper & (upper < -1e-4 | su > 1e-6));
            states(:, stage) = "invalid";
            states(finite, stage) = "inactive";
            states(finite & atBound, stage) = "at_bound";
            states(finite & violated, stage) = "violated";
        end
        if all(states ~= "invalid", 'all')
            active = any(states ~= "inactive", 'all');
            reason = "Logged returned X/slacks and frozen P/bounds; A9 row thresholds.";
        end
    end
    if isfield(record, 'LoggedObstacleActive') && ~isempty(record.LoggedObstacleActive)
        if ~isempty(active)
            assert(isequal(record.LoggedObstacleActive, active), ...
                'ecu:s4:LoggedActivityConflict', ...
                'Supplied logged activity differs from returned-plan evidence.');
        end
    else
        records(index).LoggedObstacleActive = active;
    end
    if ~isfield(record, 'LoggedIterates')
        records(index).LoggedIterates = {};
    end
    hasIterates = isfield(record, 'LoggedIterates') && ...
        iscell(record.LoggedIterates) && numel(record.LoggedIterates) > 1;
    records(index).GateEvidence = struct( ...
        'ObstacleActivityAvailable', ~isempty(records(index).LoggedObstacleActive), ...
        'ObstacleActivityReason', reason, ...
        'LoggedIteratesAvailable', hasIterates, ...
        'LoggedIteratesReason', ...
        "Requires genuine full SQP iterates; residual/QP histories are insufficient.");
end
end
