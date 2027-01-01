function result = solve(job, cap, evaluate, handles)
%SOLVE Restore a complete job, execute once and optionally compute A9 labels.
cfg = handles.Config;
solver = handles.Online;
if evaluate
    assert(cap == 200, 'Labels require a cap-200 evaluation.');
    online = ecu.offline_analysis.online_run(job, "warm", solver, cfg);
    plan = online.Iterates{end};
else
    ecu.offline_analysis.replay_setup(solver, job, cfg, cap, "warm");
    online = ecu.offline_analysis.solve_record(solver, cfg);
    plan = ecu.offline_analysis.capture_iterate(solver, cfg.N);
end
result.Job = job;
result.Cap = cap;
result.Status = online.Status;
result.Iterations = online.Iterations;
result.Plan = plan;
result.Input = online.U(:,1);
result.Finite = true;
for field = string(fieldnames(plan))'
    values = plan.(field);
    result.Finite = result.Finite && all(cellfun(@(v) all(isfinite(v(:))), values));
end
tol = 1e-6 * cfg.input_scale;
result.InBox = all(online.U >= job.InputLowerBounds - tol & ...
    online.U <= job.InputUpperBounds + tol, 'all');
result.Usable = result.Finite && result.InBox && ismember(online.Status,[0 2 3 7]);
result.Activity = NaN;
if result.Usable
    % Use the existing scaled row states at constrained internal stages.
    online.FinalIterate = plan;
    metadata = ecu.offline_analysis.reference_metadata(online, job, cfg);
    rows = metadata.Rows;
    states = rows.State(rows.Stage > 0 & startsWith(rows.Name,"obstacle"));
    if ~isempty(states) && ~any(states == "invalid")
        result.Activity = double(any(states ~= "inactive")) + double(any(states == "violated"));
    end
end
if ~evaluate
    return
end
% Preserve both S3b starts for the basin check. Only warm drives the plant.
warm = ecu.offline_analysis.reference_for(job, "warm", solver, handles.Reference, cfg, online);
cold = ecu.offline_analysis.reference_for(job, "cold", solver, handles.Reference, cfg);
[labels, history] = ecu.offline_analysis.make_labels(warm, cold);
result.Label = labels(1,:);
result.Curve = history.warm;
result.Online = online;
result.Reference = warm.Reference;
result.ColdLabel = labels(2,:);
end
