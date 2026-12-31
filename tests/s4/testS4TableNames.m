function tests = testS4TableNames
%TESTS4TABLENAMES Verify output contracts using small synthetic data, no solver.
tests = functiontests(localfunctions);
end

function testReadinessCountsAndHeadings(testCase)
dataset = fixture();
% One launch has missing predictors; another has unverified activity.
dataset.Descriptors.feature(1) = NaN;
dataset.Descriptors.ActivityVerified(2) = false;
result = ecu.s4.preparation.datasetReadiness(dataset);
verifyEqual(testCase,result.HT.DescriptorRowsExcluded,repmat(2,8,1));
verifyEqual(testCase,result.HT.TrainingRows,repmat(3,8,1));
verifyEqual(testCase,result.HT.TrainingFoldCount,repmat(3,8,1));
verifyFalse(testCase,any(result.HT.HTReadyForFitting));
verifyEqual(testCase,result.HF.DescriptorRowsExcluded,[1;1]);
verifyTrue(testCase,ismember('HFReadyForFitting',result.HF.Properties.VariableNames));
verifyTrue(testCase,ismember('RestrictToLNeededPlusGE2',result.HT.Properties.VariableNames));
end

function testSummaryAndPairNames(testCase)
dataset = fixture();
result = ecu.s4.processing.processDataset(dataset);
verifyTrue(testCase,isfield(result,'PairedRequiredIterations'));
verifyFalse(testCase,isfield(result,'PairedCounts'));
verifyEqual(testCase,height(result.PairedRequiredIterations),6);
verifyEqual(testCase,result.LabelSummary.ExactMedianIterations,repmat(3,4,1));
verifyTrue(testCase,all(ismember({'ExactP90Iterations','ExactMaxIterations'}, ...
    result.LabelSummary.Properties.VariableNames)));
end

function testFittedReportsAndRidgeConsumer(testCase)
dataset = fixture();
ht = ecu.s4.statistics.compareHT(dataset);
verifyTrue(testCase,all(ismember({'RidgeLambda','TrainingDescriptorRowsExcluded', ...
    'CalibrationDescriptorRowsExcluded','RestrictToLNeededPlusGE2'}, ...
    ht.Scores.Properties.VariableNames)));
verifyTrue(testCase,all(ismember({'MAEReduction','MAEReductionLower95', ...
    'MAEReductionUpper95'},ht.Comparisons.Properties.VariableNames)));
model = ht.Models{1}.Model;
verifyTrue(testCase,all(isfield(model,{'RidgeLambda','RidgeLambdaCandidates', ...
    'CVPooledMSEByPenalty'})));
verifyEqual(testCase,size(model.FoldMSE),[8 5]);
verifyEqual(testCase,model.CVPooledMSEByPenalty, ...
    (model.FoldMSE*model.FoldRows(:)/sum(model.FoldRows)).',AbsTol=1e-12);
hf = ecu.s4.statistics.compareHF(dataset);
verifyTrue(testCase,all(ismember({'BudgetMismatchRate','DescriptorRowsExcluded', ...
    'OptimalBudgetDominatesOver90Pct'},hf.Scores.Properties.VariableNames)));
verifyTrue(testCase,all(ismember({'BudgetMismatchRateReduction', ...
    'MeanRegretReduction','MeanRegretReductionLower95'}, ...
    hf.Comparisons.Properties.VariableNames)));
end

function dataset = fixture()
instance = [(1:5).';151];
recording = "synthetic_"+string(instance);
k = ones(6,1);
descriptors = table(instance,recording,k,(1:6).',true(6,1), ...
    VariableNames={'instance','recording','k','feature','ActivityVerified'});
labels = repmat(descriptors(:,1:3),2,1);
labels.start = [repmat("warm",6,1);repmat("cold",6,1)];
labels.split = repmat([repmat("training",5,1);"calibration"],2,1);
labels.l_needed = repmat(3,12,1);
labels.l_needed_plus = repmat(3,12,1);
for field = ["l_needed_status","l_needed_plus_status"]
    labels.(field) = repmat("exact",12,1);
end
for field = ["ref_status","no_hit_reason","no_hit_reason_plus", ...
        "branch","basin_flag","eps_kind"]
    labels.(field) = repmat("valid",12,1);
end
labels.n_iter_online = repmat(4,12,1);
labels.status_online = zeros(12,1);
for iteration = 0:60
    labels.("eps_"+iteration) = repmat(0.5^min(iteration,4),12,1);
end
dataset = struct('Labels',labels,'Descriptors',descriptors, ...
    'ColumnSets',struct('DS0',"feature",'DS1',"feature",'DS2',"feature"), ...
    'RunOutcomes',table(),'Timing',struct(),'SourceFile',"synthetic");
end
