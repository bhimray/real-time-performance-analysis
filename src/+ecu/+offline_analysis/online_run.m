function output = online_run(record, start, solver, config)
%ONLINE_RUN One cap-200 solve with genuine intermediate iterates 0:L.
% Pass a dedicated solver created with store_iterates=true. No cap-sweep
% reconstruction is used. Timing in Output is desktop timing, not target time.
setup=ecu.offline_analysis.replay_setup(solver,record,config,200,start);
initial=ecu.offline_analysis.capture_iterate(solver,config.N);
output=ecu.offline_analysis.solve_record(solver,config);
L=output.Iterations;
if output.Status == 4
    L=max(0,L-1); % A failed QP increments sqp_iter without producing an iterate.
end
output.Iterates=cell(L+1,1); output.Iterates{1}=initial;
output.FirstInputs=NaN(config.nu,L+1);
output.FirstInputs(:,1)=config.input_scale .* initial.u{1};
for iteration=1:L
    if iteration==L
        iterate=ecu.offline_analysis.capture_iterate(solver,config.N);
    else
        iterate=ecu.offline_analysis.capture_iterate(solver,config.N,iteration);
    end
    output.Iterates{iteration+1}=iterate;
    output.FirstInputs(:,iteration+1)=config.input_scale .* iterate.u{1};
end
output.IterationIndex=0:L;
output.Initialization=setup;
output.Record=record; output.Config=config;
output.Scope="Recorded warm initialization may be incomplete; generated offline iterates are complete.";
end
