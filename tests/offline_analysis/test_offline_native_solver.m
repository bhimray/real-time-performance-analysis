function test_offline_native_solver(data, solver)
%TEST_OFFLINE_NATIVE_SOLVER Check a supplied dedicated offline acados solver.
% data must be imported with ecu.offline_analysis.import_data. Solver creation
% stays with the caller so the test cannot accidentally build a different OCP.
% This mutates/resets the supplied solver. It does not certify target timing.
first=ecu.offline_analysis.run(data,solver,SampleIndices=1,Caps=[1 3],Starts=["warm","cold"]);
assert(all(strlength(first.Summary.Error)==0),'Native solve/collection failed.');
again=ecu.offline_analysis.run(data,solver,SampleIndices=1,Caps=1);
assert(strlength(again.Trials(1).Error)==0);
assert(isequaln(first.Trials(1).Output.X,again.Trials(1).Output.X), ...
    'Trajectory changed on repeat after reset. Inspect persistent solver state.');
assert(isequaln(first.Trials(1).Output.U,again.Trials(1).Output.U));
disp(first.Summary);
fprintf('PASS: native API and repeat-after-reset trajectory check.\n');
end
