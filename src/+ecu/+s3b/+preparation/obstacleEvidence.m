function evidence = obstacleEvidence(records)
%OBSTACLEEVIDENCE Inspect recorded obstacle geometry without solving a problem.
layout = ecu.control.parameter_layout();
count = numel(records);
encounter = false(count,1);
active = false(count,1);
activityAvailable = false(count,1);
minimumMargin = NaN(count,1);
for row = 1:count
    record = records(row);
    parameters = record.P;
    for obstacle = 1:2
        rows = layout.obstacle1;
        if obstacle == 2
            rows = layout.obstacle2;
        end
        geometry = parameters(rows,:);
        valid = all(isfinite(geometry),1) & geometry(3,:) > 0 & geometry(4,:) > 0;
        gap = abs(parameters(layout.s,:) - geometry(1,:));
        encounter(row) = encounter(row) || any(valid & gap <= geometry(4,:));
    end
    if isempty(record.RecordedX)
        continue
    end
    lastStage = min([size(record.RecordedX,2),size(parameters,2),size(record.LowerBounds,2)]);
    for stage = 2:lastStage
        state = record.RecordedX(:,stage);
        if ~all(isfinite(state)) || ~all(isfinite(parameters(:,stage)))
            continue
        end
        values = ecu.control.constraint_expressions(state,parameters(:,stage));
        margins = values(4:5) - record.LowerBounds(4:5,stage);
        if ~all(isfinite(margins))
            continue
        end
        activityAvailable(row) = true;
        minimumMargin(row) = min([minimumMargin(row);margins],[],'omitnan');
        active(row) = active(row) || any(margins <= 1e-4);
        if size(record.RecordedLowerSlack,2) >= stage
            active(row) = active(row) || any(record.RecordedLowerSlack(4:5,stage) > 1e-6);
        end
    end
end
evidence = table( ...
    encounter, ...
    active, ...
    activityAvailable, ...
    minimumMargin, ...
    'VariableNames', ...
    {'HorizonEncounter','ObstacleActive','ActivityAvailable','MinimumMargin'});
end
