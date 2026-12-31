function tests = testWarmVsColdBoxes
%TESTWARMVSCOLDBOXES Verify status counts, exact-only boxes and empty groups.
tests = functiontests(localfunctions);
end

function testStatusCountsAndStandardBoxes(testCase)
labels = fixture();
[fig,report] = ecu.s4.plotting.plotWarmVsCold(labels,Visible="off",DisplayCounts=false);
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,report.Counts.TotalLabels,[3;4]);
verifyEqual(testCase,report.Counts.ExactLabels,[1;2]);
verifyEqual(testCase,report.Counts.LowerBoundLabels,[1;1]);
verifyEqual(testCase,report.Counts.UnresolvedLabels,[1;1]);
verifyEqual(testCase,report.Counts.PlottedLabels,[1;2]);
verifyEqual(testCase,height(report.PlottedRows),3);
verifyTrue(testCase,all(report.PlottedRows.l_needed_status == "exact"));
boxes = findall(fig,'Type','boxchart');
verifyEqual(testCase,numel(boxes),2);
verifyEmpty(testCase,findall(fig,'Type','scatter'));
for box = boxes.'
    verifyEqual(testCase,box.MarkerStyle,'o');
end
end

function testAllUnresolvedIsExplicitAndNotZeroFilled(testCase)
labels = fixture();
labels.l_needed_status(:) = "unresolved";
[fig,report] = ecu.s4.plotting.plotWarmVsCold(labels,Visible="off",DisplayCounts=false);
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,report.Counts.UnresolvedLabels,[3;4]);
verifyEqual(testCase,height(report.PlottedRows),0);
verifyEmpty(testCase,findall(fig,'Type','boxchart'));
end

function testLowerBoundsAreCountedButNotPlotted(testCase)
labels = fixture();
labels.l_needed_status(:) = "lower_bound";
[fig,report] = ecu.s4.plotting.plotWarmVsCold(labels,Visible="off",DisplayCounts=false);
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,report.Counts.LowerBoundLabels,[3;4]);
verifyEqual(testCase,report.Counts.PlottedLabels,[0;0]);
verifyEmpty(testCase,report.PlottedRows);
verifyEmpty(testCase,findall(fig,'Type','boxchart'));
end

function testInvalidExactCountRejected(testCase)
labels = fixture();
labels.l_needed(1) = NaN;
verifyError(testCase,@() ecu.s4.plotting.plotWarmVsCold(labels,Visible="off"), ...
    'ecu:s4:WarmColdCounts');
end

function labels = fixture()
labels = table(["warm";"warm";"warm";"cold";"cold";"cold";"cold"], ...
    [0;60;NaN;1;2;60;NaN], ...
    ["exact";"lower_bound";"unresolved";"exact";"exact";"lower_bound";"unresolved"], ...
    VariableNames={'start','l_needed','l_needed_status'});
end
