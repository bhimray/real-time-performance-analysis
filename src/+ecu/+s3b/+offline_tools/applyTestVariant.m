function result = applyTestVariant(ocp, specification)
    %APPLYTESTVARIANT Apply only verified isolated-test option overrides.
    % The factory calls this only on a separate test build, never the online OCP.
    result = ocp;
    names = fieldnames(specification.Options);
    allowed = {'timeout_max_time','timeout_heuristic','regularize_method','qp_solver_cond_N'};

    assert(all(ismember(names, allowed)), 'ecu:s3b:VariantOptions', ...
        'Unsupported test option: verify installed source before adding overrides.');

    for k = 1:numel(names)
        result.solver_options.(names{k}) = specification.Options.(names{k});
    end
end
