function tests = testGatePreparationPlots
%TESTGATEPREPARATIONPLOTS Verify units, percentiles and original-file preservation.
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
folder = fullfile(ecu.project.root(),'scripts','s4','plotting','gate_a');
testCase.TestData.Added = ~contains(string(path),string(folder));
if testCase.TestData.Added
    addpath(folder);
end
testCase.TestData.Folder = folder;
fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
file = fullfile(fixture.Folder,'audit.mat');
level = [0;1;2;5;10;25;50;75;100];
target = level*1e-5;
target(end) = 0.0009;
measured = target;
measured(1) = 0.8e-6;
artifact.Calibration = table(level,measured,0.9*measured,1.1*measured,target, ...
    VariableNames={'Level_pct','MeasuredTurnaround_s','P05_s','P95_s','TargetTurnaround_s'});
record = repmat((1:10).',2,1);
loadLevel = [zeros(10,1);repmat(100,10,1)];
fileName = [repmat("zero.mat",10,1);repmat("high.mat",10,1)];
medianTime = 0.02+record*0.001+loadLevel*1e-6;
artifact.PerRecord = table(fileName,loadLevel,record,repmat(20,20,1), ...
    medianTime,medianTime-0.001,medianTime+0.001, ...
    VariableNames={'File','LoadLevel_pct','RecordId','Trials','TaskMedian_s','TaskP05_s','TaskP95_s'});
artifact.Files = table(["zero.mat";"high.mat"],[200;200],[200;200],[80;80],[0;0], ...
    VariableNames={'File','ValidUniqueSolves','FiveIterationTrials', ...
    'ControllerOverrunDelta','LoadOverrunDelta'});
save(file,'artifact');
testCase.TestData.File = file;
testCase.TestData.Artifact = artifact;
end

function teardownOnce(testCase)
if testCase.TestData.Added
    rmpath(testCase.TestData.Folder);
end
end

function testCalibrationUnitsAndNineLevels(testCase)
[fig,rows] = plot_gate_calibration(testCase.TestData.File,Visible="off");
cleanup = onCleanup(@() close(fig));
curves = findall(fig,'Type','errorbar');
verifyEqual(testCase,numel(curves),1);
verifyEqual(testCase,curves.YData(:),rows.MeasuredTurnaround_s*1e6);
verifyEqual(testCase,curves.YNegativeDelta(:),(rows.MeasuredTurnaround_s-rows.P05_s)*1e6,AbsTol=1e-12);
verifyEqual(testCase,numel(curves.XData),9);
labels = findall(fig,'Type','text','Tag','TurnaroundValueLabel');
verifyEqual(testCase,numel(labels),9);
for label = labels.'
    index = round(label.Position(1));
    verifyGreaterThan(testCase,label.Position(2), ...
        max(rows.P95_s(index),rows.TargetTurnaround_s(index))*1e6);
    verifyEqual(testCase,label.BackgroundColor,[1 1 1]);
end
end

function testPerRecordTaskUnitsAndBothLoads(testCase)
[fig,rows,difference] = plot_gate_dry_run(testCase.TestData.File,Visible="off");
cleanup = onCleanup(@() close(fig));
curves = findall(fig,'Type','errorbar');
verifyEqual(testCase,numel(curves),2);
verifyEqual(testCase,difference.RecordId,(1:10).');
verifyEqual(testCase,difference.MedianDifference_us,repmat(100,10,1),AbsTol=1e-9);
verifyEqual(testCase,numel(findall(fig,'Type','axes')),2);
verifyEmpty(testCase,findall(fig,'Type','uitable'));
for curve = curves.'
    loadLevel = 0;
    if contains(string(curve.DisplayName),'100')
        loadLevel = 100;
    end
    selected = rows(rows.LoadLevel_pct == loadLevel,:);
    verifyEqual(testCase,curve.YData(:),selected.TaskMedian_s*1000);
    verifyEqual(testCase,curve.XData(:),selected.RecordId);
end
end

function testWrapperDoesNotRewriteInput(testCase)
[figures,~] = plot_gate_preparation(testCase.TestData.File,Visible="off");
cleanup = onCleanup(@() closeBoth(figures));
saved = load(testCase.TestData.File,'artifact');
verifyEqual(testCase,saved.artifact,testCase.TestData.Artifact);
end

function closeBoth(figures)
close(figures.Calibration);
close(figures.DryRun);
end
