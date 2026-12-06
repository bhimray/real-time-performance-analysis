function plot_veos_replay_samples(replayFile, solveIndices)
    %PLOT_VEOS_REPLAY_SAMPLES Inspect recorded/replayed residuals for selected solves.
    arguments
        replayFile (1,1) string
        solveIndices (:,1) double = []
    end
    saved = load(replayFile, 'replay');
    replay = saved.replay;
    [~, recordingName] = fileparts(replay.RecordingFile);
    if isempty(solveIndices)
        solveIndices = replay.Events.SolveIndex;
    end
    [found, positions] = ismember(solveIndices, replay.Events.SolveIndex);
    assert(all(found), 'At least one requested solve index is absent from this replay file.');

    for k = reshape(positions, 1, [])
        trial = replay.Cases(k);
        record = trial.Record;
        fig = figure('Name', sprintf('%s | solve %d', recordingName, record.Index));
        layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
        title(layout, sprintf('%s | solve %d | %.6f s', recordingName, record.Index, record.Time_s), ...
            'Interpreter', 'none');

        recordedIterations = (0:size(record.RecordedResiduals,1)-1).';
        label = sprintf('Recorded (status %d)', record.RecordedStatus);
        plot_history(nexttile(layout, 1), nexttile(layout, 3), label, ...
            recordedIterations, record.RecordedResiduals, record.RecordedQpIterations);

        if trial.Error ~= ""
            ax = nexttile(layout, 2);
            text(ax, 0.05, 0.5, trial.Error, 'Interpreter', 'none');
            axis(ax, 'off');
            continue
        end
        stats = trial.Output.Statistics;
        label = sprintf('Offline replay (status %d)', trial.Output.Status);
        plot_history(nexttile(layout, 2), nexttile(layout, 4), label, ...
            stats(:,1), stats(:,2:5), stats(:,7));

    end

end

function plot_history(residualAxes, qpAxes, label, iterations, residuals, qpCounts)
    % Show raw zero residuals at eps on the log axis. Ignore QP count at iteration 0.
    displayResiduals = abs(residuals);
    displayResiduals(displayResiduals == 0) = eps;
    semilogy(residualAxes, iterations, displayResiduals, '.-');
    title(residualAxes, label);
    ylabel(residualAxes, 'Absolute outer-SQP residual (zeros at eps)');
    legend(residualAxes, 'Stationarity', 'Equality', 'Inequality', 'Complementarity', 'Location', 'best');
    grid(residualAxes, 'on');
    qpRows = iterations > 0;
    plot(qpAxes, iterations(qpRows), qpCounts(qpRows), '.-');
    ylabel(qpAxes, 'Inner QP iterations');
    xlabel(qpAxes, 'Outer SQP iteration');
    grid(qpAxes, 'on');
end
