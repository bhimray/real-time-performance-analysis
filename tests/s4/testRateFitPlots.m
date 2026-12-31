function tests = testRateFitPlots
%TESTRATEFITPLOTS Check paired scatter membership and log-axis presentation.
tests = functiontests(localfunctions);
end

function testPairMasksAndEqualityLines(testCase)
fits = fixture();
[fig,report] = ecu.s4.plotting.plotRateFits(fits,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyEqual(testCase,report.RatePairIncluded,[true;false;false;true;false]);
verifyEqual(testCase,report.FirstStepPairIncluded,[true;false;false;false;false]);
verifyEqual(testCase,report.qError,fits.qError);
axesList = findall(fig,'Type','axes');
verifyEqual(testCase,numel(axesList),2);
for ax = axesList.'
    verifyEqual(testCase,ax.XScale,'log');
    verifyEqual(testCase,ax.YScale,'log');
    verifyEqual(testCase,ax.XLim,ax.YLim);
    reference = findobj(ax,'Type','line','DisplayName','Equality');
    verifyEqual(testCase,numel(reference),1);
    verifyEqual(testCase,reference.XData,reference.YData);
end
points = findall(fig,'Type','scatter');
% A growing tail (>1) stays visible rather than being clipped to contraction.
verifyTrue(testCase,any(arrayfun(@(p) any(p.XData > 1),points)));
end

function testNoValidPairsRemainVisibleAsMissing(testCase)
fits = fixture();
fits.qError(:) = 0;
[fig,report] = ecu.s4.plotting.plotRateFits(fits,Visible="off");
cleanup = onCleanup(@() close(fig));
verifyFalse(testCase,any(report.RatePairIncluded));
verifyFalse(testCase,any(report.FirstStepPairIncluded));
verifyEmpty(testCase,findall(fig,'Type','scatter'));
end

function testMissingSchemaRejected(testCase)
verifyError(testCase,@() ecu.s4.plotting.plotRateFits(table(),Visible="off"), ...
    'ecu:s4:RatePlotColumns');
end

function fits = fixture()
fits = table((1:5).',repmat("synthetic",5,1),ones(5,1), ...
    ["training";"training";"calibration";"calibration";"training"], ...
    ["fitted";"fitted";"fitted";"fitted";"invalid_tail_endpoint"], ...
    [0.1;0;NaN;1.5;0.3],[0.2;0.1;0.1;2;0.2],[0.5;0.2;0.1;0;0.2], ...
    VariableNames={'instance','recording','k','split','reason', ...
    'qError','qResidual','firstRatio'});
end
