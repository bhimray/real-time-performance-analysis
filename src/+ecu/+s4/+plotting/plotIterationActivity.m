function fig = plotIterationActivity(artifact, options)
%PLOTITERATIONACTIVITY Compare five warm/cold pairs with full-run activity marks.
% X: time [s]; Y: executed SQP count; inset colour band: changed constraint rows.
arguments
    artifact (1,1) struct
    options.Title (1,1) string = "SQP iterations over time and constraint activity changes"
    options.Visible (1,1) string {mustBeMember(options.Visible, ["on", "off"])} = "on"
    options.TimeLimits double = []
    options.IterationLimits double = []
end
runs = artifact.Runs;
assert(height(runs) == 10 && numel(artifact.Traces) == 10, ...
    'ecu:s4:ActivityPlotRuns', 'Require ten traces for five paired instances.');
instances = unique(runs.Instance, 'stable');
assert(numel(instances) == 5, 'ecu:s4:ActivityPlotRuns', 'Require five instances.');
allTraces = vertcat(artifact.Traces{:});
timeLimits = options.TimeLimits;
if isempty(timeLimits)
    timeLimits = [0, max(allTraces.Time_s)];
end
iterationLimits = options.IterationLimits;
if isempty(iterationLimits)
    iterationLimits = [0, max(1, 1.08 * max(allTraces.Iterations))];
end
assert(numel(timeLimits) == 2 && all(isfinite(timeLimits)) && diff(timeLimits) > 0 && ...
    numel(iterationLimits) == 2 && all(isfinite(iterationLimits)) && diff(iterationLimits) > 0, ...
    'ecu:s4:ActivityPlotLimits', 'Axis limits must be increasing finite pairs.');
counts = allTraces.ChangedRows(allTraces.ComparisonAvailable);
maximum = max([1; counts(isfinite(counts))]);
fig = figure(Name=options.Title, Color='w', Visible=options.Visible, Position=[50 50 1450 1050]);
layout = tiledlayout(fig, 5, 2, TileSpacing='compact', Padding='compact');
layout.OuterPosition = [0 0 0.95 1];
title(layout, options.Title, Interpreter='none');
subtitle(layout, 'Top band: number of constraint rows changing state | White: no change | Grey: unavailable');
xlabel(layout, 'Elapsed maneuver time [s]');
ylabel(layout, 'SQP iterations');
colours = [0.10 0.45 0.75; 0.85 0.40 0.10];
starts = ["warm", "cold"];
for pair = 1:5
    for column = 1:2
        index = find(runs.Instance == instances(pair) & runs.Start == starts(column));
        assert(isscalar(index), 'ecu:s4:ActivityPlotRuns', 'Each instance must have one warm and one cold trace.');
        trace = artifact.Traces{index};
        ax = nexttile(layout, 2 * pair - 2 + column);
        hold(ax, 'on');
        % Overlay changed-row counts in the top 8% of the SQP axes, on native time bins.
        ecu.s4.plotting.plotActivityBand(ax, trace, iterationLimits, maximum);
        % X: elapsed native time [s]; Y: recorded SQP count for this warm/cold run.
        plot(ax, trace.Time_s, trace.Iterations, Color=colours(column, :), LineWidth=1.3);
        xlim(ax, timeLimits);
        ylim(ax, iterationLimits);
        title(ax, sprintf('Instance %d | %s', instances(pair), starts(column)), FontSize=11);
        set(ax, FontSize=10, GridAlpha=0.12, Layer='top');
        if pair < 5
            ax.XTickLabel = [];
        end
        if column == 2
            ax.YTickLabel = [];
        end
        grid(ax, 'on');
        box(ax, 'off');
    end
end
scaleAxes = axes(fig, Visible='off', Position=[0.96 0.3 0.012 0.4], ...
    Tag='ActivityColourScale');
colormap(scaleAxes, colormap(ax));
clim(scaleAxes, [0 maximum]);
bar = colorbar(scaleAxes);
bar.Position = [0.96 0.3 0.012 0.4];
bar.Label.String = 'Constraint rows changing state';
end
