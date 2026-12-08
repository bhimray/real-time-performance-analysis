function tests = testS3bObjectives
    tests = functiontests(localfunctions);
end

function testAllChecksBlockMissingEvidence(testCase)
    names = ["checkCapTermination","checkTimeout","checkReplayEquality", ...
        "checkPrefixEquality","checkLabelReproducibility","checkFailureHandling", ...
        "checkCostValue","checkCostateSign","checkResidualMapping", ...
        "checkReferenceCoverage","checkPlantInvariant","checkReferenceSpeed", ...
        "checkReferenceContraction","checkRegularizationNeutrality"];
    for name = names
        result = feval("ecu.s3b.checks." + name, struct());
        verifyEqual(testCase, result.Status, "blocked");
        verifyEqual(testCase, result.OutputFile, "");
    end
end

function testCapFailuresAndCoverage(testCase)
    id = repelem("r" + string((1:10).'), 3);
    cap = repmat([1;3;10],10,1);
    t = table(id,cap,cap,2*ones(30,1),true(30,1), ...
        'VariableNames',{'RecordId','Cap','Iterations','Status','NeedsMore'});
    t = [t; table("converged",200,2,0,false,'VariableNames',t.Properties.VariableNames)];
    result = ecu.s3b.checks.checkCapTermination(struct('Trials',t));
    verifyEqual(testCase,result.Status,"passed");
    t.Status(1)=0;
    result = ecu.s3b.checks.checkCapTermination(struct('Trials',t));
    verifyEqual(testCase,result.Status,"failed");
end

function testReplayAndPrefixesUseExistingComparator(testCase)
    e = cohort(5);
    z = iterate();
    p = struct('Logged',z,'Replayed',z,'LoggedCap',10,'ReplayedCap',10, ...
        'RecordedInitializationComplete',true);
    e.Pairs = repmat(p,20,1);
    result=ecu.s3b.checks.checkReplayEquality(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Pairs(1).RecordedInitializationComplete=false;
    result=ecu.s3b.checks.checkReplayEquality(e);
    verifyEqual(testCase,result.Status,"unverified");
    p = struct('Full',{repmat({z},11,1)},'Short',{{repmat({z},4,1),repmat({z},11,1)}});
    e.Pairs=repmat(p,20,1);
    result=ecu.s3b.checks.checkPrefixEquality(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Pairs(1).Short{1}{2}.u{1}(1)=1;
    result=ecu.s3b.checks.checkPrefixEquality(e);
    verifyEqual(testCase,result.Status,"failed");
end

function testLabelsNeedCompleteRecordsNotMatchingEmptyOutputs(testCase)
    e=cohort(5);
    e.First=table(); e.Second=table();
    result=ecu.s3b.checks.checkLabelReproducibility(e);
    verifyEqual(testCase,result.Status,"unverified");
    e.First=table(repelem(e.Metadata.RecordId,2),repmat(["warm";"cold"],20,1), ...
        repmat("unresolved",40,1),'VariableNames',{'RecordId','start','ref_status'});
    e.Second=e.First;
    result=ecu.s3b.checks.checkLabelReproducibility(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Second.ref_status(1)="resolved";
    result=ecu.s3b.checks.checkLabelReproducibility(e);
    verifyEqual(testCase,result.Status,"failed");
end

function testPhysicalCostAndCostateSign(testCase)
    e=struct('PhysicalY',[2;3],'PhysicalReference',[0;0],'PhysicalW',diag([4,5]), ...
        'MeasuredCost',30.5,'CostScaling',[1,1],'N',1,'CondensingN',1, ...
        'TerminalWeight',0,'Slack',0,'VariantIdentity',"synthetic",'UnitsEvidence',"physical");
    result=ecu.s3b.checks.checkCostValue(e);
    verifyEqual(testCase,result.Status,"passed");
    e.MeasuredCost=31;
    result=ecu.s3b.checks.checkCostValue(e);
    verifyEqual(testCase,result.Status,"failed");
    e=struct('Steps',1e-3*ones(10,5),'StateScale',ones(1,5), ...
        'PlusCost',0.002*ones(10,5),'MinusCost',-0.002*ones(10,5), ...
        'LowerMultipliers',2*ones(10,5),'UpperMultipliers',zeros(10,5), ...
        'ActiveSetsEqual',true(10,5));
    result=ecu.s3b.checks.checkCostateSign(e);
    verifyEqual(testCase,result.Status,"passed");
    e.LowerMultipliers=-e.LowerMultipliers;
    result=ecu.s3b.checks.checkCostateSign(e);
    verifyEqual(testCase,result.Status,"failed");
end

function testTimeoutDoesNotRequireUsableResult(testCase)
    e=struct('TimeoutMaxTime_s',0.002,'Heuristic',"ZERO",'ElapsedTime_s',0.003, ...
        'Overrun_s',0.001,'Status',7,'VariantIdentity',"synthetic", ...
        'Usability',struct('CandidateExists',true,'FiniteOk',false,'BoxOk',true,'Usable',false));
    result=ecu.s3b.checks.checkTimeout(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Overrun_s=0;
    result=ecu.s3b.checks.checkTimeout(e);
    verifyEqual(testCase,result.Status,"failed");
end

function testResidualFirstStopAndPlantInvariant(testCase)
    stats=[(0:2).',repmat([2;1.1;0.1],1,4)];
    e=struct('Statistics',{repmat({stats},20,1)},'Tolerances',ones(1,4), ...
        'Statuses',zeros(20,1),'Iterations',2*ones(20,1));
    result=ecu.s3b.checks.checkResidualMapping(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Statistics{1}(2,2:5)=0.5;
    result=ecu.s3b.checks.checkResidualMapping(e);
    verifyEqual(testCase,result.Status,"failed");
    e.Statuses=999*ones(20,1);
    result=ecu.s3b.checks.checkResidualMapping(e);
    verifyEqual(testCase,result.Status,"unverified");
    run=struct('Vx',[10;10;99],'Theta',zeros(3,1),'Vy',zeros(3,1), ...
        'ReferenceSpeed',10*ones(3,1),'SpeedError',zeros(3,1), ...
        'AfterLowSpeedRule',[false;false;true]);
    result=ecu.s3b.checks.checkPlantInvariant(struct('Runs',run));
    verifyEqual(testCase,result.Status,"passed");
    run.Vx(2)=11;
    result=ecu.s3b.checks.checkPlantInvariant(struct('Runs',run));
    verifyEqual(testCase,result.Status,"failed");
end

function testCoverageIncludesBothStartsAndVariants(testCase)
    e=cohort(25);
    ids=repmat(e.Metadata.RecordId,4,1);
    start=[repmat("warm",100,1);repmat("cold",100,1)];
    variant=[repmat("MIRROR",200,1);repmat("PROJECT",200,1)];
    t=table(ids,repmat(start,2,1),variant,repmat("unresolved",400,1), ...
        false(400,1),'VariableNames',{'RecordId','Start','Variant','ReferenceStatus','ObstacleActive'});
    e.Outcomes=t;
    result=ecu.s3b.checks.checkReferenceCoverage(e);
    verifyEqual(testCase,result.Status,"passed"); % Reporting completeness, no target rate.
    e.Outcomes=t(1:399,:);
    result=ecu.s3b.checks.checkReferenceCoverage(e);
    verifyEqual(testCase,result.Status,"unverified");
end

function testReferenceSpeedAndContractionRemainSeparate(testCase)
    stats=[(0:5).',repmat([1;0.1;0.01;0.001;1e-8;1e-11],1,4)];
    e=struct('Residuals',{repmat({stats},10,1)},'OnlineStatus',zeros(10,1), ...
        'ObstacleActive',false(10,1));
    result=ecu.s3b.checks.checkReferenceSpeed(e);
    verifyEqual(testCase,result.Status,"passed");
    e.Residuals{1}(end,2:5)=1e-8;
    result=ecu.s3b.checks.checkReferenceSpeed(e);
    verifyEqual(testCase,result.Status,"failed");
    e.ObstacleActive=true(10,1);
    result=ecu.s3b.checks.checkReferenceContraction(e);
    verifyEqual(testCase,result.Status,"passed");
end

function testRegularizationUsesDistinctEqualityConstants(testCase)
    e=struct('OnlineIterations',3*ones(20,1),'NoRegIterations',3*ones(20,1), ...
        'OnlineInputs',zeros(20,3),'NoRegInputs',zeros(20,3), ...
        'OnlineStatus',zeros(20,1),'NoRegStatus',zeros(20,1),'VariantIdentity',"synthetic");
    result=ecu.s3b.checks.checkRegularizationNeutrality(e);
    verifyEqual(testCase,result.Status,"passed");
    e.NoRegInputs(1,1)=0.02;
    result=ecu.s3b.checks.checkRegularizationNeutrality(e);
    verifyEqual(testCase,result.Status,"failed");
end

function testFailureHooksAndDefaultExecutionGate(testCase)
    for k=1:9
        result=feval("ecu.s3b.failure_tests.failure"+compose('%02d',k));
        verifyEqual(testCase,result.Status,"blocked");
    end
    candidate=struct('RawStatus',0,'Called',true,'CandidateExists',true, ...
        'Plan',ones(3,2),'FirstInput',zeros(3,1));
    scenario=struct('InjectedJobs',1,'CaseId',"04",'RawStatus',2,'InputUpperBounds',ones(3,1));
    injected=ecu.s3b.failure_tests.injectCandidate(candidate,1,scenario);
    verifyTrue(testCase,isnan(injected.Plan(1)));
    verifyEqual(testCase,candidate.Plan,ones(3,2));
    scenario.CaseId="06";
    injected=ecu.s3b.failure_tests.injectCandidate(candidate,1,scenario);
    verifyFalse(testCase,injected.Called);
    result=ecu.s3b.checks.checkFailureHandling(struct('Traces',struct([])));
    verifyEqual(testCase,result.Status,"unverified");
end

function testDisabledToolsNeverInvokeNativeSolvers(testCase)
    result=ecu.s3b.offline_tools.onlineReplay(struct([]),struct(),[]);
    verifyEqual(testCase,result.Status,"blocked");
    result=ecu.s3b.offline_tools.capStudy(struct([]),struct(),[]);
    verifyEqual(testCase,result.Status,"blocked");
    result=ecu.s3b.offline_tools.references(struct([]),struct(),[],[]);
    verifyEqual(testCase,result.Status,"blocked");
    result=ecu.s3b.offline_tools.refinement(struct(),[]);
    verifyEqual(testCase,result.Status,"blocked");
    result=ecu.s3b.offline_tools.buildTestVariant("timeout",@() error('test:UnexpectedBuild','Do not build'));
    verifyEqual(testCase,result.Status,"blocked");
    verifyEqual(testCase,result.Measurements.Options.timeout_max_time,0.002);
end

function testCertificateNeverCertifiesSyntheticEvidence(testCase)
    result=ecu.s3b.reporting.instrumentCertificate();
    verifyEqual(testCase,height(result.Measurements),13);
    verifyTrue(testCase,all(result.Measurements.Status=="blocked"));
    check=ecu.s3b.support.newResult("01",struct(),strings(0,1));
    check.Status="passed";check.Reason="Synthetic predicate test";
    check.Provenance=struct('Kind',"synthetic",'InputFiles',strings(0,1),'BuildIdentity',"fixture");
    result=ecu.s3b.reporting.instrumentCertificate(check);
    verifyEqual(testCase,result.Measurements.Status(1),"unverified");
    result=ecu.s3b.reporting.campaignSummary();
    verifyEqual(testCase,result.Status,"blocked");
end

function testSelectionIsLocalAndOutputCannotTouchRawData(testCase)
    e=cohort(5); before=rng;
    a=ecu.s3b.support.selectSamples(e.Metadata,2,20261116);
    b=ecu.s3b.support.selectSamples(e.Metadata,2,20261116);
    verifyEqual(testCase,a.Metadata,b.Metadata);
    verifyEqual(testCase,rng,before);
    result=ecu.s3b.support.newResult("01",struct(),strings(0,1));
    rawFolder=fullfile(ecu.io.dataRoot(),"S3b","RECORDED_DATA");
    verifyError(testCase,@() ecu.s3b.support.publish(result,rawFolder),'ecu:s3b:OutputRoot');
end

function e=cohort(n)
    e=struct('Seed',20261116,'Metadata',table("r"+string((1:4*n).'), ...
        repelem(["F1";"F2";"F3";"F4"],n),'VariableNames',{'RecordId','Family'}));
end

function z=iterate()
    z=struct('x',{{zeros(5,1)}},'u',{{zeros(3,1)}},'z',{{zeros(0,1)}}, ...
        'sl',{{zeros(0,1)}},'su',{{zeros(0,1)}},'lam',{{zeros(0,1)}},'pi',{{zeros(0,1)}});
end

function testAllNineTracePredicatesRejectSyntheticCertification(testCase)
    traces=struct([]);
    for k=1:9
        result=feval("ecu.s3b.failure_tests.failure"+compose('%02d',k), ...
            @syntheticDriver,'AllowExecution',true);
        verifyEqual(testCase,result.Status,"unverified");
        traces=[traces;result]; %#ok<AGROW>
    end
    result=ecu.s3b.checks.checkFailureHandling(struct('Traces',traces));
    verifyEqual(testCase,result.Status,"unverified");
end

function testVariantOptionsDoNotMutateOnlineConfiguration(testCase)
    ocp=struct('solver_options',struct('timeout_max_time',0,'timeout_heuristic',"LAST", ...
        'regularize_method',"CONVEXIFY",'qp_solver_cond_N',10));
    spec=ecu.s3b.offline_tools.testVariant("timeout");
    changed=ecu.s3b.offline_tools.applyTestVariant(ocp,spec);
    verifyEqual(testCase,changed.solver_options.timeout_max_time,0.002);
    verifyEqual(testCase,changed.solver_options.timeout_heuristic,'ZERO');
    verifyEqual(testCase,changed.solver_options.regularize_method,"CONVEXIFY");
    verifyEqual(testCase,ocp.solver_options.timeout_max_time,0);
    result=ecu.s3b.offline_tools.buildTestVariant("cost", ...
        @(spec) struct('SyntheticKind',spec.Kind),'AllowBuild',true);
    verifyEqual(testCase,result.Solver.SyntheticKind,"cost");
    bad=ecu.s3b.support.newResult("../raw",struct(),strings(0,1));
    verifyError(testCase,@() ecu.s3b.support.publish(bad, ...
        fullfile(ecu.io.dataRoot(),"S3b","analysis","synthetic")), ...
        'ecu:s3b:OutputName');
end

function observed=syntheticDriver(scenario,inject)
    job=(0:44).'; n=numel(job);
    t=table(job,zeros(n,1),true(n,1),true(n,1),true(n,1),true(n,1), ...
        true(n,1),repmat([1 2 3],n,1),repmat("usable",n,1),false(n,1), ...
        NaN(n,1),NaN(n,1),zeros(n,1), ...
        'VariableNames',{'Job','RawStatus','Called','CandidateExists','FiniteOk', ...
        'BoxOk','Usable','AppliedInput','InputSource','PostFailure', ...
        'WarmStartBaseJob','ShiftStages','Overrun_s'});
    for k=1:n
        candidate=struct('RawStatus',0,'Called',true,'CandidateExists',true, ...
            'Plan',zeros(3,2),'FirstInput',zeros(3,1));
        candidate=inject(candidate,job(k));
        t.RawStatus(k)=candidate.RawStatus;t.Called(k)=candidate.Called;
        t.CandidateExists(k)=candidate.CandidateExists;
        t.FiniteOk(k)=all(isfinite(candidate.Plan),'all');
        t.BoxOk(k)=all(candidate.FirstInput<=scenario.InputUpperBounds);
    end
    chosen=ismember(job,scenario.InjectedJobs);
    if scenario.Expectation~="accept"
        t.Usable(chosen)=false;
        first=min(scenario.InjectedJobs);
        t.PostFailure(job>first)=true;
        t.InputSource(ismember(job,scenario.InjectedJobs+1))="held";
    end
    if scenario.Expectation=="initial"
        t.AppliedInput(job==1,:)=scenario.InitialInput(:).';
        t.InputSource(job==1)="initial";
    elseif scenario.Expectation=="sequence"
        t.WarmStartBaseJob(job==43)=39;t.ShiftStages(job==43)=4;
    end
    observed=struct('Trace',t,'PolicyIdentity',"synthetic predicate fixture",'Kind',"synthetic");
end

function testDriverExceptionsRemainExplicit(testCase)
    result=ecu.s3b.failure_tests.failure01( ...
        @unavailableDriver, ...
        'AllowExecution',true);
    verifyEqual(testCase,result.Status,"blocked");
    verifyTrue(testCase,contains(result.Reason,"test:Driver"));
end

function observed=unavailableDriver(~,~)
    observed=struct(); %#ok<NASGU> Required output-bearing callback deliberately throws below.
    error('test:Driver','Synthetic unavailable wrapper');
end
