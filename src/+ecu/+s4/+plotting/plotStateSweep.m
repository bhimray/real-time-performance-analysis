function [figures, report] = plotStateSweep(points, options)
%PLOTSTATESWEEP Compare up to five frozen problems, retaining all 25 cells each.
% Points are saved independent cold-start solves, not time steps of a trajectory.
arguments
    points table
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.Title (1,1) string = "Family 1: state sensitivity at fixed scenes"
end
required = {'Instance','Recording','k','LateralOffset_m','SpeedOffset_mps', ...
    'RequiredIterations','LabelStatus','Side1','Side2'};
assert(all(ismember(required,points.Properties.VariableNames)), ...
    'ecu:s4:SweepPlotColumns','Expected saved state-sweep point columns.');
keys = unique(points(:,{'Instance','Recording','k'}),'rows','stable');
assert(height(keys) >= 1 && height(keys) <= 5, ...
    'ecu:s4:SweepPlotCount','Expected one to five selected problems.');
lateral = [-0.5 -0.25 0 0.25 0.5];
speed = [-2 -1 0 1 2];
assert(all(ismember(string(points.LabelStatus),["exact","lower_bound","unresolved"])), ...
    'ecu:s4:SweepPlotStatus','Unexpected label status; do not treat it as an exact count.');
exactAll = string(points.LabelStatus) == "exact";
assert(all(isfinite(points.RequiredIterations(exactAll)) & ...
    points.RequiredIterations(exactAll) >= 0 & ...
    points.RequiredIterations(exactAll) == fix(points.RequiredIterations(exactAll))), ...
    'ecu:s4:SweepPlotValues','Exact counts must be finite.');
colorMax = max([1;points.RequiredIterations(exactAll)]);
map = parula(128);
figures.Maps = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[50 50 1500 900]);
layout = tiledlayout(figures.Maps,2,3,TileSpacing='compact',Padding='compact');
title(layout,options.Title,Interpreter='none');
subtitle(layout,'Provisional cold-start optimization probe: frozen scene and longitudinal speed; states need not be physically reachable');
summaryRows = cell(height(keys),1);
cellReport = points;
cellReport.Problem = zeros(height(points),1);
cellReport.PassingSidesChanged = false(height(points),1);
cellReport.PassingSidesKnown = false(height(points),1);
for problem = 1:height(keys)
    match = points.Instance == keys.Instance(problem) & ...
        string(points.Recording) == string(keys.Recording(problem)) & points.k == keys.k(problem);
    data = points(match,:);
    [validE,eIndex] = ismember(data.LateralOffset_m,lateral);
    [validV,vIndex] = ismember(data.SpeedOffset_mps,speed);
    assert(height(data) == 25 && all(validE & validV) && ...
        height(unique(data(:,{'LateralOffset_m','SpeedOffset_mps'}))) == 25, ...
        'ecu:s4:SweepPlotGrid','Each selected problem must contain all 25 distinct grid cells.');
    centre = data.LateralOffset_m == 0 & data.SpeedOffset_mps == 0;
    centreSides = [data.Side1(centre),data.Side2(centre)];
    known = all(isfinite([data.Side1,data.Side2]),2) & all(isfinite(centreSides));
    same = known & data.Side1 == centreSides(1) & data.Side2 == centreSides(2);
    changed = known & ~same;
    cellReport.Problem(match) = problem;
    cellReport.PassingSidesChanged(match) = changed;
    cellReport.PassingSidesKnown(match) = known;
    exact = string(data.LabelStatus) == "exact";
    lowerBound = string(data.LabelStatus) == "lower_bound";
    unresolved = string(data.LabelStatus) == "unresolved";
    gridValues = nan(5,5);
    positions = sub2ind([5 5],eIndex,vIndex);
    gridValues(positions(exact)) = data.RequiredIterations(exact);
    ax = nexttile(layout,problem);
    im = imagesc(ax,1:5,1:5,gridValues);
    im.AlphaData = isfinite(gridValues);
    set(ax,YDir='normal',Color=[0.92 0.92 0.92],FontSize=10);
    colormap(ax,map);
    clim(ax,[0 colorMax]);
    hold(ax,'on');
    for row = 1:25
        value = data.RequiredIterations(row);
        label = "U";
        if exact(row)
            label = string(value);
        elseif lowerBound(row)
            label = ">="+string(value);
        end
        sides = "("+sideText(data.Side1(row))+","+sideText(data.Side2(row))+")";
        ink = [0 0 0];
        if exact(row)
            rgb = map(1+round((size(map,1)-1)*value/colorMax),:);
            if dot(rgb,[0.299 0.587 0.114]) < 0.5
                ink = [1 1 1];
            end
        end
        text(ax,vIndex(row),eIndex(row),label+newline+sides, ...
            HorizontalAlignment='center',FontSize=9,Color=ink,Interpreter='none');
        if changed(row)
            rectangle(ax,Position=[vIndex(row)-0.47 eIndex(row)-0.47 0.94 0.94], ...
                EdgeColor='k',LineWidth=2);
        end
    end
    rectangle(ax,Position=[2.52 2.52 0.96 0.96],EdgeColor=[0.85 0.1 0.65],LineWidth=2.5);
    xticks(ax,1:5);
    xticklabels(ax,string(speed));
    yticks(ax,1:5);
    yticklabels(ax,string(lateral));
    xlabel(ax,'Speed-error perturbation (m/s)');
    ylabel(ax,'Lateral-offset perturbation (m)');
    title(ax,sprintf('Problem %d | Instance %d | Launch %d',problem,keys.Instance(problem),keys.k(problem)));
    axis(ax,'image');
    allRange = countRange(data.RequiredIterations(exact));
    sameRange = countRange(data.RequiredIterations(exact & same));
    summaryRows{problem} = table(problem,keys.Instance(problem),string(keys.Recording(problem)), ...
        keys.k(problem),data.RequiredIterations(centre),string(data.LabelStatus(centre)), ...
        allRange(1),allRange(2),sameRange(1),sameRange(2),nnz(exact),nnz(lowerBound), ...
        nnz(unresolved),nnz(unresolved)/25,nnz(changed),nnz(~known), ...
        VariableNames={'Problem','Instance','Recording','Launch','CentreCount','CentreStatus', ...
        'ExactMinimum','ExactMaximum','SameSidesExactMinimum','SameSidesExactMaximum', ...
        'ExactPoints','LowerBoundPoints','UnresolvedPoints','UnresolvedFraction', ...
        'ChangedSidePoints','UnknownSidePoints'});
end
colorScale = colorbar(ax);
colorScale.Layout.Tile = 'east';
colorScale.Label.String = 'Required SQP iterations (exact labels only)';
legendAx = nexttile(layout,6);
axis(legendAx,'off');
text(legendAx,0,0.95,{ ...
    sprintf('%d problems x 25 perturbations = %d results',height(keys),height(points)), ...
    'Each cell: count, then (Side1, Side2)', ...
    'Sides shown as recorded codes; ? means unknown', ...
    'Magenta border: original state (0,0)', ...
    'Black border: passing side differs from centre', ...
    'Gray cell U: unresolved label', ...
    'Gray cell >=L: lower-bound label', ...
    'One shared color scale; exact counts only', ...
    'Each cell is an independent cold-start solve'}, ...
    Units='normalized',VerticalAlignment='top',FontSize=11,Interpreter='none');
summary = vertcat(summaryRows{:});
% Display five problem-level summaries, not 125 individual rows.
figures.Summary = summaryFigure(summary,options.Visible);
report = struct('Summary',summary,'Points',cellReport);
end

function value = sideText(side)
value = "?";
if isfinite(side)
    value = string(side);
end
end

function limits = countRange(values)
limits = [NaN NaN];
if ~isempty(values)
    limits = [min(values),max(values)];
end
end

function fig = summaryFigure(summary,visible)
% Draw text/lines as graphics so the table exports to vector PDF reliably.
fig = figure(Name='Family 1 state-sweep summary',Color='w',Visible=visible,Position=[80 80 1450 520]);
ax = axes(fig,Position=[0.03 0.08 0.94 0.78]);
axis(ax,[0 1 0 1]);
axis(ax,'off');
title(ax,'State sensitivity across selected Family 1 problems',FontSize=16);
headers = {'Problem / instance / launch','Centre','Exact range: all', ...
    'Exact range: same sides','Unresolved / 25','Lower bounds / 25'};
x = [0.01 0.24 0.34 0.51 0.74 0.88];
for col = 1:numel(headers)
    text(ax,x(col),0.88,headers{col},FontWeight='bold',FontSize=11,Interpreter='none');
end
hold(ax,'on');
plot(ax,[0 1],[0.82 0.82],'k-');
for row = 1:height(summary)
    values = {sprintf('P%d / F1-%d / k=%d',summary.Problem(row),summary.Instance(row),summary.Launch(row)), ...
        string(summary.CentreCount(row)),rangeText(summary.ExactMinimum(row),summary.ExactMaximum(row)), ...
        rangeText(summary.SameSidesExactMinimum(row),summary.SameSidesExactMaximum(row)), ...
        sprintf('%d / 25',summary.UnresolvedPoints(row)),sprintf('%d / 25',summary.LowerBoundPoints(row))};
    if summary.CentreStatus(row) ~= "exact"
        values{2} = summary.CentreStatus(row)+": "+string(summary.CentreCount(row));
    end
    y = 0.74-(row-1)*0.13;
    for col = 1:numel(headers)
        text(ax,x(col),y,values{col},FontSize=12,Interpreter='none');
    end
end
text(ax,0.01,0.03,'Ranges use exact labels only; same-sides range requires known sides matching the centre.',FontSize=11);
end

function value = rangeText(lower,upper)
value = "N/A";
if isfinite(lower) && isfinite(upper)
    value = sprintf('%g - %g',lower,upper);
end
end
