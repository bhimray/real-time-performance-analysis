function files = plot_veos_reference_residuals(referenceFile, outputFolder, options)
    %PLOT_VEOS_REFERENCE_RESIDUALS Export saved reference histories for selected solves.
    arguments
        referenceFile (1,1) string
        outputFolder (1,1) string
        options.SolveIndices (:,1) double = []
    end
    saved = load(referenceFile, "study");
    study = saved.study;
    rows = (1:height(study.Summary)).';
    if ~isempty(options.SolveIndices)
        rows = rows(ismember(study.Summary.SolveIndex, options.SolveIndices));
        assert(~isempty(rows), 'ecu:NoSolves', 'No selected solves in this reference.');
    end
    if ~isfolder(outputFolder)
        mkdir(outputFolder)
    end
    files = strings(numel(rows),1);
    for k = 1:numel(rows)
        row = rows(k);
        result = study.Results{row};
        if isempty(result)
            continue
        end
        reference = result.Reference;
        attemptLabel = "accepted reference";
        if isempty(reference)
            attemptLabel = "unresolved attempt";
            reference = result.Continuation;
            if isempty(reference)
                reference = result.FromStart;
            end
        end
        if isempty(reference)
            continue
        end
        file = fullfile(outputFolder, "solve_" + study.Summary.SolveIndex(row) + ...
            "_" + string(study.Summary.Start(row)) + ".png");
        ecu.io.assertNewFile(file);
        fig = figure(Visible="off", Color="w");
        cleanup = onCleanup(@() close(fig));
        ax = axes(Parent=fig);
        residuals = abs(reference.Statistics(:,2:5));
        residuals(residuals == 0) = NaN;
        semilogy(ax, reference.Statistics(:,1), residuals, LineWidth=1.25);
        yline(ax, 1e-8, "--k");
        yline(ax, 1e-10, ":k");
        legend(ax, "Stationarity", "Equality", "Inequality", "Complementarity");
        xlabel(ax, "SQP iteration (0 = initial guess)");
        ylabel(ax, "Absolute residual");
        title(ax, "Solve " + study.Summary.SolveIndex(row) + " | " + ...
            string(study.Summary.Start(row)) + " | " + attemptLabel);
        grid(ax, "on");
        exportgraphics(fig, file, Resolution=160);
        files(k) = file;
        clear cleanup
    end
end
