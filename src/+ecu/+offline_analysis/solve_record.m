function output = solve_record(solver, config)
%SOLVE_RECORD Solve once and retain final outputs and outer-SQP statistics.
clock=tic;
solver.solve();
output.CallTime_s=toc(clock); % Host wall time, includes MATLAB/MEX overhead.
output.Status=solver.get('status');
output.Iterations=solver.get('sqp_iter');
output.Cost=solver.get_cost();
output.Time_s=solver.get('time_tot');
output.QpTime_s=solver.get('time_qp_sol');
output.LinearizationTime_s=solver.get('time_lin');
output.X=solver.get('x');
output.U_solver=solver.get('u'); % Stored solver decisions are dimensionless.
output.U=config.input_scale .* output.U_solver; % Public diagnostics use N/Nm.
output.Statistics=solver.get('stat');
output.Residuals=output.Statistics(:,2:5);
output.LowerSlack=zeros(5,config.N); output.UpperSlack=zeros(5,config.N);
for stage=0:config.N-1
    output.LowerSlack(:,stage+1)=solver.get('sl',stage);
    output.UpperSlack(:,stage+1)=solver.get('su',stage);
end
output.Lam0=solver.get('lam',0);
end
