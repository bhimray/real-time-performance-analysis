function [fig, selected] = plot_hf_decisions(scores, options)
%PLOT_HF_DECISIONS Extra decision cost and different-choice fraction by price.
% Two panels: extra cost / mismatch; warm and cold share each axes.
arguments
    scores table
    options.Title (1,1) string = "Using situation information to choose solver effort"
    options.PriceLabel (1,1) string = "Cost assigned to each SQP iteration"
    options.CostLabel (1,1) string = "Average extra decision cost"
    options.MismatchLabel (1,1) string = "Choices different from best measured count (%)"
    options.ShowIntervals (1,1) logical = true
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
required = {'Start','Price','Model','MeanRegret','RegretLower95','RegretUpper95', ...
    'BudgetMismatchRate','BudgetMismatchRateLower95','BudgetMismatchRateUpper95', ...
    'OptimalBudgetDominatesOver90Pct','CalibrationRows'};
assert(all(ismember(required,scores.Properties.VariableNames)), ...
    'ecu:s4:HFPlotSchema','Expected current HF.Scores columns.');
selected = scores;
assert(all(isfinite(scores.Price) & scores.Price > 0), ...
    'ecu:s4:HFPlotPrices','Effort prices must be finite and positive.');
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1400 570]);
layout = tiledlayout(fig,1,2,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
subtitle(layout,'Family 1 | choices: 1, 2, 4, 8, 16, 32, 60 SQP iterations | calibration results; lower is better');
models = ["constant","DS0","DS1"];
labels = ["No situation information","Scene (DS0)","Scene + launch state (DS1)"];
colors = [0.45 0.45 0.45;0.85 0.45 0.15;0.10 0.45 0.75];
markers = ["o","s","d"];
allPrices = unique(scores.Price);
% Shared limits make warm/cold values comparable without clipping intervals.
costValues = scores.MeanRegret;
mismatchValues = 100*scores.BudgetMismatchRate;
if options.ShowIntervals
    costValues = [costValues;scores.RegretLower95;scores.RegretUpper95];
    mismatchValues = [mismatchValues;100*scores.BudgetMismatchRateLower95; ...
        100*scores.BudgetMismatchRateUpper95];
end
costLimits = [min([0;costValues]),max([0;costValues])];
costLimits(2) = costLimits(2)+max(1e-6,0.08*diff(costLimits));
mismatchLimits = [0,min(100,max(1,1.08*max(mismatchValues)))];
for metric = 1:2
    ax = nexttile(layout);
    hold(ax,'on');
    ax.XScale = 'log';
    counts = zeros(1,2);
    startIndex = 0;
    for start = ["warm","cold"]
        startIndex = startIndex+1;
        lineStyle = '-';
        if start == "cold"
            lineStyle = '--';
        end
        group = scores(string(scores.Start) == start,:);
        assert(~isempty(group),'ecu:s4:HFPlotCohort','Missing %s score rows.',start);
        prices = unique(group.Price);
        assert(isequal(prices,allPrices),'ecu:s4:HFPlotPrices', ...
            'Warm and cold comparisons require the same price grid.');
        count = unique(group.CalibrationRows);
        assert(isscalar(count),'ecu:s4:HFPlotCohort','Expected a common calibration count per start.');
        counts(startIndex) = count;
        for modelIndex = 1:3
            rows = sortrows(group(string(group.Model) == models(modelIndex),:),'Price');
            assert(height(rows) == numel(prices) && isequal(rows.Price,prices), ...
                'ecu:s4:HFPlotModels','Each model requires one row per price.');
            if metric == 1
                y = rows.MeanRegret;
                lower = rows.RegretLower95;
                upper = rows.RegretUpper95;
            else
                y = 100*rows.BudgetMismatchRate;
                lower = 100*rows.BudgetMismatchRateLower95;
                upper = 100*rows.BudgetMismatchRateUpper95;
            end
            assert(all(isfinite([y;lower;upper])) && all(lower <= upper), ...
                'ecu:s4:HFPlotIntervals','Finite score values and ordered intervals are required.');
            if options.ShowIntervals
                % Show saved 95% interval endpoints; style identifies warm/cold starts.
                for index = 1:height(rows)
                    plot(ax,[rows.Price(index) rows.Price(index)], ...
                        [lower(index) upper(index)],LineStyle=lineStyle, ...
                        Color=0.5*colors(modelIndex,:)+0.5,LineWidth=1,HandleVisibility='off');
                end
            end
            plot(ax,rows.Price,y,LineStyle=lineStyle,Marker=markers(modelIndex), ...
                Color=colors(modelIndex,:),MarkerFaceColor=colors(modelIndex,:), ...
                MarkerSize=6,LineWidth=1.8,DisplayName=labels(modelIndex)+" - "+start);
        end
    end
    flagged = unique(scores.Price(scores.OptimalBudgetDominatesOver90Pct));
    for price = flagged.'
        xline(ax,price,':',Color=[0.6 0.2 0.2],HandleVisibility='off');
    end
    xticks(ax,allPrices);
    xlim(ax,[min(allPrices)/1.4 max(allPrices)*1.4]);
    xlabel(ax,options.PriceLabel,Interpreter='none');
    if metric == 1
        ylabel(ax,options.CostLabel,Interpreter='none');
        title(ax,'Extra decision cost');
        ylim(ax,costLimits);
    else
        ylabel(ax,options.MismatchLabel,Interpreter='none');
        title(ax,'Different iteration-count choices');
        ylim(ax,mismatchLimits);
    end
    subtitle(ax,sprintf('Warm: %d solves (solid) | Cold: %d solves (dashed)',counts));
    grid(ax,'on');
    box(ax,'off');
    ax.FontSize = 11;
    ax.LineWidth = 1;
    ax.GridAlpha = 0.15;
    legend(ax,Location='best',Interpreter='none',FontSize=9);
end
end
