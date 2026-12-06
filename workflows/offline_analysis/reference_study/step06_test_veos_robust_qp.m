function step06_test_veos_robust_qp(resultsFolder, options)
    %STEP06_TEST_VEOS_ROBUST_QP Process saved VEOS recordings in an explicit study folder.
    arguments
        resultsFolder (1,1) string
        options.RecordingPattern (1,1) string = "rec1_*"
    end
    failures = 0;
    projectRoot = ecu.project.root();
    recordings = dir(fullfile(resultsFolder, options.RecordingPattern, 'reference_mirror.mat'));
    assert(~isempty(recordings), 'Run VEOS Steps 3 and 5 first.');

    for method = ["MIRROR", "PROJECT"]
        try
            robust100 = run_variant(recordings, method, 100, projectRoot);
            print_summary(method, "BALANCE", 100, robust100, "Baseline");
            print_summary(method, "ROBUST", 100, robust100, "Robust");

            qpCount = sum(robust100.RobustQPs);
            nonzeroCount = sum(robust100.RobustNonzeroQPs);
            if 100 * nonzeroCount > qpCount
                fprintf('%s ROBUST/100 exceeded 1%%. Trying ROBUST/200.\n', method);
                robust200 = run_variant(recordings, method, 200, projectRoot);
                print_summary(method, "ROBUST", 200, robust200, "Robust");
            else
                fprintf('%s ROBUST/100 did not exceed 1%%. Skipping ROBUST/200.\n', method);
            end
        catch exception
            failures = failures + 1;
            warning('%s Step 6: %s', method, exception.message);
        end
    end

    assert(failures == 0, 'ecu:BatchErrors', '%d VEOS batch stage failures; inspect warnings.', failures);

end

function allRows = run_variant(recordings, method, qpLimit, projectRoot)
    profile = "reference_" + lower(method);
    variant = profile + "_robust_" + qpLimit;
    solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', variant);
    assert(isfile(fullfile(solverFolder, 'ocp.json')) && ...
        isfile(fullfile(solverFolder, 'offline_build.mat')), ...
        ['Compile %s before running this stage. Use the configuration from the saved ' ...
        'VEOS reference and call create_solver(config, projectRoot, "%s", %d).'], ...
        variant, profile, qpLimit);

    solver = [];
    resultTables = cell(numel(recordings), 1);
    for k = 1:numel(recordings)
        folder = recordings(k).folder;
        baselineFile = fullfile(folder, profile + ".mat");
        assert(isfile(baselineFile), 'Missing baseline: %s.', baselineFile);
        saved = load(baselineFile, 'study');
        baseline = saved.study;
        if isempty(solver)
            config = baseline.Config;
            [solver, options] = ecu.offline_analysis.load_compiled_solver(solverFolder, projectRoot, config);
        end
        assert(isequaln(orderfields(baseline.Config), orderfields(config)), ...
            'The solver must match the saved configuration in %s.', baselineFile);
        check_options(baseline.SolverOptions, options, method, qpLimit);

        [study, comparison] = run_recording(baseline, solver, options, variant);
        outputFile = fullfile(folder, variant + ".mat");
        ecu.io.assertNewFile(outputFile);
        save(outputFile, 'study', 'comparison', 'baselineFile', '-v7.3');
        fprintf('Saved %s\n', outputFile);
        resultTables{k} = comparison;
    end
    allRows = vertcat(resultTables{:});
    assert(sum(allRows.RobustQPs) > 0, 'Missing reference QP statistics for %s.', variant);
end

function check_options(balance, robust, method, qpLimit)
    assert(strcmp(balance.regularize_method, method) && ...
        strcmp(balance.hpipm_mode, 'BALANCE') && ...
        balance.nlp_solver_max_iter == 500 && balance.qp_solver_iter_max == 100, ...
        'Expected the %s BALANCE baseline with 500 outer SQP and 100 inner QP iterations.', method);
    expected = balance;
    expected.hpipm_mode = 'ROBUST';
    expected.qp_solver_iter_max = qpLimit;
    assert(isequaln(orderfields(expected), orderfields(robust)), ...
        'The %s ROBUST build must match its baseline apart from HPIPM mode and QP limit.', method);
end

function [study, comparison] = run_recording(baseline, solver, options, variant)
    study = baseline;
    study.Profile = variant;
    study.SolverOptions = options;
    study.Results = cell(size(baseline.Results));
    summary = baseline.Summary;

    comparison = summary(:, {'SolveIndex','Time_s','SolverStatus','Start','OnlineStatus'});
    comparison.BaselineStatus = summary.ReferenceStatus;
    comparison.BaselineMaxResidual = summary.FinalMaxResidual;
    comparison.BaselineSQPIterations = NaN(height(summary), 1);
    comparison.BaselineQPs = zeros(height(summary), 1);
    comparison.BaselineNonzeroQPs = zeros(height(summary), 1);
    comparison.RobustSQPIterations = NaN(height(summary), 1);
    comparison.RobustQPs = zeros(height(summary), 1);
    comparison.RobustNonzeroQPs = zeros(height(summary), 1);

    for row = 1:height(summary)
        previous = baseline.Results{row};
        assert(~isempty(previous) && summary.Error(row) == "", ...
            'Missing baseline at %s, solve %d, %s start.', ...
            baseline.RecordingFile, summary.SolveIndex(row), summary.Start(row));
        online = previous.Online;
        assert(online.Record.Index == summary.SolveIndex(row) && ...
            online.Record.Time_s == summary.Time_s(row), ...
            'The saved online solve does not match the baseline event.');
        result = ecu.offline_analysis.reference_for(online.Record, summary.Start(row), ...
            [], solver, baseline.Config, online);

        study.Results{row} = result;
        summary.ReferenceStatus(row) = result.ReferenceStatus;
        summary.Route(row) = result.Route;
        summary.Branch(row) = result.Branch;
        [summary.FinalMaxResidual(row), comparison.RobustSQPIterations(row)] = ...
            accepted_metrics(result.Reference);
        [~, comparison.BaselineSQPIterations(row)] = accepted_metrics(previous.Reference);
        [comparison.BaselineQPs(row), comparison.BaselineNonzeroQPs(row)] = count_qps(previous);
        [comparison.RobustQPs(row), comparison.RobustNonzeroQPs(row)] = count_qps(result);
    end

    study.Summary = summary;
    comparison.RobustStatus = summary.ReferenceStatus;
    comparison.RobustMaxResidual = summary.FinalMaxResidual;
end

function [total, nonzero] = count_qps(result)
    % The selected Reference duplicates one of these attempts. Count only the
    % original-guess and continuation attempts, including unresolved ones.
    total = 0;
    nonzero = 0;
    for attempt = {result.FromStart, result.Continuation}
        if isempty(attempt{1})
            continue
        end
        stats = attempt{1}.Statistics;
        qpRows = stats(:,1) > 0 & stats(:,1) <= attempt{1}.Iterations;
        statuses = stats(qpRows,6);
        assert(all(isfinite(statuses)), 'Reference QP statuses must be finite.');
        total = total + numel(statuses);
        nonzero = nonzero + nnz(statuses ~= 0);
    end
end

function [residual, iterations] = accepted_metrics(reference)
    residual = NaN;
    iterations = NaN;
    if ~isempty(reference)
        residual = reference.MaxResidual;
        iterations = reference.Iterations;
    end
end

function print_summary(method, mode, qpLimit, rows, prefix)
    fprintf('\n%s | %s/%d | %d paired cases\n', method, mode, qpLimit, height(rows));
    for start = ["all", "warm", "cold"]
        selected = start == "all" | rows.Start == start;
        status = rows.(prefix + "Status")(selected);
        qpCount = sum(rows.(prefix + "QPs")(selected));
        nonzero = sum(rows.(prefix + "NonzeroQPs")(selected));
        fprintf(['  %s | %d/%d nonzero QP statuses (%.3f%%) | ' ...
            'tight %d | loose %d | unresolved %d\n'], ...
            start, nonzero, qpCount, 100 * nonzero / qpCount, ...
            nnz(status == "resolved"), nnz(status == "ref_loose"), nnz(status == "unresolved"));
    end
end
