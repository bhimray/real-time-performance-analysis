function result = reference_solve(record, start, solver, config, iterate)
%REFERENCE_SOLVE One pinned reference solve; never switch fallback per record.
% iterate is optional and contains an OFFLINE-computed complete initialization.
settings=ecu.offline_analysis.solver_options(solver);
assert(strcmp(settings.hessian_approx,'EXACT') && ...
    ismember(string(settings.regularize_method),["MIRROR","PROJECT"]) && ...
    ismember(string(settings.globalization),["MERIT_BACKTRACKING","FUNNEL_L1PEN_LINESEARCH"]) && ...
    settings.nlp_solver_max_iter==500 && settings.eval_residual_at_max_iter, ...
    'Supply a generated reference_mirror/reference_project solver.');
assert(all([settings.nlp_solver_tol_stat settings.nlp_solver_tol_eq ...
    settings.nlp_solver_tol_ineq settings.nlp_solver_tol_comp]<=1e-10), ...
    'Reference tolerances must be at most 1e-10.');
setup=ecu.offline_analysis.replay_setup(solver,record,config,500,start);
if nargin>=5
    ecu.offline_analysis.restore_iterate(solver,iterate);
    solver.set('constr_x0',record.X0);
end
result=ecu.offline_analysis.solve_record(solver,config);
result.FinalIterate=ecu.offline_analysis.capture_iterate(solver,config.N);
result.FinalResiduals=solver.get('residuals');
maximum=max(abs(result.FinalResiduals(:)));
result.ReferenceStatus="unresolved";
% Nonfinite/failing solves cannot be certified from a possibly stale buffer.
if all(isfinite([result.FinalResiduals(:);result.X(:);result.U(:);result.Cost])) && ismember(result.Status,[0 2])
    if maximum<=1e-10, result.ReferenceStatus="resolved";
    elseif maximum<=1e-8, result.ReferenceStatus="ref_loose";
    end
end
result.MaxResidual=maximum;
result.FirstInput=result.U(:,1);
result.SolverOptions=settings;
result.NonzeroQpStatusFraction=NaN;
if size(result.Statistics,1)>1 && size(result.Statistics,2)>=6
    result.NonzeroQpStatusFraction=mean(result.Statistics(2:end,6)~=0);
end
result.Initialization=setup;
result.Record=record; result.Config=config;
result.Metadata=ecu.offline_analysis.reference_metadata(result,record,config);
end
