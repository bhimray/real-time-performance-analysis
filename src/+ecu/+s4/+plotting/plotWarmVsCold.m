function [fig, report] = plotWarmVsCold(labels, options)
%PLOTWARMVSCOLD Two standard boxes: warm and cold exact iteration counts.
% Lower-bound and unresolved labels are counted but excluded from the boxes.
arguments
    labels table
    options.Target (1,1) string {mustBeMember(options.Target,["l_needed","l_needed_plus"])} = "l_needed"
    options.Title (1,1) string = "Warm versus cold: required SQP iteration counts"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.DisplayCounts (1,1) logical = true
end
statusName = options.Target+"_status";
assert(all(ismember(["start",options.Target,statusName],string(labels.Properties.VariableNames))), ...
    'ecu:s4:WarmColdColumns','Missing start, count or target-status column.');
starts = string(labels.start);
status = string(labels.(statusName));
values = double(labels.(options.Target));
assert(all(ismember(starts,["warm","cold"])) && ...
    all(ismember(status,["exact","lower_bound","unresolved"])), ...
    'ecu:s4:WarmColdStatus','Expected warm/cold starts and exact/lower_bound/unresolved statuses.');
usable = status == "exact";
assert(all(isfinite(values(usable)) & values(usable) >= 0 & values(usable) == fix(values(usable))), ...
    'ecu:s4:WarmColdCounts','Exact counts must be finite nonnegative integers.');
rows = cell(2,1);
index = 0;
for start = ["warm","cold"]
    index = index+1;
    selected = starts == start;
    exact = nnz(selected & status == "exact");
    lower = nnz(selected & status == "lower_bound");
    unresolved = nnz(selected & status == "unresolved");
    total = nnz(selected);
    assert(total == exact+lower+unresolved,'ecu:s4:WarmColdTotals','Status counts do not reconcile.');
    rows{index} = table(start,total,exact,lower,unresolved,exact, ...
        VariableNames={'Start','TotalLabels','ExactLabels','LowerBoundLabels', ...
        'UnresolvedLabels','PlottedLabels'});
end
counts = vertcat(rows{:});
groupNames = ["Warm - Exact","Cold - Exact"];
groupStarts = ["warm","cold"];
groupStatus = ["exact","exact"];
groupIndex = zeros(height(labels),1);
for index = 1:2
    groupIndex(starts == groupStarts(index) & status == groupStatus(index)) = index;
end
plotted = labels(usable,:);
plotted.PlotGroup = reshape(groupNames(groupIndex(usable)),[],1);
plotted.PlottedValue = values(usable);
report = struct('Counts',counts,'PlottedRows',plotted,'Target',options.Target);
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1250 650]);
ax = axes(fig,Position=[0.09 0.16 0.87 0.68]);
hold(ax,'on');
colors = [0.10 0.45 0.75;0.85 0.40 0.10];
ticks = strings(1,2);
for index = 1:2
    selected = groupIndex == index;
    ticks(index) = groupNames(index)+" (n="+nnz(selected)+")";
    if any(selected)
        % X: warm/cold initialization; Y: exact SQP count, with standard outliers.
        boxchart(ax,repmat(index,nnz(selected),1),values(selected), ...
            BoxFaceColor=colors(index,:),MarkerStyle='o');
    end
end
xticks(ax,1:2);
xticklabels(ax,ticks);
xlim(ax,[0.5 2.5]);
if any(usable)
    top = max(values(usable));
    ylim(ax,[0 top+max(1,0.08*top)]);
else
    ylim(ax,[0 1]);
    text(ax,0.5,0.5,'No exact labels to plot', ...
        Units='normalized',HorizontalAlignment='center');
end
xlabel(ax,'Initialization');
ylabel(ax,'Required SQP iteration count');
title(ax,options.Title,Interpreter='none');
subtitle(ax,["Family 1 | target: "+options.Target+" | training and calibration labels"; ...
    "Exact labels only; lower-bound and unresolved labels excluded"],Interpreter='none');
grid(ax,'on');
box(ax,'off');
ax.FontSize = 11;
ax.GridAlpha = 0.15;
if options.DisplayCounts
    fprintf('\nWarm/cold label counts: target %s\n',options.Target);
    disp(counts);
    fprintf('Total = exact + lower bound + unresolved; plotted = exact.\n');
    fprintf('Warm and cold are filtered independently; boxes compare distributions, not paired differences.\n');
end
end
