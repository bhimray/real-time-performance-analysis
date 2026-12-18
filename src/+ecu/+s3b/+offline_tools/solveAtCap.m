function result = solveAtCap(record, start, solver, config, cap)
    %SOLVEATCAP Collect genuine iterates at a requested cap using existing setup/solve/capture routines.
    if cap == 200
        result = ecu.offline_analysis.online_run(record, start, solver, config);
        return
    end
    setup = ecu.offline_analysis.replay_setup(solver, record, config, cap, start);
    initial = ecu.offline_analysis.capture_iterate(solver, config.N);
    result = ecu.offline_analysis.solve_record(solver, config);
    last = result.Iterations;
    if result.Status == 4
        last = max(0, last - 1);
    end
    result.Iterates = cell(last + 1, 1);
    result.Iterates{1} = initial;
    for iteration = 1:last
        if iteration == result.Iterations
            result.Iterates{iteration + 1} = ecu.offline_analysis.capture_iterate(solver, config.N);
        else
            result.Iterates{iteration + 1} = ecu.offline_analysis.capture_iterate(solver, config.N, iteration);
        end
    end
    result.Initialization = setup;
    result.Record = record;
    result.Config = config;
    result.Cap = cap;
end
