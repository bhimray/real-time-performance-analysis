function tests = testIterationActivity
%TESTITERATIONACTIVITY Check row identity, missing data and the ten-run layout.
tests = functiontests(localfunctions);
end

function testMatchesConstraintKeysRatherThanRowOrder(testCase)
old = rows();
current = old([4 2 1 3], :);
current.State(current.Name == "road") = "at_bound";
current.State(current.Name == "obstacle 1") = "violated";
[total, groups, reason] = ecu.s4.analysis.compareActivityRows(old, current);
verifyEqual(testCase, total, 2);
verifyEqual(testCase, groups, [1 0 1 0]);
verifyEqual(testCase, reason, "");
end

function testUnavailableAndChangedKeysAreNotZero(testCase)
old = rows();
current = old;
current.State(1) = "invalid";
[total, groups, reason] = ecu.s4.analysis.compareActivityRows(old, current);
verifyTrue(testCase, isnan(total));
verifyTrue(testCase, all(isnan(groups)));
verifyNotEmpty(testCase, char(reason));
current = old;
current.Stage(1) = 7;
[total, ~, reason] = ecu.s4.analysis.compareActivityRows(old, current);
verifyTrue(testCase, isnan(total));
verifyNotEmpty(testCase, char(reason));
end

function testUnchangedAndFirstSolve(testCase)
old = rows();
[total, groups] = ecu.s4.analysis.compareActivityRows(old, old);
verifyEqual(testCase, total, 0);
verifyEqual(testCase, groups, zeros(1, 4));
[total, ~, reason] = ecu.s4.analysis.compareActivityRows(table(), old);
verifyTrue(testCase, isnan(total));
verifyNotEmpty(testCase, char(reason));
end

function testFigureHasTenAxesAndNativeTimeBands(testCase)
instance = repelem((1:5).', 2);
start = repmat(["warm"; "cold"], 5, 1);
artifact.Runs = table(instance, start, VariableNames={'Instance', 'Start'});
trace = table([0; 0.05; 0.15], [1; 3; 2], [true; true; true], ...
    [false; true; true], [NaN; 2; 0], [NaN; 1; 0], [NaN; 0; 0], ...
    [NaN; 1; 0], [NaN; 0; 0], VariableNames={'Time_s', 'Iterations', ...
    'ActivityAvailable', 'ComparisonAvailable', 'ChangedRows', 'ObstacleChangedRows', ...
    'EnvelopeChangedRows', 'RoadChangedRows', 'InputChangedRows'});
artifact.Traces = repmat({trace}, 10, 1);
fig = ecu.s4.plotting.plotIterationActivity(artifact, Visible="off");
cleanup = onCleanup(@() close(fig));
axesList = findall(fig, 'Type', 'axes');
verifyEqual(testCase, nnz(string({axesList.Tag}) ~= "ActivityColourScale"), 10);
surfaces = findall(fig, 'Type', 'surface');
verifyEqual(testCase, numel(surfaces), 10);
verifyEqual(testCase, surfaces(1).XData(1, :), [0 0.025 0.1 0.15], AbsTol=1e-12);
verifyEqual(testCase, surfaces(1).AlphaData(1, :), [0 1 1 1]);
verifyEqual(testCase, surfaces(1).CData(1, 2:3), [2 0]);
verifyEqual(testCase, size(surfaces(1).YData, 1), 2);
verifyEqual(testCase, numel(findall(fig, 'Type', 'line')), 10);
end

function value = rows()
value = table(zeros(4, 1), ["obstacle 1"; "vy"; "road"; "Fx"], ...
    repmat("lower", 4, 1), repmat("inactive", 4, 1), ...
    VariableNames={'Stage', 'Name', 'Side', 'State'});
end
