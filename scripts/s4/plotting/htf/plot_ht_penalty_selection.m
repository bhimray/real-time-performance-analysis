function [fig, report] = plot_ht_penalty_selection(models, options)
%PLOT_HT_PENALTY_SELECTION Plot saved fold MSE by lambda, without fitting.
arguments
    models cell
    options.Target (1,1) string = "l_needed"
    options.HardSubset (1,1) logical = false
    options.Title (1,1) string = "Selecting ridge regularization using training instances"
    options.Visible (1,1) string = "on"
end
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1250 780]);
layout = tiledlayout(fig,2,3,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
subtitle(layout,sprintf('Family 1 | %s | hard subset: %d | training cross-validation, not calibration error', ...
    options.Target,options.HardSubset),Interpreter='none');
rows = cell(0,1);
for start = ["warm","cold"]
    for setName = ["DS0","DS1","DS2"]
        found = false(size(models));
        for index = 1:numel(models)
            item = models{index};
            found(index) = string(item.Start) == start && string(item.Target) == options.Target && ...
                item.RestrictToLNeededPlusGE2 == options.HardSubset && string(item.Set) == setName;
        end
        assert(nnz(found) == 1,'ecu:s4:HTPenaltyModel','Require one saved model per start/set.');
        item = models{find(found,1)};
        model = item.Model;
        required = {'RidgeLambdaCandidates','RidgeLambda','FoldMSE','FoldIds', ...
            'FoldRows','CVPooledMSEByPenalty'};
        assert(all(isfield(model,required)),'ecu:s4:HTPenaltyLogs','Missing saved cross-validation logs.');
        lambda = model.RidgeLambdaCandidates(:);
        assert(isequal(size(model.FoldMSE),[numel(lambda),numel(model.FoldIds)]) && ...
            all(isfinite(model.FoldMSE),'all') && all(isfinite(lambda) & lambda > 0), ...
            'ecu:s4:HTPenaltyLogs','Invalid penalty/fold dimensions or values.');
        ax = nexttile(layout);
        hold(ax,'on');
        ax.XScale = 'log';
        colors = lines(numel(model.FoldIds));
        for fold = 1:numel(model.FoldIds)
            plot(ax,lambda,model.FoldMSE(:,fold),'-',Color=colors(fold,:), ...
                DisplayName="Fold "+string(model.FoldIds(fold)+1));
            rows{end+1,1} = table(repmat(start,numel(lambda),1), ...
                repmat(options.Target,numel(lambda),1),repmat(options.HardSubset,numel(lambda),1), ...
                repmat(setName,numel(lambda),1),lambda, ...
                repmat(model.FoldIds(fold),numel(lambda),1),model.FoldMSE(:,fold), ...
                model.CVPooledMSEByPenalty(:),lambda == model.RidgeLambda, ...
                VariableNames={'Start','Target','RestrictToLNeededPlusGE2','Set', ...
                'RidgeLambda','FoldId','FoldMSE','PooledMSE','SelectedLambda'}); %#ok<AGROW>
        end
        plot(ax,lambda,model.CVPooledMSEByPenalty(:),'k-o',LineWidth=2,DisplayName='Pooled held-out MSE');
        xline(ax,model.RidgeLambda,'r--',DisplayName='Selected penalty');
        xlabel(ax,'Ridge penalty (lambda)');
        ylabel(ax,'Cross-validation MSE (iterations squared)');
        title(ax,start+" | "+setName,Interpreter='none');
        grid(ax,'on');
        ax.FontSize = 10;
        legend(ax,Location='best');
    end
end
report = vertcat(rows{:});
end
