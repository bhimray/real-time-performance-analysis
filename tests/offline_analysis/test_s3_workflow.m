function report = test_s3_workflow(data, onlineSolver, referenceSolver, sample)
%TEST_S3_WORKFLOW Native contract/prefix/refinement checks with caller-owned solvers.
% Data comes from import_data; referenceSolver is one fixed A5 profile.
if nargin<4, sample=42; end
config=data.Config; record=data.Records(sample);
online=ecu.offline_analysis.online_run(record,"warm",onlineSolver,config);
assert(numel(online.Iterates)==online.Iterations+1);
assert(isequal(online.FirstInputs(:,1),record.WarmU(:,1)));
assert(isequal(online.FirstInputs(:,end),online.U(:,1)));
prefix=cell(2,1);
caps=[3 10];
for k=1:2
    cap=caps(k);
    assert(online.Iterations>=cap,'Choose a record that needs at least ten iterations.');
    ecu.offline_analysis.replay_setup(onlineSolver,record,config,cap,"warm"); onlineSolver.solve();
    actual=ecu.offline_analysis.capture_iterate(onlineSolver,config.N);
    prefix{k}=ecu.offline_analysis.compare_iterates(actual,online.Iterates{cap+1});
    assert(prefix{k}.Equal,'Full iterate prefix equality failed.');
end
% Known feasible straight-road fixture, not a claimed recorded observation.
initial=ecu.control.controller_initialization(config); fixture=record;
fixture.X0=initial.x0; fixture.P=initial.P; fixture.InitialIterate=[];
guess=ecu.control.initial_guess(fixture.X0,fixture.P,config);
fixture.WarmX=guess.x; fixture.WarmU=guess.u;
for stage=1:config.N
    [fixture.LowerBounds(:,stage),fixture.UpperBounds(:,stage)]= ...
        ecu.control.constraint_bounds(fixture.P(:,stage),initial.mu,config);
end
known=ecu.offline_analysis.reference_for(fixture,"cold",onlineSolver,referenceSolver,config);
assert(ismember(known.ReferenceStatus,["resolved","ref_loose"]));
z=struct('Record',fixture,'Config',config,'Iterate',known.Reference.FinalIterate);
again=ecu.offline_analysis.refine(z,referenceSolver);
assert(norm((again.FirstInput-known.Reference.FirstInput)./[9000;9000;6000])<=1e-6);
report=struct('Prefix', {prefix},'KnownFixture',known,'Refined',again);
fprintf('PASS: genuine stored iterates, full cap-3/10 prefix equality, known-fixture reference/refinement.\n');
end
