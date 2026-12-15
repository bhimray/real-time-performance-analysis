function validateRouteOptions(settings, route, config)
%VALIDATEROUTEOPTIONS Reject a saved/generated solver from a different route.
arguments
    settings (1,1) struct
    route (1,1) string
    config (1,1) struct = struct()
end
expected = settings;
if route ~= "baseline"
    expected.hpipm_mode = 'BALANCE'; % Pinned AcadosOcpOptions default.
    if isfield(config,'qp_max_iter')
        expected.qp_solver_iter_max = config.qp_max_iter;
    end
end
expected = ecu.offline_analysis.apply_reference_fallback(expected,route);
if route == "baseline"
    expected.globalization = 'MERIT_BACKTRACKING';
end
names = ["globalization","hpipm_mode","qp_solver_iter_max"];
for name = names
    assert(isfield(settings,name) && isequaln(settings.(name),expected.(name)), ...
        'ecu:s4:FallbackOptions', 'Actual solver option %s differs from route %s.', name, route);
end
end
