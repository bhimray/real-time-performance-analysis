function [fig, selected] = plot_ht_improvements(comparisons, options)
%PLOT_HT_IMPROVEMENTS Paired MAE reductions with saved bootstrap intervals.
% No MAE-score uncertainty is invented; whiskers use paired-reduction intervals.
arguments
    comparisons table
    options.Target (1,1) string {mustBeMember(options.Target,["l_needed","l_needed_plus"])} = "l_needed"
    options.HardSubset (1,1) logical = false
    options.Title (1,1) string = "Does additional information improve iteration prediction?"
    options.XLabel (1,1) string = "Reduction in average prediction error (SQP iterations)"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
required = {'Start','Target','RestrictToLNeededPlusGE2','Comparison','MAEReduction', ...
    'MAEReductionLower95','MAEReductionUpper95','PracticalThreshold','PracticalEffect'};
assert(all(ismember(required,comparisons.Properties.VariableNames)), ...
    'ecu:s4:HTIntervalSchema','Expected paired HT.Comparisons columns.');
selected = comparisons(string(comparisons.Target) == options.Target & ...
    comparisons.RestrictToLNeededPlusGE2 == options.HardSubset,:);
assert(~isempty(selected),'ecu:s4:HTIntervalCohort','No comparisons for requested target/subset.');
values = selected{:,{'MAEReduction','MAEReductionLower95','MAEReductionUpper95','PracticalThreshold'}};
assert(all(isfinite(values),'all') && all(selected.MAEReductionLower95 <= selected.MAEReductionUpper95), ...
    'ecu:s4:HTIntervalValues','Finite estimates, intervals and thresholds are required.');
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1250 480]);
layout = tiledlayout(fig,1,2,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
targetLabel = "Required iterations (zero allowed)";
if options.Target == "l_needed_plus"
    targetLabel = "Required positive iterations";
end
subsetLabel = "Full eligible cohort";
if options.HardSubset
    subsetLabel = "Hard subset: at least 2 required positive iterations";
end
names = ["constant -> DS0","DS0 -> DS1","DS1 -> DS2"];
labels = ["Add scene information","Add launch-state information","Add previous-solve information"];
limits = [min([values(:);0]),max([values(:);0])];
padding = max(0.05,0.08*diff(limits));
limits = limits+[-padding padding];
for start = ["warm","cold"]
    ax = nexttile(layout);
    hold(ax,'on');
    group = selected(string(selected.Start) == start,:);
    assert(height(group) == 3,'ecu:s4:HTIntervalCohort','Each start requires three paired comparisons.');
    for index = 1:3
        match = string(group.Comparison) == names(index);
        assert(nnz(match) == 1,'ecu:s4:HTIntervalPair','Missing/duplicate comparison: %s.',names(index));
        row = group(match,:);
        plot(ax,[row.MAEReductionLower95 row.MAEReductionUpper95],[index index], ...
            '-',Color=[0.2 0.4 0.7],LineWidth=2,HandleVisibility='off');
        color = [0.2 0.4 0.7];
        if row.PracticalEffect
            color = [0.1 0.6 0.3];
        end
        plot(ax,row.MAEReduction,index,'o',MarkerFaceColor=color, ...
            MarkerEdgeColor=color,MarkerSize=8,HandleVisibility='off');
        thresholds = unique(group.PracticalThreshold);
        if numel(thresholds) > 1
            plot(ax,row.PracticalThreshold,index,'kd',HandleVisibility='off');
        end
    end
    xline(ax,0,'k-',DisplayName='No improvement');
    if isscalar(thresholds)
        xline(ax,thresholds,'k--',DisplayName='Required improvement size');
    end
    yticks(ax,1:3);
    yticklabels(ax,labels);
    set(ax,YDir='reverse',FontSize=11);
    ylim(ax,[0.5 3.5]);
    xlim(ax,limits);
    xlabel(ax,options.XLabel,Interpreter='none');
    title(ax,start+" starts",Interpreter='none');
    grid(ax,'on');
    box(ax,'off');
    legend(ax,Location='best',Interpreter='none');
end
subtitle(layout,["Family 1 | "+targetLabel+" | "+subsetLabel; ...
    "Positive reduction is better | 95% paired intervals | Green: practical-effect check passed"], ...
    Interpreter='none');
end
