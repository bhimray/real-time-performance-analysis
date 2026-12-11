function verify_initial_conditions(variables,cfg)
if isfinite(cfg.RoadId)
    check(cfg.RoadIdPath,cfg.RoadId,0);
end
for i=1:height(cfg.Tuning)
    check(cfg.Tuning.Path(i),cfg.Tuning.Value(i),cfg.Tuning.Tolerance(i));
end
for i=1:height(cfg.StateChecks)
    check(cfg.StateChecks.Path(i),cfg.StateChecks.Value(i),cfg.StateChecks.Tolerance(i));
end
    function check(path,expected,tolerance)
        v=invoke(variables,'FindVariable',char(path));
        actual=double(get(v,'ValueConverted'));
        assert(isscalar(actual)&&isfinite(actual)&&abs(actual-expected)<=tolerance, ...
            'Initial condition mismatch: %s',char(path));
    end
end
