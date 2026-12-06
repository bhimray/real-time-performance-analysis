function evidence = test_saved_reproduction(projectRoot, outputRoot)
%TEST_SAVED_REPRODUCTION Reproduce every saved VEOS label study and compare exactly.
    arguments
        projectRoot (1,1) string
        outputRoot (1,1) string
    end
    studies = [fullfile(ecu.io.legacyResults(projectRoot),"VEOS","S3B"); ...
        fullfile(ecu.io.legacyResults(projectRoot),"VEOS","a6","S3B")];
    evidence = table(studies,zeros(2,1),zeros(2,1),strings(2,1), ...
        'VariableNames',{'Study','Recordings','LabelRows','Output'});
    for k = 1:numel(studies)
        run = runS3b(Root=outputRoot, Mode="reproduce", StudyFolder=studies(k));
        files = dir(fullfile(run,"processed","labels","rec1_*","labels_reference_mirror.mat"));
        assert(~isempty(files), 'No labels reproduced.');
        for file = files.'
            [~, recording] = fileparts(file.folder);
            actual = load(fullfile(file.folder,file.name));
            original = load(fullfile(studies(k),recording,file.name));
            assert(isequaln(actual.labels,original.labels));
            assert(isequaln(actual.histories,original.histories));
            assert(isequaln(actual.labelSummary,original.labelSummary));
            evidence.LabelRows(k) = evidence.LabelRows(k) + height(actual.labels);
        end
        manifest = jsondecode(fileread(fullfile(run,"manifest.json")));
        assert(ismember(string(manifest.status),["completed","completed_with_processing_errors"]));
        evidence.Recordings(k) = numel(files);
        evidence.Output(k) = run;
    end
    assert(sum(evidence.Recordings) == 13, 'Update the fixture inventory if saved references change.');
    fprintf('PASS: all %d saved VEOS recordings, %d labels and histories exactly reproduced.\n', ...
        sum(evidence.Recordings),sum(evidence.LabelRows));
end
