function fig = plotSustained(w,visible)
% Show 10-second throughput and per-iteration P99 latency against elapsed time.
arguments
    w table
    visible (1,1) string = "on"
end
fig = figure(Color="white",Visible=visible,Position=[80 80 1150 650]);
layout = tiledlayout(fig,2,1,TileSpacing="compact",Padding="compact");
colors = [0 .35 .68; .85 .32 .04; .04 .51 .36];
metrics = ["IterationsPerSecond","P99_ms"];
labels = ["Throughput (iterations/s)","P99 latency (ms/iteration)"];
for panel = 1:2
    ax = nexttile(layout);
    hold(ax,"on");
    for run = 1:3
        rows = w.Run==run;
        plot(ax,(w.Start_s(rows)+5)/60,w.(metrics(panel))(rows), ...
            Color=colors(run,:),LineWidth=1.25,DisplayName="Run "+run);
    end
    xregion(ax,1,3,FaceColor=[.28 .44 .7],FaceAlpha=.12,HandleVisibility="off");
    xregion(ax,20,25,FaceColor=[.28 .44 .7],FaceAlpha=.12,HandleVisibility="off");
    xlim(ax,[0 25]);
    grid(ax,"on");
    ax.FontSize = 12;
    ylabel(ax,labels(panel));
    if panel==1
        legend(ax,Location="northoutside",Orientation="horizontal",Box="off");
    end
end
xlabel(layout,"Elapsed measurement time (min)");
title(layout,"SCALEXIO throughput and per-iteration latency");
subtitle(layout,"Shaded intervals compare minutes 1-3 and 20-25");
end
