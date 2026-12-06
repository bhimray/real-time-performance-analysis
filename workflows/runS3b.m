function run = runS3b(options)
    %RUNS3B Reproduce saved VEOS labels or execute the explicit serial VEOS pipeline.
    % Reproduction uses existing references. Execute requires matching cached solvers.
    arguments
        options.Root (1,1) string = ecu.project.root()
        options.Mode (1,1) string {mustBeMember(options.Mode,["reproduce","execute"])} = "reproduce"
        options.StudyFolder (1,1) string = ""
        options.ReadableFiles (:,1) string = strings(0,1)
        options.AllSamples (1,1) logical = true
        options.TimeWindow (1,2) double = [-Inf Inf]
        options.CompareProject (1,1) logical = false
        options.RobustQp (1,1) logical = false
    end
    root = options.Root;
    if options.Mode == "reproduce"
        assert(isfolder(options.StudyFolder), 'ecu:StudyRequired', ...
            'Pass StudyFolder containing rec1_*/reference_mirror.mat. See inventoryResults.');
        references = dir(fullfile(options.StudyFolder,"rec1_*","reference_mirror.mat"));
        assert(~isempty(references), 'ecu:NoReferences', 'No saved VEOS references in this study.');
        inputs = string(fullfile({references.folder},{references.name})).';
    else
        assert(~isempty(options.ReadableFiles) && all(isfile(options.ReadableFiles)), ...
            'ecu:ReadableFiles', 'Execute requires explicit readable recording files.');
        inputs = options.ReadableFiles;
        assert(~options.RobustQp || options.CompareProject, ...
            'ecu:ProjectRequired', 'RobustQp requires CompareProject=true.');
    end
    run = ecu.io.runDirectory("S3b", "veos-reference", Root=root, Inputs=inputs);
    try
        studyFolder = options.StudyFolder;
        if options.Mode == "execute"
            studyFolder = fullfile(run, "processed");
            step01_prepare_veos_samples(options.ReadableFiles, studyFolder, ...
                AllSamples=options.AllSamples, TimeWindow=options.TimeWindow);
            replaySummary = step02_replay_veos_samples(studyFolder);
            writetable(replaySummary, fullfile(run,"tables","replay-summary.csv"));
            assert(all(replaySummary.RecordingError == "") && all(replaySummary.SolveErrors == 0), ...
                'ecu:ReplayErrors', 'Replay errors saved; inspect the run before continuing.');
            step03_reference_veos_samples(studyFolder);
            if options.CompareProject
                step05_compare_veos_reference_project(studyFolder)
            end
            if options.RobustQp
                step06_test_veos_robust_qp(studyFolder)
            end
        end
        summary = run_veos_sample_labels(studyFolder, fullfile(run,"processed","labels"));
        writetable(summary, fullfile(run,"tables","label-batch-summary.csv"));
        assert(all(summary.Error == ""), 'ecu:LabelErrors', 'Label errors are saved in the batch summary.');
        status = "completed";
        if any(summary.ProcessingErrors > 0)
            status = "completed_with_processing_errors";
        end
    catch exception
        manifestFile = fullfile(run, "manifest.json");
        manifest = jsondecode(fileread(manifestFile));
        manifest.status = "failed";
        manifest.options = options;
        ecu.simulation.write_json(manifestFile, manifest);
        ecu.simulation.write_json(fullfile(run,"reports","failure.json"), ...
            struct('identifier',string(exception.identifier),'message',string(exception.message)));
        rethrow(exception)
    end
    manifestFile = fullfile(run, "manifest.json");
    manifest = jsondecode(fileread(manifestFile));
    manifest.status = status;
    manifest.options = options;
    ecu.simulation.write_json(manifestFile, manifest);
    fprintf('S3b %s: %s\n', options.Mode, run);
end
