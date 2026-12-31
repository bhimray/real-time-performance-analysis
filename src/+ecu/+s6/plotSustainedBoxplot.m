function fig = plotSustainedBoxplot(result,visible)
% Compare the early and late S6 distributions using saved Gate B prime tables.
arguments
    result (1,1) struct
    visible (1,1) string = "on"
end
fig = figure(Color="white",Visible=visible,Position=[80 80 1150 530]);
layout = tiledlayout(fig,1,2,TileSpacing="compact",Padding="compact");
w = result.Windows;
s = result.Solves;

% Group 10-second throughput observations by run and elapsed interval.
left = nexttile(layout);
boxes = drawBoxes(left,w.Run,w.Start_s,w.IterationsPerSecond);
title(left,"Throughput over 10-second windows");
ylabel(left,"SQP iterations per second of task time");

% Group per-solve task latency by run using the same interval boundaries.
right = nexttile(layout);
drawBoxes(right,s.Run,s.Model_s,s.Latency_ms);
title(right,"Latency per SQP iteration");
ylabel(right,"Task turnaround per iteration (ms)");

key = legend(left,boxes,["Early (1-3 min)","Late (20-25 min)"], ...
    Orientation="horizontal",Box="off");
key.Layout.Tile = "south";
end

function boxes = drawBoxes(ax,run,time,value)
early = time>=60 & time<180;
late = time>=1200 & time<1500;
use = early | late;
phase = categorical(double(late(use)),[0 1],["Early","Late"]);
colors = [0 .35 .68; .85 .32 .04];
boxes = boxchart(ax,run(use),value(use),GroupByColor=phase, ...
    MarkerStyle="o",MarkerSize=4,LineWidth=1.3);
for i = 1:2
    boxes(i).BoxFaceColor = colors(i,:);
    boxes(i).MarkerColor = colors(i,:);
end
ax.FontSize = 13;
ax.YGrid = "on";
xticks(ax,1:3);
xticklabels(ax,["Run 1","Run 2","Run 3"]);
xlim(ax,[.5 3.5]);
end
