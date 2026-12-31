function tests = testHTFPlots
%TESTHTFPLOTS Verify saved-table plotting without refitting or solver execution.
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
folder = fullfile(ecu.project.root(),'scripts','s4','plotting','htf');
testCase.TestData.AddedPath = ~contains(string(path),string(folder));
if testCase.TestData.AddedPath
    addpath(folder);
end
testCase.TestData.Folder = folder;
end

function teardownOnce(testCase)
if testCase.TestData.AddedPath
    rmpath(testCase.TestData.Folder);
end
end

function testMAEBarsKeepScoresAndCohorts(testCase)
source = fixture();
[fig,selected] = plot_ht_accuracy(source.HT.Scores,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,selected,source.HT.Scores);
axesList = findall(fig,'Type','axes');
verifyEqual(testCase,numel(axesList),2);
bars = findall(fig,'Type','bar');
verifyEqual(testCase,numel(bars),2);
allValues = sort([bars(1).YData bars(2).YData]);
verifyEqual(testCase,allValues,sort(source.HT.Scores.MAE).');
end

function testPairedIntervalsAreDirectSourceEndpoints(testCase)
source = fixture();
[fig,selected] = plot_ht_improvements(source.HT.Comparisons,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,selected,source.HT.Comparisons);
lines = findall(fig,'Type','line');
intervals = lines(arrayfun(@(p) numel(p.XData) == 2,lines));
verifyEqual(testCase,numel(intervals),6);
verifyEqual(testCase,sort(arrayfun(@(p) p.XData(1),intervals)), ...
    sort(source.HT.Comparisons.MAEReductionLower95));
end

function testDashboardUsesPercentagesAndLogPrices(testCase)
source = fixture();
[fig,selected] = plot_hf_decisions(source.HF.Scores,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,selected,source.HF.Scores);
axesList = findall(fig,'Type','axes');
verifyEqual(testCase,numel(axesList),2);
for ax = axesList.'
    verifyEqual(testCase,ax.XScale,'log');
    verifyEmpty(testCase,findall(ax,'Type','boxchart'));
    for name = ["No situation information","Scene (DS0)","Scene + launch state (DS1)"]
        warm = findall(ax,'Type','line','DisplayName',name+" - warm");
        cold = findall(ax,'Type','line','DisplayName',name+" - cold");
        verifyEqual(testCase,numel(warm),1);
        verifyEqual(testCase,numel(cold),1);
        verifyEqual(testCase,warm.Color,cold.Color);
        verifyEqual(testCase,warm.Marker,cold.Marker);
        verifyEqual(testCase,warm.LineStyle,'-');
        verifyEqual(testCase,cold.LineStyle,'--');
        if contains(string(ax.YLabel.String),'(%)')
            verifyEqual(testCase,warm.YData,[20 20 20 20]);
            verifyEqual(testCase,cold.YData,[20 20 20 20]);
        end
    end
end
end

function testRunnerLoadsOneArtifactWithoutChangingIt(testCase)
artifact = fixture();
file = string(tempname)+".mat";
save(file,'artifact');
cleanupFile = onCleanup(@() delete(file));
[figures,report] = plot_htf_results(file,Visible="off",AccuracyStyle="bar");
cleanupFigures = onCleanup(@() closeFigures(figures));
verifyEqual(testCase,report.HTScores,artifact.HT.Scores);
verifyEqual(testCase,report.HFScores,artifact.HF.Scores);
saved = load(file,'artifact');
verifyEqual(testCase,saved.artifact,artifact);
end

function closeFigures(figures)
fields = fieldnames(figures);
for index = 1:numel(fields)
    close(figures.(fields{index}));
end
end

function artifact = fixture()
start = [repmat("warm",4,1);repmat("cold",4,1)];
scores = table(start,repmat("l_needed",8,1),false(8,1), ...
    repmat(["constant";"DS0";"DS1";"DS2"],2,1),(1:8).'/10, ...
    repmat(20,8,1),repmat(10,8,1),VariableNames={'Start','Target', ...
    'RestrictToLNeededPlusGE2','Model','MAE','TrainingRows','CalibrationRows'});
start = [repmat("warm",3,1);repmat("cold",3,1)];
comparisons = table(start,repmat("l_needed",6,1),false(6,1), ...
    repmat(["constant -> DS0";"DS0 -> DS1";"DS1 -> DS2"],2,1), ...
    (1:6).'/10,(1:6).'/10-0.05,(1:6).'/10+0.05,repmat(0.25,6,1), ...
    [false;false;true;true;true;true],VariableNames={'Start','Target', ...
    'RestrictToLNeededPlusGE2','Comparison','MAEReduction', ...
    'MAEReductionLower95','MAEReductionUpper95','PracticalThreshold','PracticalEffect'});
start = [repmat("warm",12,1);repmat("cold",12,1)];
prices = repmat(repelem([1e-5;1e-4;1e-3;1e-2],3),2,1);
models = repmat(["constant";"DS0";"DS1"],8,1);
hf = table(start,prices,models,repmat(0.2,24,1),repmat(0.1,24,1), ...
    repmat(0.3,24,1),repmat(0.01,24,1),repmat(0.005,24,1), ...
    repmat(0.02,24,1),false(24,1),repmat(10,24,1), ...
    VariableNames={'Start','Price','Model','BudgetMismatchRate', ...
    'BudgetMismatchRateLower95','BudgetMismatchRateUpper95','MeanRegret', ...
    'RegretLower95','RegretUpper95','OptimalBudgetDominatesOver90Pct','CalibrationRows'});
artifact = struct('HT',struct('Scores',scores,'Comparisons',comparisons), ...
    'HF',struct('Scores',hf));
end
