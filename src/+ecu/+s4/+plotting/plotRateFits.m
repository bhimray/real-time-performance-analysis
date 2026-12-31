function [fig, report] = plotRateFits(fits, options)
%PLOTRATEFITS Compare paired warm-tail factors on positive logarithmic axes.
% fits: saved artifact.Fits table from rateFits.m, one warm solve per row.
% report: same identities/values plus inclusion masks for each scatter panel.
% No fitting, solver execution or automatic figure/file export is performed.
arguments
    fits table
    options.Title (1,1) string = "Warm-start convergence-rate comparisons"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.MarkerSize (1,1) double {mustBePositive,mustBeFinite} = 24
end
required = {'instance','recording','k','split','reason','qError','qResidual','firstRatio'};
assert(all(ismember(required,fits.Properties.VariableNames)), ...
    'ecu:s4:RatePlotColumns','Supply the saved rateFits artifact.Fits table.');
assert(all(varfun(@isnumeric,fits(:,{'qError','qResidual','firstRatio'}), ...
    OutputFormat='uniform')), 'ecu:s4:RatePlotValues','Rate columns must be numeric.');

%% Preserve row identities and show exactly which paired values are plotted
report = fits;
fitted = string(fits.reason) == "fitted";
positiveError = isfinite(fits.qError) & fits.qError > 0;
report.RatePairIncluded = fitted & positiveError & ...
    isfinite(fits.qResidual) & fits.qResidual > 0;
report.FirstStepPairIncluded = fitted & positiveError & ...
    isfinite(fits.firstRatio) & fits.firstRatio > 0;
fig = figure(Name=options.Title,Visible=options.Visible,Color='w');
layout = tiledlayout(fig,1,2,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
subtitle(layout,'Paired positive values only; dashed line denotes equality');

%% Tail input-error factor versus tail residual factor
ax = nexttile(layout);
plotPairs(ax,fits.qError,fits.qResidual,report.RatePairIncluded, ...
    string(fits.split),options.MarkerSize);
xlabel(ax,'Input-error contraction factor, q_{\epsilon}');
ylabel(ax,'Residual contraction factor, q_r');
title(ax,'Input error versus residual contraction');
subtitle(ax,sprintf('%d plotted pairs; %d omitted of %d warm solves', ...
    nnz(report.RatePairIncluded),nnz(~report.RatePairIncluded),height(fits)));

%% Later tail factor versus first-step ratio, on the same solve rows
ax = nexttile(layout);
plotPairs(ax,fits.qError,fits.firstRatio,report.FirstStepPairIncluded, ...
    string(fits.split),options.MarkerSize);
xlabel(ax,'Input-error contraction factor, q_{\epsilon}');
ylabel(ax,'First-step error ratio, \rho_1 = \epsilon(1)/\epsilon(0)');
title(ax,'Tail contraction versus first step');
subtitle(ax,sprintf('%d plotted pairs; %d omitted of %d warm solves', ...
    nnz(report.FirstStepPairIncluded),nnz(~report.FirstStepPairIncluded),height(fits)));
end

function plotPairs(ax, x, y, included, splits, markerSize)
% Keep exact zero/nonfinite values out of log plots; never replace with a floor.
set(ax,XScale='log',YScale='log',FontSize=11);
hold(ax,'on');
grid(ax,'on');
box(ax,'on');
axis(ax,'square');
if ~any(included)
    text(ax,0.5,0.5,'No finite positive fitted pairs', ...
        Units='normalized',HorizontalAlignment='center');
    return
end
groups = unique(splits(included),'stable');
colors = lines(numel(groups));
for index = 1:numel(groups)
    selected = included & splits == groups(index);
    scatter(ax,x(selected),y(selected),markerSize,colors(index,:), ...
        'filled',MarkerFaceAlpha=0.65,DisplayName=groups(index));
end
values = [x(included);y(included)];
lower = max(realmin,min(values)*0.8);
upper = max(values)*1.25;
if ~isfinite(upper)
    upper = realmax;
end
plot(ax,[lower upper],[lower upper],'k--',LineWidth=1,DisplayName='Equality');
xlim(ax,[lower upper]);
ylim(ax,[lower upper]);
legend(ax,Location='best',Interpreter='none');
end
