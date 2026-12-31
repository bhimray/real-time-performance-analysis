function fig = plotSituationIterations(result, options)
%PLOTSITUATIONITERATIONS Four pooled situation/required-iteration comparisons.
% X: physical situation variables; Y: exact l_needed. Lines are per-start medians.
arguments
    result (1,1) struct
    options.Title (1,1) string = "Required SQP iterations versus vehicle situation"
    options.Visible (1,1) string {mustBeMember(options.Visible, ["on", "off"])} = "on"
    options.IterationLimits double = []
    options.XLimits (1,1) struct = struct()
    options.PanelTitles (1,4) string = ["Longitudinal speed", "Distance to obstacle 1", ...
        "Constraint activity at return", "State prediction error"]
    options.XLabels (1,4) string = ["Longitudinal speed [m/s]", "Normalized obstacle distance, d_1 [-]", ...
        "At-bound or violated constraint rows", "Scaled prediction-error norm [-]"]
    options.YLabel (1,1) string = "Required SQP iterations"
end
fields = ["vx_mps", "obstacle1_distance", "current_noninactive_count", "prediction_error_norm"];
colours = [0.10 0.45 0.75; 0.85 0.40 0.10];
starts = ["warm", "cold"];
limits = options.IterationLimits;
if isempty(limits)
    limits = [0, max(1, 1.08 * max(result.PlottedRows.RequiredIterations))];
end
assert(numel(limits) == 2 && all(isfinite(limits)) && diff(limits) > 0, ...
    'ecu:s4:SituationLimits', 'Iteration limits must be an increasing finite pair.');
fig = figure(Name=options.Title, Visible=options.Visible, Color='w', Position=[70 70 1300 850]);
layout = tiledlayout(fig, 2, 2, TileSpacing='compact', Padding='compact');
title(layout, options.Title, Interpreter='none');
subtitle(layout, result.Family + " | " + result.Cohort + ...
    " | Points: exact labels | Lines: record-weighted medians");
ylabel(layout, options.YLabel);
handles = gobjects(2, 1);
for panel = 1:4
    ax = nexttile(layout);
    hold(ax, 'on');
    counts = zeros(2, 1);
    instances = zeros(2, 1);
    for mode = 1:2
        rows = result.PlottedRows.Panel == fields(panel) & result.PlottedRows.start == starts(mode);
        points = result.PlottedRows(rows, :);
        trend = result.Medians(result.Medians.Panel == fields(panel) & result.Medians.Start == starts(mode), :);
        % X: panel situation variable; Y: exact required iterations, without jitter.
        scatter(ax, points.X, points.RequiredIterations, 15, colours(mode, :), ...
            'filled', MarkerFaceAlpha=0.22, MarkerEdgeAlpha=0.22, HandleVisibility='off');
        handles(mode) = plot(ax, trend.X, trend.MedianIterations, ...
            Color=colours(mode, :), LineWidth=2, DisplayName=starts(mode));
        if panel == 3
            handles(mode).Marker = 'o';
            handles(mode).MarkerSize = 3;
        end
        counts(mode) = height(points);
        instances(mode) = numel(unique(points.instance));
    end
    title(ax, options.PanelTitles(panel));
    subtitle(ax, sprintf('Warm: %d records / %d instances | Cold: %d / %d', ...
        counts(1), instances(1), counts(2), instances(2)), FontSize=9);
    xlabel(ax, options.XLabels(panel));
    ylim(ax, limits);
    if isfield(options.XLimits, fields(panel))
        bounds = options.XLimits.(fields(panel));
        assert(numel(bounds) == 2 && all(isfinite(bounds)) && diff(bounds) > 0, ...
            'ecu:s4:SituationLimits', 'Each supplied X limit must be an increasing finite pair.');
        xlim(ax, bounds);
    end
    grid(ax, 'on');
    box(ax, 'off');
    set(ax, FontSize=11, GridAlpha=0.13);
    if panel == 1
        key = legend(ax, handles, {'Warm', 'Cold'}, Orientation='horizontal');
        key.Layout.Tile = 'south';
    end
end
end
