function [fig, selected] = plot_ht_error_boxes(scores, predictions, options)
%PLOT_HT_ERROR_BOXES Plot originally saved calibration errors; never reconstruct.
arguments
    scores table
    predictions table
    options.Target (1,1) string = "l_needed"
    options.HardSubset (1,1) logical = false
    options.ErrorType (1,1) string {mustBeMember(options.ErrorType,["absolute","signed"])} = "absolute"
    options.Title (1,1) string = "Distribution of SQP iteration-prediction errors"
    options.Visible (1,1) string = "on"
end
required = {'Instance','Recording','Launch','Start','Target','RestrictToLNeededPlusGE2', ...
    'Model','RequiredCount','PredictedCount','SignedError','AbsoluteError'};
assert(all(ismember(required,predictions.Properties.VariableNames)), ...
    'ecu:s4:HTPredictionsMissing','Saved individual predictions required. Rerun htf_analyze.');
selected = predictions(string(predictions.Target) == options.Target & ...
    predictions.RestrictToLNeededPlusGE2 == options.HardSubset,:);
assert(~isempty(selected),'ecu:s4:HTBoxCohort','No saved errors for this target/subset.');
assert(all(isfinite(selected.PredictedCount)) && ...
    all(abs(selected.SignedError-(selected.PredictedCount-selected.RequiredCount)) < 1e-12) && ...
    all(abs(selected.AbsoluteError-abs(selected.SignedError)) < 1e-12), ...
    'ecu:s4:HTBoxErrors','Saved prediction/error columns disagree.');
models = ["constant","DS0","DS1","DS2"];
colors = [0.45 0.45 0.45;0.85 0.45 0.15;0.10 0.45 0.75;0.20 0.60 0.35];
% Check source identities, count and MAE before constructing a figure.
for start = ["warm","cold"]
    baseKeys = table();
    for name = models
        rows = selected(string(selected.Start) == start & string(selected.Model) == name,:);
        keys = sortrows(rows(:,{'Instance','Recording','Launch'}));
        if name == "constant"
            baseKeys = keys;
        end
        score = scores(string(scores.Start) == start & string(scores.Target) == options.Target & ...
            scores.RestrictToLNeededPlusGE2 == options.HardSubset & string(scores.Model) == name,:);
        assert(height(score) == 1 && ~isempty(rows) && isequal(keys,baseKeys) && ...
            height(unique(keys)) == height(keys) && height(rows) == score.CalibrationRows && ...
            abs(mean(rows.AbsoluteError)-score.MAE) <= 1e-10*max(1,score.MAE), ...
            'ecu:s4:HTBoxVerification','Saved predictions must match common cohort counts and reported MAE.');
    end
end
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1150 520]);
layout = tiledlayout(fig,1,2,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
subtitle(layout,sprintf('Family 1 | %s | hard subset: %d | standard boxes: median/IQR, whiskers and outliers', ...
    options.Target,options.HardSubset),Interpreter='none');
field = 'AbsoluteError';
if options.ErrorType == "signed"
    field = 'SignedError';
end
values = selected.(field);
span = max(values)-min(values);
padding = max(0.1,0.08*span);
limits = [min([values;0])-padding,max([values;0])+padding];
for start = ["warm","cold"]
    ax = nexttile(layout);
    hold(ax,'on');
    for index = 1:4
        rows = selected(string(selected.Start) == start & string(selected.Model) == models(index),:);
        y = rows.(field);
        % X: model; Y: saved prediction errors, shown as standard boxes/outliers.
        boxchart(ax,repmat(index,size(y)),y,BoxFaceColor=colors(index,:), ...
            MarkerStyle='o',HandleVisibility='off');
    end
    xticks(ax,1:4);
    xticklabels(ax,["Constant","Scene (DS0)","State (DS1)","History (DS2)"]);
    xtickangle(ax,15);
    if options.ErrorType == "absolute"
        ylabel(ax,'Absolute prediction error (SQP iterations)');
    else
        ylabel(ax,'Predicted count - required count (SQP iterations)');
        yline(ax,0,'k--');
    end
    title(ax,start+" starts",Interpreter='none');
    subtitle(ax,sprintf('%d calibration solves per model',height(rows)));
    ylim(ax,limits);
    grid(ax,'on');
    box(ax,'off');
    ax.FontSize = 11;
end
end
