function tests = testStateSweepPlots
%TESTSTATESWEEPPLOTS Verify 25-cell maps, censored labels and side comparisons.
tests = functiontests(localfunctions);
end

function testAllCellsAndStatusesArePreserved(testCase)
points = fixture();
[figures,report] = ecu.s4.plotting.plotStateSweep(points,Visible="off");
cleanup = onCleanup(@() closeFigures(figures));
verifyEqual(testCase,height(report.Points),25);
verifyEqual(testCase,report.Summary.ExactPoints,23);
verifyEqual(testCase,report.Summary.LowerBoundPoints,1);
verifyEqual(testCase,report.Summary.UnresolvedPoints,1);
verifyEqual(testCase,report.Summary.ExactMinimum,3);
verifyEqual(testCase,report.Summary.ExactMaximum,25);
verifyEqual(testCase,report.Summary.CentreCount,13);
verifyEqual(testCase,report.Summary.ChangedSidePoints,1);
verifyEqual(testCase,report.Summary.UnknownSidePoints,1);
im = findall(figures.Maps,'Type','image');
verifyEqual(testCase,numel(im),1);
verifyEqual(testCase,nnz(im.AlphaData),23);
verifyTrue(testCase,isnan(im.CData(1,1)));
end

function testFiveProblemsProduceFiveMaps(testCase)
points = fixture();
allPoints = points;
for problem = 2:5
    copy = points;
    copy.Instance(:) = problem;
    copy.Recording(:) = "synthetic_"+problem;
    allPoints = [allPoints;copy]; %#ok<AGROW>
end
[figures,report] = ecu.s4.plotting.plotStateSweep(allPoints,Visible="off");
cleanup = onCleanup(@() closeFigures(figures));
verifyEqual(testCase,height(report.Points),125);
verifyEqual(testCase,height(report.Summary),5);
images = findall(figures.Maps,'Type','image');
verifyEqual(testCase,numel(images),5);
for image = images.'
    verifyEqual(testCase,image.Parent.CLim,[0 25]);
end
end

function points = fixture()
[speed,lateral] = meshgrid([-2 -1 0 1 2],[-0.5 -0.25 0 0.25 0.5]);
status = repmat("exact",25,1);
status(1) = "lower_bound";
status(2) = "unresolved";
counts = (1:25).';
counts(1) = 60;
counts(2) = NaN;
side1 = ones(25,1);
side1(3) = -1;
side1(5) = NaN;
points = table(ones(25,1),repmat("synthetic",25,1),ones(25,1), ...
    lateral(:),speed(:),counts,status,side1,ones(25,1), ...
    VariableNames={'Instance','Recording','k','LateralOffset_m','SpeedOffset_mps', ...
    'RequiredIterations','LabelStatus','Side1','Side2'});
end

function closeFigures(figures)
close(figures.Maps);
close(figures.Summary);
end
