function settings = apply_reference_fallback(settings, route)
%APPLY_REFERENCE_FALLBACK Apply only the selected A5 campaign fallback options.
% Accept an options struct or AcadosOcpOptions; baseline leaves it unchanged.
arguments
    settings
    route (1,1) string {mustBeMember(route, ...
        ["baseline","funnel","funnel_robust","funnel_robust_qp200"])}
end
if route == "baseline"
    return
end
settings.globalization = 'FUNNEL_L1PEN_LINESEARCH';
if contains(route,"robust")
    settings.hpipm_mode = 'ROBUST';
end
if route == "funnel_robust_qp200"
    settings.qp_solver_iter_max = 200;
end
end
