function result = measureCost(solver, x0, solverInput, reference, options)
    %MEASURECOST Collect the N=1 test cost using existing MATLAB solver calls without solving.
    arguments
        solver
        x0 double
        solverInput double
        reference double
        options.Variant (1,1) struct
        options.AllowSolverMutation (1,1) logical = false
    end
    result = ecu.s3b.support.newResult("cost_measurement", struct(), strings(0,1));
    result.Status = "blocked";
    result.Reason = "Supply the verified N=1 zero-terminal-cost variant and explicitly allow reset/set.";
    if options.AllowSolverMutation

        assert(options.Variant.N == 1 && options.Variant.CondensingN == 1 && ...
            all(options.Variant.TerminalWeight == 0, 'all'), ...
            'ecu:s3b:CostVariant', 'The online solver must not be used for this check.');

        solver.reset();
        solver.set('x', x0, 0);
        solver.set('u', solverInput, 0);
        solver.set('cost_y_ref', reference, 0);
        result.Measurements = options.Variant;
        result.Measurements.MeasuredCost = solver.get_cost();
        result.Measurements.Slack = [solver.get('sl',0); solver.get('su',0)];
        settings = ecu.offline_analysis.solver_options(solver);
        if isfield(settings, 'cost_scaling')
            result.Measurements.CostScaling = settings.cost_scaling;
        end
        result.Status = "inspected";
        result.Reason = "get_cost after reset/set only; solve was not called.";
    end
end
