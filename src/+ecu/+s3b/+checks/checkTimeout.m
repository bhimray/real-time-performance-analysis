function result = checkTimeout(evidence, options)
%CHECKTIMEOUT Validate timing and returned-plan evidence from the separate experiment.
arguments
    evidence (1,1) struct = struct()
    options.OutputFolder (1,1) string = ""
end
result = ecu.s3b.support.newResult("02", evidence, ...
    ["TimeoutMaxTime_s","Heuristic","ElapsedTime_s","Overrun_s","Status","Usability"]);
if result.Status == "blocked"
    result = ecu.s3b.support.publish(result, options.OutputFolder);
    return
end
u = evidence.Usability;
names = {'CandidateExists','FiniteOk','BoxOk','Usable'};

assert(isstruct(u) && all(isfield(u,names)), 'ecu:s3b:Usability', ...
    'Record each usability check, not just a final status.');

finite = isscalar(evidence.ElapsedTime_s) && isfinite(evidence.ElapsedTime_s) && ...
    evidence.ElapsedTime_s >= 0 && isscalar(evidence.Status) && isfinite(evidence.Status);
overrun = max(0,evidence.ElapsedTime_s-evidence.TimeoutMaxTime_s);
expectedUsable = all([u.CandidateExists u.FiniteOk u.BoxOk]);
statusConsistent = true;
if isfield(u,'StatusOk')
    statusOk = ismember(evidence.Status,[0 2 3 7]);
    statusConsistent = isequal(logical(u.StatusOk),statusOk);
    expectedUsable = expectedUsable && statusOk;
end
passed = evidence.TimeoutMaxTime_s == .002 && string(evidence.Heuristic) == "ZERO" && ...
    finite && abs(evidence.Overrun_s-overrun) <= 16*eps(max(1,overrun)) && ...
    statusConsistent && isequal(logical(u.Usable),expectedUsable);
complete = isfield(evidence,'VariantIdentity') && strlength(string(evidence.VariantIdentity)) > 0;
if isfield(evidence,'TimeoutObserved')
    observed = evidence.Status == 7;
    passed = passed && isequal(logical(evidence.TimeoutObserved),observed);
    complete = complete && observed;
end
if isfield(evidence,'SolverTime_s') || isfield(evidence,'SolverOverrun_s')
    assert(all(isfield(evidence,{'SolverTime_s','SolverOverrun_s'})), ...
        'ecu:s3b:TimeoutTiming','Keep native solver time and its overrun together.');
    native = evidence.SolverTime_s;
    passed = passed && isscalar(native) && isfinite(native) && native >= 0 && ...
        abs(evidence.SolverOverrun_s-max(0,native-.002)) <= 16*eps(max(1,native));
end
result.Measurements = evidence;
result = ecu.s3b.support.verdict( ...
    result, ...
    passed, ...
    complete, ...
    'Dedicated 2 ms ZERO variant; usability is measured, not required to be true.');
if passed && ~complete && isfield(evidence,'TimeoutObserved') && ~evidence.TimeoutObserved
    result.Reason = "No timeout stop observed; this case did not exercise the timeout path.";
end
result = ecu.s3b.support.publish(result,options.OutputFolder);
end
