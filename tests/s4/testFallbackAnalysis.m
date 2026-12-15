function tests = testFallbackAnalysis
%TESTFALLBACKANALYSIS Synthetic routing/statistics/decision tests; no solver.
tests = functiontests(localfunctions);
end

function testFallbackOptions(testCase)
base = struct('globalization','MERIT_BACKTRACKING','hpipm_mode','BALANCE', ...
    'qp_solver_iter_max',100,'regularize_method','MIRROR','reg_epsilon',1e-8);
verifyEqual(testCase, ecu.offline_analysis.apply_reference_fallback(base,"baseline"), base);
funnel = ecu.offline_analysis.apply_reference_fallback(base,"funnel");
verifyEqual(testCase, funnel.globalization, 'FUNNEL_L1PEN_LINESEARCH');
verifyEqual(testCase, funnel.qp_solver_iter_max, 100);
robust = ecu.offline_analysis.apply_reference_fallback(base,"funnel_robust");
verifyEqual(testCase, robust.hpipm_mode, 'ROBUST');
verifyEqual(testCase, robust.qp_solver_iter_max, 100);
last = ecu.offline_analysis.apply_reference_fallback(base,"funnel_robust_qp200");
verifyEqual(testCase, last.qp_solver_iter_max, 200);
verifyEqual(testCase, last.regularize_method, 'MIRROR');
verifyEqual(testCase, last.reg_epsilon, 1e-8);
verifyError(testCase, @() ecu.s4.fallback.validateRouteOptions( ...
    last,"funnel_robust",struct('qp_max_iter',100)), 'ecu:s4:FallbackOptions');
verifyError(testCase, @() ecu.s4.fallback.validateRouteOptions(base,"funnel"), ...
    'ecu:s4:FallbackOptions');
end

function testSummaryDenominators(testCase)
trials = table( ...
    ["warm";"warm";"cold";"cold"], ...
    ["resolved";"unresolved";"ref_loose";"unresolved"], ...
    [2;3;4;5], [10;20;30;40], [1;0;0;0], true(4,1), strings(4,1), ...
    'VariableNames',{'Start','ReferenceStatus','Iterations','QpIterations', ...
    'NonzeroQpStatuses','QpKnown','Error'});
score = ecu.s4.fallback.summarizeResults(trials,"reference_mirror","funnel","root");
verifyEqual(testCase, score.WarmResolvedFraction, 0.5);
verifyEqual(testCase, score.ColdResolvedFraction, 0);
verifyEqual(testCase, score.QpNonzeroFraction, 0.01);
trials.Error(2) = "missing file";
score = ecu.s4.fallback.summarizeResults(trials,"reference_mirror","funnel","root");
verifyFalse(testCase, score.Complete);
verifyTrue(testCase, isnan(score.QpNonzeroFraction));
end

function testInstalledOptionsApi(testCase)
options = AcadosOcpOptions(); % Settings object only; no model or solver.
options = ecu.offline_analysis.apply_reference_fallback(options,"funnel_robust_qp200");
verifyEqual(testCase, options.globalization, 'FUNNEL_L1PEN_LINESEARCH');
verifyEqual(testCase, options.hpipm_mode, 'ROBUST');
verifyEqual(testCase, options.qp_solver_iter_max, 200);
end

function testQpCountsWeightIterationsAndDeduplicate(testCase)
attempt = struct('Iterations',2,'Statistics',[zeros(1,6);1 0 0 0 0 0;2 0 0 0 0 2]);
trial = struct('Reference',attempt,'FromStart',attempt,'Continuation',[]);
counts = ecu.s4.fallback.qpHistoryCounts(trial);
verifyTrue(testCase, counts.Known);
verifyEqual(testCase, counts.Iterations, 2);
verifyEqual(testCase, counts.Nonzero, 1);
trial.Continuation = struct('Iterations',1,'Statistics',[zeros(1,6);1 0 0 0 0 0]);
counts = ecu.s4.fallback.qpHistoryCounts(trial);
verifyEqual(testCase, counts.Iterations, 3);
verifyEqual(testCase, counts.Nonzero, 1);
end

function testMissingQpHistoryIsUnknown(testCase)
trial = struct('Reference',struct('Iterations',3,'Statistics',[zeros(1,6);1 0 0 0 0 0]));
counts = ecu.s4.fallback.qpHistoryCounts(trial);
verifyFalse(testCase, counts.Known);
end

function testOrderedFallbackDecision(testCase)
scores = scoreFixture();
choice = ecu.s4.fallback.chooseRoute(scores,"reference_mirror");
verifyEqual(testCase, choice.Status, "selected");
verifyEqual(testCase, choice.ReferenceRoute, "funnel");
scores.QpNonzeroFraction(3) = 0.02;
choice = ecu.s4.fallback.chooseRoute(scores,"reference_mirror");
verifyEqual(testCase, choice.Status, "review_required");
scores(4,:) = scores(3,:);
scores.Route(4) = "funnel_robust";
scores.QpNonzeroFraction(4) = 0.02;
choice = ecu.s4.fallback.chooseRoute(scores,"reference_mirror");
verifyEqual(testCase, choice.Status, "review_required");
scores(5,:) = scores(4,:);
scores.Route(5) = "funnel_robust_qp200";
scores.Resolved(5) = 90;
choice = ecu.s4.fallback.chooseRoute(scores,"reference_mirror");
verifyEqual(testCase, choice.Status, "selected");
verifyEqual(testCase, choice.ReferenceRoute, "funnel_robust_qp200");
scores.Complete(1) = false;
choice = ecu.s4.fallback.chooseRoute(scores,"reference_mirror");
verifyEqual(testCase, choice.Status, "review_required");
end

function testExecutionGuard(testCase)
verifyError(testCase, @() ecu.s4.fallback.runReferences("unused"), ...
    'ecu:s4:FallbackExecution');
end

function testCacheExcludesOnlyOptInFallbackForBaseline(testCase)
source = "unchanged setup"+newline+ ...
    "% Reuse the compiled solver when the completed build is available."+newline+ ...
    "cache loader"+newline+ ...
    "% Build using the standard controller model."+newline+"unchanged builder";
addition = "% BEGIN OPTIONAL FALLBACK OPTIONS"+newline+ ...
    "fallback only"+newline+"% END OPTIONAL FALLBACK OPTIONS"+newline;
updated = source+newline+addition;
old = ecu.offline_analysis.solver_generation_source(source+newline,true);
verifyEqual(testCase, ecu.offline_analysis.solver_generation_source(updated,true), old);
verifyNotEqual(testCase, ecu.offline_analysis.solver_generation_source(updated,false), old);
changed = replace(updated,"unchanged builder","changed builder");
verifyNotEqual(testCase, ecu.offline_analysis.solver_generation_source(changed,true), old);
end

function scores = scoreFixture()
scores = table( ...
    ["reference_mirror";"reference_project";"reference_mirror"], ...
    ["baseline";"baseline";"funnel"], ...
    ["base";"base";"fallback"], ...
    [41;40;70], [276;273;200], [0;0;0], true(3,1), ...
    'VariableNames',{'Profile','Route','ReferenceRoot','Resolved', ...
    'MeanIterations','QpNonzeroFraction','Complete'});
end
