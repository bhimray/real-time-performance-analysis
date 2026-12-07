function tests = testOutputContract
%TESTOUTPUTCONTRACT Exercise storage contracts with synthetic text, not MAT data.
    tests = functiontests(localfunctions);
end

function setup(testCase)
    fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
    testCase.TestData.workingFolder = string(fixture.Folder);
end

function testRecordingReplacement(testCase)
    root = testCase.TestData.workingFolder;
    source = makeText(root,"rec1_041_warm.txt");
    otherSource = makeText(root,"rec1_042_cold.txt");
    first = ecu.io.runDirectory("S3b","analysis",Root=root,Inputs=source);
    otherRecord = ecu.io.runDirectory("S3b","analysis",Root=root,Inputs=otherSource);
    otherAnalysis = ecu.io.runDirectory("S3b","other",Root=root,Inputs=source);
    stale = makeText(first,"stale.txt");
    keepRecord = makeText(otherRecord,"keep.txt");
    keepAnalysis = makeText(otherAnalysis,"keep.txt");
    again = ecu.io.runDirectory("S3b","analysis",Root=root,Inputs=source);
    testCase.verifyEqual(first,again);
    testCase.verifyFalse(isfile(stale));
    testCase.verifyTrue(isfile(source) && isfile(keepRecord) && isfile(keepAnalysis));
end

function testReadableRecordingNames(testCase)
    root = testCase.TestData.workingFolder;
    for number = [13,14]
        parent = fullfile(root,"rec1_"+number+"_readable");
        mkdir(parent);
        source = makeText(parent,"record_readable.txt");
        output = ecu.io.runDirectory("S3b","analysis",Root=root,Inputs=source);
        [~,name] = fileparts(output);
        testCase.verifyEqual(name,"rec1_"+number);
    end
end

function testBatchOrdering(testCase)
    root = testCase.TestData.workingFolder;
    sources = [makeText(root,"rec1_041_warm.txt");makeText(root,"rec1_042_cold.txt")];
    first = ecu.io.runDirectory("S3b","batch",Root=root,Inputs=sources);
    second = ecu.io.runDirectory("S3b","batch",Root=root,Inputs=flipud(sources));
    testCase.verifyEqual(first,second);
end

function testDifferentBatchCannotReplace(testCase)
    root = testCase.TestData.workingFolder;
    sources = strings(4,1);
    for k = 1:4
        sources(k) = makeText(root,"rec1_00"+k+"_warm.txt");
    end
    first = ecu.io.runDirectory("S3b","batch",Root=root,Inputs=sources([1,2,4]));
    keep = makeText(first,"keep.txt");
    testCase.verifyError(@() ecu.io.runDirectory("S3b","batch",Root=root, ...
        Inputs=sources([1,3,4])),"ecu:RecordingCollision");
    testCase.verifyTrue(isfile(keep));
end

function testRawInputProtection(testCase)
    root = testCase.TestData.workingFolder;
    parent = fullfile(root,"inputs");
    mkdir(parent);
    source = makeText(parent,"raw.txt");
    testCase.verifyError(@() ecu.io.namedDirectory(root,"inputs",Inputs=source),"ecu:InputInsideOutput");
    testCase.verifyTrue(isfile(source));
    testCase.verifyError(@() ecu.io.namedDirectory(root,"../escape"),"ecu:OutputName");
end

function testSimulationLock(testCase)
    root = testCase.TestData.workingFolder;
    identity = struct('id','F1_I0001_cap200','sha256','synthetic');
    [first,release] = ecu.simulation.prepare_run_directory(root,identity); %#ok<ASGLU>
    stale = makeText(string(first),"stale.txt");
    testCase.verifyError(@() ecu.simulation.prepare_run_directory(root,identity),"ecu:RunDirectoryBusy");
    clear release
    [second,release] = ecu.simulation.prepare_run_directory(root,identity); %#ok<ASGLU>
    testCase.verifyEqual(string(first),string(second));
    testCase.verifyFalse(isfile(stale));
    clear release
end

function testResultInterface(testCase)
    testCase.verifyError(@() ecu.offline_analysis.save_results(struct(),testCase.TestData.workingFolder), ...
        "ecu:ResultContract");
end

function file = makeText(parent, name)
    file = fullfile(parent,name);
    fileId = fopen(file,'w');
    assert(fileId>=0);
    cleanup = onCleanup(@() fclose(fileId));
    fprintf(fileId,'synthetic input');
end
