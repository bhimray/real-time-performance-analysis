function tests = testRateFitSummary
%TESTRATEFITSUMMARY Verify summary denominators, cohorts and displayed tables.
tests = functiontests(localfunctions);
end

function testQuantilesAvailabilityAndExcludedRatios(testCase)
fits = table(["F1";"F1";"F1"],["fitted";"fitted";"invalid_tail_endpoint"], ...
    [0.5;0.8;NaN],[0.2;0.4;NaN],[0.1;0.2;0.3], ...
    [1;0.9;NaN],[1;0.8;NaN],[1;0;NaN], ...
    VariableNames={'family','reason','qError','qResidual','firstRatio', ...
    'r2Error','r2Residual','basin_flag'});
result = ecu.s4.processing.summarizeRateFits(fits);
verifyEqual(testCase,result.FitSummary.FittedSolveFraction,2/3);
verifyEqual(testCase,result.FitSummary.SolvesWithKnownBasinFlag,2);
verifyEqual(testCase,result.FitSummary.BasinFlaggedFractionAllSolves,1/3);
q = result.MetricSummary(result.MetricSummary.Metric == "qError",:);
verifyEqual(testCase,q{1,{'Percentile05','Median','Percentile95'}},[0.5 0.5 0.8]);
rho = result.MetricSummary(result.MetricSummary.Metric == "firstRatio",:);
verifyEqual(testCase,rho.SolvesUsedForQuantiles,3);
verifyEqual(testCase,rho.Median,0.2);
verifyEqual(testCase,result.ExclusionSummary.ExcludedSolves,1);
verifyEqual(testCase,result.ExclusionSummary.ExcludedFractionAllWarmSolves,1/3);
end

function testEmptyAndMultiFamilyTables(testCase)
fits = table(["F1";"F2"],["fitted";"fitted"],[0.5;0.8],[0.2;0.4], ...
    [0.1;0.2],[1;1],[1;1],[0;1], ...
    VariableNames={'family','reason','qError','qResidual','firstRatio', ...
    'r2Error','r2Residual','basin_flag'});
result = ecu.s4.processing.summarizeRateFits(fits);
verifyEqual(testCase,result.FitSummary.Family,["F1";"F2"]);
verifyEqual(testCase,height(result.MetricSummary),10);
verifyEqual(testCase,height(result.ExclusionSummary),0);
result = ecu.s4.processing.summarizeRateFits(fits([],:));
verifyEqual(testCase,height(result.FitSummary),0);
verifyTrue(testCase,ismember('ExclusionReason',result.ExclusionSummary.Properties.VariableNames));
end

function testDefaultDisplayAndFitUnchanged(testCase)
labels = table(1,"synthetic",1,"training","warm",6,0, ...
    VariableNames={'instance','recording','k','split','start', ...
    'n_iter_online','status_online'});
for iteration = 0:60
    labels.("eps_"+iteration) = 0.5^iteration;
    labels.("rdiag_"+iteration) = 0.25^iteration;
    labels.("obs_"+iteration) = 0;
end
text = evalc('result = ecu.s4.processing.rateFits(struct("Labels",labels));');
verifyTrue(testCase,contains(text,'Rate-fit availability'));
verifyTrue(testCase,contains(text,'FittedSolveFraction'));
verifyTrue(testCase,contains(text,'Percentile05'));
verifyEqual(testCase,result.Fits.qError,0.5,AbsTol=1e-12);
verifyEqual(testCase,result.Fits.qResidual,0.25,AbsTol=1e-12);
verifyEqual(testCase,result.FitSummary.FittedSolveFraction,1);
end
