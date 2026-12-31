function tests = testA16Presentation
%TESTA16PRESENTATION Verify summary pivots preserve fitted metrics and cohorts.
tests = functiontests(localfunctions);
end

function testSummaryPreservesValuesAndSeparatesCohorts(testCase)
source = fixture();
original = source;
summary = ecu.s4.processing.summarizeStateDependence(source,DisplaySummary=false);
verifyEqual(testCase,source,original);
verifyEqual(testCase,height(summary.HTPrimaryMAE),2);
verifyEqual(testCase,height(summary.HTSecondaryMAE),2);
verifyEqual(testCase,summary.HTPrimaryMAE.ConstantMAE,[1;5]);
verifyEqual(testCase,summary.HTPrimaryMAE.DS2MAE,[4;8]);
verifyEqual(testCase,summary.HFScores.MeanRegret,source.HF.Scores.MeanRegret);
verifyEqual(testCase,summary.HTComparisons,source.HT.Comparisons);
verifyEqual(testCase,height(summary.HTCohorts),4);
verifyEqual(testCase,height(summary.HFCohorts),1);
end

function testDisplayContainsBothQuestionsAndTargets(testCase)
source = fixture(); %#ok<NASGU> Used inside evalc to test Command Window output.
text = evalc('ecu.s4.processing.summarizeStateDependence(source);');
verifyTrue(testCase,contains(text,'S4 / A16'));
verifyTrue(testCase,contains(text,'l_needed_plus'));
verifyTrue(testCase,contains(text,'H-F warm starts'));
verifyTrue(testCase,contains(text,'95% bootstrap intervals'));
end

function testRejectMixedCohortCounts(testCase)
source = fixture();
source.HT.Scores.TrainingRows(2) = 99;
verifyError(testCase,@() ecu.s4.processing.summarizeStateDependence( ...
    source,DisplaySummary=false),'ecu:s4:A16SummaryCohort');
end

function source = fixture()
model = repmat(["constant";"DS0";"DS1";"DS2"],4,1);
start = repmat([repmat("warm",4,1);repmat("cold",4,1)],2,1);
target = [repmat("l_needed",8,1);repmat("l_needed_plus",8,1)];
hard = repmat([false(4,1);true(4,1)],2,1);
scores = table(start,target,hard,model,(1:16).',repmat(10,16,1), ...
    repmat(5,16,1),repmat(3,16,1),repmat(2,16,1),zeros(16,1),zeros(16,1), ...
    zeros(16,1),zeros(16,1),VariableNames={'Start','Target', ...
    'RestrictToLNeededPlusGE2','Model','MAE','TrainingRows','CalibrationRows', ...
    'TrainingTrajectories','CalibrationTrajectories','TrainingDescriptorRowsExcluded', ...
    'CalibrationDescriptorRowsExcluded','LowerBoundFraction','UnresolvedFraction'});
comparisons = table("warm","l_needed",false,"constant -> DS0",0.1,0.01,0.2,0.25,false, ...
    VariableNames={'Start','Target','RestrictToLNeededPlusGE2','Comparison', ...
    'MAEReduction','MAEReductionLower95','MAEReductionUpper95', ...
    'PracticalThreshold','PracticalEffect'});
hfScores = table(repmat("warm",3,1),repmat(0.01,3,1), ...
    ["constant";"DS0";"DS1"],[0.3;0.2;0.1],zeros(3,1),ones(3,1), ...
    [0.1;0.08;0.05],zeros(3,1),ones(3,1),false(3,1),repmat(5,3,1), ...
    zeros(3,1),zeros(3,1),zeros(3,1), ...
    VariableNames={'Start','Price','Model','BudgetMismatchRate', ...
    'BudgetMismatchRateLower95','BudgetMismatchRateUpper95','MeanRegret', ...
    'RegretLower95','RegretUpper95','OptimalBudgetDominatesOver90Pct', ...
    'CalibrationRows','DescriptorRowsExcluded','UnresolvedExcluded','ExternalIncluded'});
source = struct('HT',struct('Scores',scores,'Comparisons',comparisons, ...
    'BootstrapResamples',2000,'BootstrapSeed',20261116), ...
    'HF',struct('Scores',hfScores,'Comparisons',table("warm", ...
    VariableNames={'Start'})));
end
