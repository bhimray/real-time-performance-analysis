function test_veos_batch(projectRoot, studyFolder, outputFolder)
%TEST_VEOS_BATCH Check retained VEOS stages using a bounded saved-event fixture.
% Calls only already compiled solvers. Never generates a solver or edits a model.
    arguments
        projectRoot (1,1) string
        studyFolder (1,1) string
        outputFolder (1,1) string
    end
    samples = dir(fullfile(studyFolder,"samples_*.mat"));
    assert(~isempty(samples), 'Missing sample fixtures.');
    mkdir(outputFolder);
    for k = 1:min(2,numel(samples))
        sample = load(fullfile(samples(k).folder,samples(k).name));
        selected = find(ismember(sample.eventTable.SolverStatus,[2 4]),1);
        assert(~isempty(selected), 'Fixture must include a diagnostic event.');
        sample.eventTable = sample.eventTable(selected,:);
        sample.samples = sample.samples(selected,:);
        save(fullfile(outputFolder,samples(k).name), '-struct', 'sample', '-v7.3');
    end
    manifest = fullfile(projectRoot,"buildVEOS","windows_workflow_manifest.json");
    summary = step02_replay_veos_samples(outputFolder, ConfigFile=manifest);
    assert(all(summary.Events == 1) && all(summary.SolveErrors == 0) && ...
        all(summary.RecordingError == ""), 'Replay batch failed.');
    step03_reference_veos_samples(outputFolder);
    step05_compare_veos_reference_project(outputFolder);
    step06_test_veos_robust_qp(outputFolder);
    summary = run_veos_sample_labels(outputFolder,fullfile(outputFolder,"labels"));
    assert(all(summary.Error == ""), 'Labels failed.');
    replayFiles = dir(fullfile(outputFolder,"rec1_*","replay.mat"));
    for k = 1:numel(replayFiles)
        file = string(fullfile(replayFiles(k).folder,replayFiles(k).name));
        previous = findall(groot,'Type','figure');
        plot_veos_replay_samples(file);
        current = findall(groot,'Type','figure');
        close(setdiff(current,previous));
    end
    reference = dir(fullfile(outputFolder,"rec1_*","reference_mirror.mat"));
    plots = plot_veos_reference_residuals(fullfile(reference(1).folder,reference(1).name), ...
        fullfile(outputFolder,"figures"));
    assert(any(isfile(plots)), 'No saved-reference figure exported.');
    fprintf('PASS: two-record VEOS replay, MIRROR, PROJECT, ROBUST, labels and residual plots.\n');
end
