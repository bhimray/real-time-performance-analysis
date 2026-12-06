function allResults = step05_compare_veos_reference_project(resultsFolder, options)
    %STEP05_COMPARE_VEOS_REFERENCE_PROJECT Process saved VEOS recordings in an explicit study folder.
    arguments
        resultsFolder (1,1) string
        options.RecordingPattern (1,1) string = "rec1_*"
        options.ProjectFolder (1,1) string = fullfile(getenv("LOCALAPPDATA"), ...
            "ECUControl", "offline", "reference_project")
    end
    failures = 0;
    projectRoot = ecu.project.root();
    mirrorFiles = dir(fullfile(resultsFolder, options.RecordingPattern, 'reference_mirror.mat'));
    assert(~isempty(mirrorFiles), 'Run VEOS Step 3 first to create reference_mirror.mat files.');

    projectFolder = options.ProjectFolder;
    projectSolver = [];
    resultTables = cell(numel(mirrorFiles), 1);
    for k = 1:numel(mirrorFiles)
        mirrorFile = fullfile(mirrorFiles(k).folder, mirrorFiles(k).name);
        try
            saved = load(mirrorFile, 'study');
            mirror = saved.study;
            if isempty(projectSolver)
                config = mirror.Config;
                [projectSolver, projectOptions] = ecu.offline_analysis.load_compiled_solver( ...
                    projectFolder, projectRoot, config);
            end
            assert(isequaln(orderfields(mirror.Config), orderfields(config)), ...
                'The saved recording uses a different controller configuration.');
            check_reference_options(mirror.SolverOptions, projectOptions);

            [study, comparison] = compare_recording(mirror, projectSolver, projectOptions);
            outputFile = fullfile(mirrorFiles(k).folder, 'reference_project.mat');
            ecu.io.assertNewFile(outputFile);
            save(outputFile, 'study', 'comparison', 'mirrorFile', '-v7.3');
            resultTables{k} = comparison;
            fprintf('\n%s | %d paired rows\n', mirror.RecordingFile, height(comparison));
            disp(comparison);
            fprintf('Saved %s\n', outputFile);
        catch exception
            failures = failures + 1;
            warning('%s: %s', mirrorFile, exception.message);
        end
    end

    allResults = vertcat(resultTables{:});
    if ~isempty(allResults)
        fprintf('\nReference outcomes across the saved VEOS events\n');
        for start = ["warm", "cold"]
            rows = allResults(allResults.Start == start, :);
            print_outcomes(start, 'MIRROR', rows.MirrorStatus);
            print_outcomes(start, 'PROJECT', rows.ProjectStatus);
        end
    end

    assert(failures == 0, 'ecu:BatchErrors', '%d VEOS batch stage failures; inspect warnings.', failures);

end

function check_reference_options(mirror, project)
    assert(strcmp(mirror.regularize_method, 'MIRROR') && ...
        strcmp(project.regularize_method, 'PROJECT'), ...
        'Expected the MIRROR baseline and a compiled PROJECT solver.');
    assert(mirror.nlp_solver_max_iter == 500 && project.nlp_solver_max_iter == 500 && ...
        mirror.qp_solver_iter_max == 100 && project.qp_solver_iter_max == 100, ...
        'Both reference solvers must use 500 outer SQP and 100 inner QP iterations.');
    assert(strcmp(mirror.hpipm_mode, 'BALANCE') && strcmp(project.hpipm_mode, 'BALANCE'), ...
        'Step 5 requires HPIPM BALANCE for both reference solvers.');
    assert(isequaln(orderfields(rmfield(mirror, 'regularize_method')), ...
        orderfields(rmfield(project, 'regularize_method'))), ...
        'Reference solver options must match apart from the regularization method.');
end

function [study, comparison] = compare_recording(mirror, projectSolver, projectOptions)
    study = mirror;
    study.Profile = "reference_project";
    study.SolverOptions = projectOptions;
    study.Results = cell(size(mirror.Results));
    summary = mirror.Summary;
    summary.ReferenceStatus(:) = "not_run";
    summary.Route(:) = "";
    summary.Branch(:) = "";
    summary.FinalMaxResidual(:) = NaN;
    summary.Error(:) = "";

    comparison = mirror.Summary(:, {'SolveIndex','Time_s','SolverStatus','Start','OnlineStatus'});
    comparison.MirrorSQPIterations = NaN(height(summary), 1);
    comparison.ProjectSQPIterations = NaN(height(summary), 1);
    comparison.ScaledFirstInputDifference = NaN(height(summary), 1);
    inputScale = [9000; 9000; 6000]; % Same physical input scales as reference_for.

    for row = 1:height(summary)
        baseline = mirror.Results{row};
        if isempty(baseline) || mirror.Summary.Error(row) ~= ""
            summary.Error(row) = "Missing Step 3 baseline: " + mirror.Summary.Error(row);
            continue
        end
        if ~isempty(baseline.Reference)
            comparison.MirrorSQPIterations(row) = baseline.Reference.Iterations;
        end
        try
            % Reuse the exact online estimate used for the MIRROR comparison.
            online = baseline.Online;
            assert(online.Record.Index == summary.SolveIndex(row) && ...
                online.Record.Time_s == summary.Time_s(row), ...
                'The saved online result does not match the event row.');
            result = ecu.offline_analysis.reference_for(online.Record, summary.Start(row), ...
                [], projectSolver, mirror.Config, online);
            study.Results{row} = result;
            summary.ReferenceStatus(row) = result.ReferenceStatus;
            summary.Route(row) = result.Route;
            summary.Branch(row) = result.Branch;
            if ~isempty(result.Reference)
                summary.FinalMaxResidual(row) = result.Reference.MaxResidual;
                comparison.ProjectSQPIterations(row) = result.Reference.Iterations;
                if ~isempty(baseline.Reference)
                    delta = result.Reference.FirstInput - baseline.Reference.FirstInput;
                    comparison.ScaledFirstInputDifference(row) = norm(delta ./ inputScale);
                end
            end
        catch exception
            summary.Error(row) = string(exception.message);
        end
    end

    study.Summary = summary;
    comparison.MirrorStatus = mirror.Summary.ReferenceStatus;
    comparison.ProjectStatus = summary.ReferenceStatus;
    comparison.MirrorRoute = mirror.Summary.Route;
    comparison.ProjectRoute = summary.Route;
    comparison.MirrorBranch = mirror.Summary.Branch;
    comparison.ProjectBranch = summary.Branch;
    comparison.MirrorMaxResidual = mirror.Summary.FinalMaxResidual;
    comparison.ProjectMaxResidual = summary.FinalMaxResidual;
    comparison.MirrorError = mirror.Summary.Error;
    comparison.ProjectError = summary.Error;
end

function print_outcomes(start, method, status)
    fprintf('%s | %s | tight %d | loose %d | unresolved %d | unavailable %d\n', ...
        start, method, nnz(status == "resolved"), nnz(status == "ref_loose"), ...
        nnz(status == "unresolved"), nnz(~ismember(status, ["resolved","ref_loose","unresolved"])));
end
