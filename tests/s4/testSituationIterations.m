function tests = testSituationIterations
%TESTSITUATIONITERATIONS Verify record windows, ties and panel-specific filtering.
tests = functiontests(localfunctions);
end

function testContinuousWindowsDoNotDependOnTieOrdering(testCase)
x = [1; 1; 1; 2; 3];
y = [0; 9; 1; 6; 7];
a = ecu.s4.processing.situationMedian(x, y, Window=3);
order = [3 1 2 4 5];
b = ecu.s4.processing.situationMedian(x(order), y(order), Window=3);
verifyEqual(testCase, a, b);
verifyEqual(testCase, a.MedianIterations(1), 1);
verifyEqual(testCase, a.WindowRows(2), 5);
end

function testDiscreteMedianUsesOnlyThatCount(testCase)
t = ecu.s4.processing.situationMedian([1; 1; 2; 2], [1; 9; 3; 5], Discrete=true);
verifyEqual(testCase, t.X, [1; 2]);
verifyEqual(testCase, t.MedianIterations, [1; 3]);
verifyEqual(testCase, t.WindowRows, [2; 2]);
end

function testMissingFeaturesDoNotExcludeOtherPanels(testCase)
data = fixture();
result = ecu.s4.processing.prepareSituationRows(data, Window=3);
c = result.Coverage;
verifyEqual(testCase, c.PlottedRecords, [3; 3; 3; 3; 2; 3; 2; 3]);
verifyEqual(testCase, c.ExcludedMissingX, [0; 0; 0; 0; 1; 0; 1; 0]);
verifyEqual(testCase, c.ExcludedNonExact, ones(8, 1));
verifyTrue(testCase, all(result.PlottedRows.RequiredIterations < 60));
end

function testFourPanelsAndSeparateStartCurves(testCase)
result = ecu.s4.processing.prepareSituationRows(fixture(), Window=3);
result.Family = "F1";
result.Cohort = "development";
fig = ecu.s4.plotting.plotSituationIterations(result, Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase, numel(findall(fig, 'Type', 'axes')), 4);
verifyEqual(testCase, numel(findall(fig, 'Type', 'scatter')), 8);
verifyEqual(testCase, numel(findall(fig, 'Type', 'line')), 8);
verifyEqual(testCase, numel(findall(fig, 'Type', 'legend')), 1);
warm = result.Medians(result.Medians.Start == "warm", :);
cold = result.Medians(result.Medians.Start == "cold", :);
verifyTrue(testCase, all(warm.MedianIterations <= 3));
verifyTrue(testCase, all(cold.MedianIterations >= 5));
end

function data = fixture()
data = table(repmat("F1", 8, 1), repmat([1; 1; 2; 2], 2, 1), ...
    repmat(["a"; "a"; "b"; "b"], 2, 1), repmat([1; 9; 1; 9], 2, 1), ...
    [repmat("warm", 4, 1); repmat("cold", 4, 1)], repmat("training", 8, 1), ...
    [0; 2; 3; 60; 5; 7; 9; NaN], ...
    ["exact"; "exact"; "exact"; "lower_bound"; "exact"; "exact"; "exact"; "unresolved"], ...
    repmat([20; 21; 22; 23], 2, 1), repmat([3; 2; 1; 0.5], 2, 1), ...
    [0; NaN; 2; 3; 0; 1; 2; 3], [NaN; 0.1; 0.2; 0.3; 0.1; 0.2; 0.3; 0.4], ...
    VariableNames={'family', 'instance', 'recording', 'k', 'start', 'split', ...
    'l_needed', 'l_needed_status', 'vx_mps', 'obstacle1_distance', ...
    'current_noninactive_count', 'prediction_error_norm'});
end
