function tests = testAnalysisSubset
%TESTANALYSISSUBSET Native time selection and reference-decision safety gates.
tests = functiontests(localfunctions);
end

function testDistinctNearestSamples(testCase)
records = fixture();
selected = ecu.s3b.sample_analysis.selectWindowRecords(records,[1 3],3);
verifyEqual(testCase,[selected.Index],[11 14 18]);
verifyEqual(testCase,[selected.Time_s],[1.000123 2.05 2.900456]);
end

function testShortageDoesNotInventSamples(testCase)
records = fixture();
verifyError(testCase,@() ecu.s3b.sample_analysis.selectWindowRecords(records,[1 3],8), ...
    'ecu:s3b:TimeWindowShortage');
end

function testMissingComparisonCannotChoose(testCase)
choice = ecu.s4.analysis.referenceDecision(struct());
verifyEqual(testCase,choice.Status,"blocked");
verifyEqual(testCase,choice.Profile,"");
end

function testBothReferenceRecommendations(testCase)
for variant = ["MIRROR","PROJECT"]
    measurements = struct();
    measurements.CampaignChoice = variant;
    measurements.PairedCoverageComplete = true;
    measurements.FallbackRequired = false;
    choice = ecu.s4.analysis.referenceDecision(measurements);
    verifyEqual(testCase,choice.Status,"selected");
    verifyEqual(testCase,choice.Profile,"reference_"+lower(variant));
end
end

function testFallbackRequiresReview(testCase)
measurements = struct();
measurements.CampaignChoice = "PROJECT";
measurements.PairedCoverageComplete = true;
measurements.FallbackRequired = true;
choice = ecu.s4.analysis.referenceDecision(measurements);
verifyEqual(testCase,choice.Status,"review_required");
verifyEqual(testCase,choice.Profile,"");
end

function testIncompleteGridCannotChoose(testCase)
measurements = struct();
measurements.CampaignChoice = "MIRROR";
measurements.PairedCoverageComplete = false;
measurements.FallbackRequired = false;
choice = ecu.s4.analysis.referenceDecision(measurements);
verifyEqual(testCase,choice.Status,"blocked");
verifyEqual(testCase,choice.Profile,"");
end

function records = fixture()
indices = [11 12 14 16 18];
times = [1.000123 1.4 2.05 2.5 2.900456];
records = repmat(struct('Index',0,'Time_s',0),numel(indices),1);
for row = 1:numel(indices)
    records(row).Index = indices(row);
    records(row).Time_s = times(row);
end
end
