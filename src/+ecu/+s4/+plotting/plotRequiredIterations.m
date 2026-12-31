function [fig,report] = plotRequiredIterations(labels,options)
%PLOTREQUIREDITERATIONS Count exact warm/cold pairs by split and basin group.
% Report retains both label statuses and no-hit reasons for every matched pair.
arguments
    labels table
    options.Visible (1,1) string = "on"
end
keys = {'instance','recording','k'};
warm = labels(string(labels.start) == "warm",:);
cold = labels(string(labels.start) == "cold",:);

assert(height(unique(warm(:,keys))) == height(warm) && ...
    height(unique(cold(:,keys))) == height(cold), ...
    'ecu:s4:PlotKeys','Expected unique recording/job keys for each start.');

[found,order] = ismember(warm(:,keys),cold(:,keys),'rows');
fprintf('Warm/cold comparison: %d unmatched warm rows, %d unmatched cold rows.\n', ...
    nnz(~found),height(cold)-nnz(found));
warm = warm(found,:);
cold = cold(order(found),:);

assert(all(string(warm.split) == string(cold.split)), ...
    'ecu:s4:PlotSplit','Paired split identities differ.');

basin = repmat("unknown",height(warm),1);
known = isfinite(warm.basin_flag) & isfinite(cold.basin_flag) & ...
    warm.basin_flag == cold.basin_flag;
basin(known & warm.basin_flag == 0) = "unflagged";
basin(known & warm.basin_flag == 1) = "flagged";
exact = string(warm.l_needed_status) == "exact" & ...
    string(cold.l_needed_status) == "exact" & ...
    isfinite(warm.l_needed) & isfinite(cold.l_needed);
lower = ~exact & (string(warm.l_needed_status) == "lower_bound" | ...
    string(cold.l_needed_status) == "lower_bound");
unresolved = ~exact & (string(warm.l_needed_status) == "unresolved" | ...
    string(cold.l_needed_status) == "unresolved");
report = warm(:,[keys,{'split'}]);
report.BasinGroup = basin;
report.ExactPair = exact;
report.WarmStatus = string(warm.l_needed_status);
report.ColdStatus = string(cold.l_needed_status);
report.WarmReason = string(warm.no_hit_reason);
report.ColdReason = string(cold.no_hit_reason);
fig = figure(Name="S4 warm versus cold required iterations",Visible=options.Visible);
tiledlayout(2,3);
for split = ["training","calibration"]
    for group = ["unflagged","flagged","unknown"]
        nexttile
        included = string(warm.split) == split & basin == group;
        valid = included & exact;
        x = double(warm.l_needed(valid));
        y = double(cold.l_needed(valid));

        assert(all(x >= 0 & x <= 60 & x == fix(x)) && ...
            all(y >= 0 & y <= 60 & y == fix(y)), ...
            'ecu:s4:PlotCounts','Exact iteration counts must be integers in 0:60.');

        counts = accumarray([y+1,x+1],ones(numel(x),1),[61 61]);
        imageHandle = imagesc(0:60,0:60,counts);
        imageHandle.AlphaData = counts > 0;
        set(gca,'YDir','normal');
        colormap(gca,parula);
        clim([0 max(1,max(counts,[],'all'))]);
        bar = colorbar;
        bar.Label.String = 'Number of exact pairs';
        hold on
        plot([0 60],[0 60],'k--');
        axis square
        xlim([-0.5 60.5]); ylim([-0.5 60.5]);
        xlabel('Warm required iterations'); ylabel('Cold required iterations');
        totalSplit = nnz(string(warm.split) == split);
        title(sprintf('%s / %s: %d pairs (%.1f%% of split)', ...
            split,group,nnz(included),100*nnz(included)/max(1,totalSplit)));
        if isempty(x)
            comparison = "No exact pairs";
        else
            comparison = sprintf('Exact %d: warm wins %.1f%%; ties %.1f%%; cold wins %.1f%%', ...
                numel(x),100*mean(x < y),100*mean(x == y),100*mean(x > y));
        end
        subtitle({char(comparison),sprintf( ...
            'Nonexact %d: lower-bound %d; unresolved %d (may overlap)', ...
            nnz(included & ~exact),nnz(included & lower),nnz(included & unresolved))});
    end
end
sgtitle('Paired l\_needed; exact counts only; colour scales are per panel');
fig.UserData = report;
nonexact = report(~report.ExactPair,:);
if ~isempty(nonexact)
    disp(groupsummary(nonexact, ...
        {'split','BasinGroup','WarmStatus','ColdStatus','WarmReason','ColdReason'}));
end
end
