function plotActivityBand(ax, trace, limits, maximum)
%PLOTACTIVITYBAND Overlay a narrow activity-change band inside an SQP plot.
% X: native elapsed time [s]; colour: total changed rows; height has no SQP meaning.
time = trace.Time_s;
assert(numel(time) >= 2, 'ecu:s4:ActivityBandSamples', ...
    'A change timeline requires at least two returned solves.');
values = trace.ChangedRows.';
values(~trace.ComparisonAvailable) = NaN;
edges = [time(1); (time(1:end-1) + time(2:end)) / 2; time(end)];
bandBottom = limits(2) - 0.08 * diff(limits);

% Grey identifies unavailable comparisons; the band spans only recorded solve times.
patch(ax, [edges(1) edges(end) edges(end) edges(1)], ...
    [bandBottom bandBottom limits(2) limits(2)], [0.85 0.85 0.85], ...
    EdgeColor='none', Tag='ActivityBandBackground');
[x, y] = meshgrid(edges, [bandBottom limits(2)]);
colours = repmat([values values(end)], 2, 1);
surface(ax, x, y, zeros(size(x)), colours, EdgeColor='none', ...
    FaceColor='flat', FaceAlpha='flat', AlphaData=double(isfinite(colours)), ...
    AlphaDataMapping='none', Tag='ActivityBand');
view(ax, 2);
clim(ax, [0 maximum]);
colormap(ax, [linspace(1, 0.35, 64).', linspace(1, 0.1, 64).', linspace(1, 0.5, 64).']);
end
