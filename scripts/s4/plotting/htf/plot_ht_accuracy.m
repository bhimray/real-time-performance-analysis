function [fig, selected] = plot_ht_accuracy(scores, options)
%PLOT_HT_ACCURACY Calibration MAE for four A16 models, separately by start.
% scores: saved HT.Scores table. selected retains the exact plotted source rows.
arguments
    scores table
    options.PlotStyle (1,1) string {mustBeMember(options.PlotStyle,["bar","box"])} = "bar"
    options.ErrorType (1,1) string {mustBeMember(options.ErrorType,["absolute","signed"])} = "absolute"
    options.Predictions table = table()
    options.Target (1,1) string {mustBeMember(options.Target,["l_needed","l_needed_plus"])} = "l_needed"
    options.HardSubset (1,1) logical = false
    options.Title (1,1) string = "Predicting required SQP iterations"
    options.YLabel (1,1) string = "Average iteration-prediction error (SQP iterations)"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
if options.PlotStyle == "box"
    [fig, selected] = plot_ht_error_boxes(scores,options.Predictions, ...
        Target=options.Target,HardSubset=options.HardSubset,ErrorType=options.ErrorType, ...
        Title=options.Title,Visible=options.Visible);
    return
end
required = {'Start','Target','RestrictToLNeededPlusGE2','Model','MAE', ...
    'TrainingRows','CalibrationRows'};
assert(all(ismember(required,scores.Properties.VariableNames)), ...
    'ecu:s4:HTPlotSchema','Expected current HT.Scores columns.');
selected = scores(string(scores.Target) == options.Target & ...
    scores.RestrictToLNeededPlusGE2 == options.HardSubset,:);
assert(~isempty(selected),'ecu:s4:HTPlotCohort','No rows for the requested target/subset.');
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1100 450]);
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
subtitle(layout,["Family 1 | "+targetLabel+" | "+subsetLabel; ...
    "Calibration results; lower prediction error is better"],Interpreter='none');
models = ["constant","DS0","DS1","DS2"];
labels = ["Constant","Scene (DS0)","State (DS1)","History (DS2)"];
colors = [0.45 0.45 0.45;0.85 0.45 0.15;0.10 0.45 0.75;0.20 0.60 0.35];
upper = max(selected.MAE)*1.22;
assert(all(isfinite(selected.MAE) & selected.MAE >= 0), ...
    'ecu:s4:HTPlotMAE','MAE values must be finite and nonnegative.');
if upper == 0
    upper = 1;
end
for start = ["warm","cold"]
    ax = nexttile(layout);
    group = selected(string(selected.Start) == start,:);
    assert(height(group) == 4 && isscalar(unique(group.TrainingRows)) && ...
        isscalar(unique(group.CalibrationRows)), ...
        'ecu:s4:HTPlotCohort','Each start requires four models on a common cohort.');
    values = nan(1,4);
    for index = 1:4
        match = string(group.Model) == models(index);
        assert(nnz(match) == 1,'ecu:s4:HTPlotModels','Missing or duplicate model: %s.',models(index));
        values(index) = group.MAE(match);
    end
    bars = bar(ax,1:4,values,FaceColor='flat');
    bars.CData = colors;
    xticks(ax,1:4);
    xticklabels(ax,labels);
    xtickangle(ax,15);
    ylabel(ax,options.YLabel,Interpreter='none');
    title(ax,start+" starts",Interpreter='none');
    subtitle(ax,sprintf('Training: %d | Calibration: %d solves', ...
        group.TrainingRows(1),group.CalibrationRows(1)));
    ylim(ax,[0 upper]);
    grid(ax,'on');
    box(ax,'off');
    ax.FontSize = 11;
    text(ax,1:4,values+upper*0.025,compose('%.3f',values), ...
        HorizontalAlignment='center',FontSize=11);
end
end
