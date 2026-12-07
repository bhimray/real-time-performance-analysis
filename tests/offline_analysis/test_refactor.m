function test_refactor(projectRoot, referenceFile)
%TEST_REFACTOR Verify path/storage contracts and exact saved-reference label replay.
    arguments
        projectRoot (1,1) string
        referenceFile (1,1) string
    end
    assert(ecu.project.root() == projectRoot);
    assert(ecu.io.dataRoot(projectRoot) == fullfile(projectRoot,"data"));
    paths = ecu.project.setupPaths(projectRoot);
    assert(~any(contains(paths, fullfile(projectRoot,"data"))));
    assert(~any(contains(paths, fullfile(projectRoot,"buildVEOS"))));
    assert(any(paths == fullfile(projectRoot,"scripts","build")));
    root = string(tempname);
    mkdir(root);
    oldPath = path;
    cleanup = onCleanup(@() cleanupFixture(root,oldPath));
    mkdir(fullfile(root,"scripts","future","nested"));
    discovered = ecu.project.setupPaths(root);
    assert(any(discovered == fullfile(root,"scripts","future","nested")));
    first = ecu.io.runDirectory("S3b","test", Root=root);
    second = ecu.io.runDirectory("S3b","test", Root=root);
    assert(first == second && isfile(fullfile(first,"manifest.json")));
    identity = struct('id','refactor_lock','sha256','temporary-fixture');
    simulationRoot = fullfile(root,"simulation");
    % Keep the cleanup handle alive until clear releases the exclusive lock.
    [simulationFirst, release] = ecu.simulation.prepare_run_directory(simulationRoot,identity); %#ok<ASGLU>
    marker = fullfile(simulationFirst,"data","preserved.txt");
    handle = fopen(marker,'w');
    fprintf(handle,'immutable fixture');
    fclose(handle);
    busy = false;
    try
        ecu.simulation.prepare_run_directory(simulationRoot,identity);
    catch exception
        busy = strcmp(exception.identifier,"ecu:RunDirectoryBusy");
    end
    assert(busy, 'An active settings lock must reject a concurrent run.');
    clear release
    [simulationSecond, release] = ecu.simulation.prepare_run_directory(simulationRoot,identity); %#ok<ASGLU>
    assert(strcmp(simulationFirst,simulationSecond) && ~isfile(marker));
    clear release
    rejected = false;
    try
        ecu.io.runDirectory("S3b","../escape", Root=root);
    catch exception
        rejected = strcmp(exception.identifier,"ecu:ExperimentName");
    end
    assert(rejected, 'A traversal experiment name must be rejected.');
    original = load(fullfile(fileparts(referenceFile),"labels_reference_mirror.mat"));
    output = ecu.offline_analysis.labelVeosRecording(referenceFile, fullfile(first,"processed"));
    actual = load(output);
    assert(isequaln(actual.labels,original.labels), 'Saved numerical labels changed.');
    assert(isequaln(actual.histories,original.histories), 'Saved label histories changed.');
    assert(isequaln(actual.labelSummary,original.labelSummary), 'Label/error counts changed.');
    outputAgain = ecu.offline_analysis.labelVeosRecording(referenceFile,fullfile(first,"processed"));
    repeated = load(outputAgain);
    assert(isequaln(repeated.labels,original.labels));
    other = ecu.io.namedDirectory(fullfile(root,"separate"),"rec1_042_cold");
    fid = fopen(fullfile(other,"keep.txt"),'w'); fclose(fid);
    rawInput = fullfile(other,"keep.txt");
    refused = false;
    try
        ecu.io.namedDirectory(fullfile(root,"separate"),"rec1_042_cold",Inputs=rawInput);
    catch exception
        refused = strcmp(exception.identifier,"ecu:InputInsideOutput");
    end
    assert(refused && isfile(rawInput));
    fprintf('PASS: bootstrap paths, recording replacement, traversal rejection, exact labels/histories, raw-input protection.\n');
end

function cleanupFixture(folder, oldPath)
    path(oldPath);
    folder = string(java.io.File(char(folder)).getCanonicalPath());
    temporaryRoot = string(java.io.File(tempdir).getCanonicalPath());
    assert(startsWith(folder,temporaryRoot + filesep), 'Refusing cleanup outside the temporary root.');
    rmdir(folder,'s');
end
