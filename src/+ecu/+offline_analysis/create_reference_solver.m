function solver = create_reference_solver(config, projectRoot, profile, route, allowBuild)
%CREATE_REFERENCE_SOLVER Reuse the common builder with an isolated fallback cache.
arguments
    config (1,1) struct
    projectRoot (1,1) string
    profile (1,1) string {mustBeMember(profile,["reference_mirror","reference_project"])}
    route (1,1) string {mustBeMember(route, ...
        ["baseline","funnel","funnel_robust","funnel_robust_qp200"])} = "baseline"
    allowBuild (1,1) logical = false
end
if route ~= "baseline"
    config.offline_reference_fallback = route;
end
solver = ecu.offline_analysis.create_solver( ...
    config, ...
    projectRoot, ...
    profile, ...
    [], ...
    allowBuild);
end
