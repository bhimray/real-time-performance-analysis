function history = get_history(run,sample)
%GET_HISTORY Remove padded rows for one controller record (one-based index).
arguments
    run (1,1) struct
    sample (1,1) double {mustBeInteger,mustBePositive}
end
n = ecu.analysis.get_signal(run,"controller.solver.history_length");
q = ecu.analysis.get_signal(run,"controller.solver.qp_history");
r = ecu.analysis.get_signal(run,"controller.solver.residual_history");
assert(isequal(n.time_s,q.time_s,r.time_s),'History clocks differ.');
assert(sample <= numel(n.time_s),'Sample outside logged run.');
valid = n.values(sample);
assert(valid >= 1 && valid <= size(q.values,1) && valid == floor(valid), ...
    'Invalid history length.');
residuals = reshape(r.values(:,sample),4,[]);
history.time_s = n.time_s(sample);
history.initial_residuals = residuals(:,1);
history.residuals = residuals(:,2:valid);
history.qp_iterations = q.values(2:valid,sample);
history.iteration = 1:(valid-1);
end
