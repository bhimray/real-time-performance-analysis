function tests = testHTPredictionLogging
%TESTHTPREDICTIONLOGGING Verify recorded errors, target partitions and plots.
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
folder = fullfile(ecu.project.root(),'scripts','s4','plotting','htf');
testCase.TestData.Added = ~contains(string(path),string(folder));
if testCase.TestData.Added
    addpath(folder);
end
testCase.TestData.Folder = folder;
% Small synthetic regression only; no model/solver or scientific files.
instance = [(1:5).';151];
recording = "synthetic_"+instance;
descriptors = table(instance,recording,ones(6,1),(1:6).',true(6,1), ...
    VariableNames={'instance','recording','k','feature','ActivityVerified'});
labels = repmat(descriptors(:,1:3),2,1);
labels.start = [repmat("warm",6,1);repmat("cold",6,1)];
labels.split = repmat([repmat("training",5,1);"calibration"],2,1);
labels.l_needed = repmat([3;3;3;3;3;4],2,1);
labels.l_needed_plus = labels.l_needed;
labels.l_needed_status = repmat("exact",12,1);
labels.l_needed_plus_status = labels.l_needed_status;
dataset = struct('Labels',labels,'Descriptors',descriptors, ...
    'ColumnSets',struct('DS0',"feature",'DS1',"feature",'DS2',"feature"));
testCase.TestData.HT = ecu.s4.statistics.compareHT(dataset);
end

function teardownOnce(testCase)
if testCase.TestData.Added
    rmpath(testCase.TestData.Folder);
end
end

function testEveryScoreHasMatchingOriginalErrors(testCase)
ht = testCase.TestData.HT;
verifyEqual(testCase,height(ht.Predictions),32);
verifyEqual(testCase,ht.Predictions.SignedError,repmat(-1,32,1),AbsTol=1e-12);
for i = 1:height(ht.Scores)
    score = ht.Scores(i,:);
    p = ht.Predictions;
    match = p.Start == score.Start & p.Target == score.Target & ...
        p.RestrictToLNeededPlusGE2 == score.RestrictToLNeededPlusGE2 & p.Model == score.Model;
    verifyEqual(testCase,nnz(match),score.CalibrationRows);
    verifyEqual(testCase,mean(p.AbsoluteError(match)),score.MAE,AbsTol=1e-12);
end
end

function testTargetExportsPartitionPredictions(testCase)
ht = testCase.TestData.HT;
primary = ecu.s4.processing.selectHTTarget(ht,"l_needed");
secondary = ecu.s4.processing.selectHTTarget(ht,"l_needed_plus");
verifyEqual(testCase,height(primary.Predictions)+height(secondary.Predictions),32);
verifyTrue(testCase,all(primary.Predictions.Target == "l_needed"));
verifyTrue(testCase,all(secondary.Predictions.Target == "l_needed_plus"));
end

function testBoxUsesLoggedErrorsAndRejectsTampering(testCase)
ht = testCase.TestData.HT;
[fig,rows] = plot_ht_accuracy(ht.Scores,PlotStyle="box",Predictions=ht.Predictions,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,height(rows),8);
verifyEqual(testCase,numel(findall(fig,'Type','axes')),2);
verifyEmpty(testCase,findall(fig,'Type','scatter'));
boxes = findall(fig,'Type','boxchart');
verifyEqual(testCase,numel(boxes),8);
for box = boxes.'
    verifyEqual(testCase,box.MarkerStyle,'o');
end
verifyEmpty(testCase,findall(fig,'Type','line','Marker','d'));
[fig2,~] = plot_ht_accuracy(ht.Scores,PlotStyle="box",ErrorType="signed", ...
    Predictions=ht.Predictions,Visible="off");
cleanup2 = onCleanup(@() close(fig2));
ht.Predictions.AbsoluteError(1) = 99;
verifyError(testCase,@() plot_ht_error_boxes(ht.Scores,ht.Predictions,Visible="off"), ...
    'ecu:s4:HTBoxErrors');
end

function testPenaltyPlotUsesSavedFoldLogs(testCase)
ht = testCase.TestData.HT;
[fig,rows] = plot_ht_penalty_selection(ht.Models,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,height(rows),2*3*8*5);
verifyEqual(testCase,nnz(rows.SelectedLambda),2*3*5);
verifyEqual(testCase,numel(findall(fig,'Type','axes')),6);
end
