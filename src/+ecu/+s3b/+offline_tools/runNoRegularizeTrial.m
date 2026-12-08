function output = runNoRegularizeTrial(record, config, online, solver, options)
%RUNNOREGULARIZETRIAL Solve once from the exact saved online iteration-zero state.
arguments
    record (1,1) struct
    config (1,1) struct
    online (1,1) struct
    solver
    options.AllowSolverExecution (1,1) logical = false
end

assert(options.AllowSolverExecution,'ecu:s3b:ExecutionDisabled','Regularization-test execution is disabled.');

settings = ecu.offline_analysis.solver_options(solver);
verified = ecu.s3b.offline_tools.validateNoRegularizeOptions(settings,config,online);
setup = ecu.offline_analysis.replay_setup( ...
    solver, ...
    record, ...
    config, ...
    200, ...
    online.Initialization.Start);
ecu.offline_analysis.restore_iterate(solver,online.Iterates{1});
solver.set('constr_x0',record.X0);
initial = ecu.offline_analysis.capture_iterate(solver,config.N);

assert(isequaln(orderfields(initial),orderfields(online.Iterates{1})), ...
    'ecu:s3b:NoRegInitialization','Restored test initialization differs from saved online iteration zero.');

output = ecu.offline_analysis.solve_record(solver,config);
output.Record = record;
output.Config = config;
output.Initialization = setup;
output.InitializationMatched = true;
output.SolverOptions = settings;
output.OnlineOptionsVerified = verified;
end
