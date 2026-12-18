function figureHandle = plot_overview(results, visible)
%PLOT_OVERVIEW Compare recorded solves with independent cap/start experiments.
figureHandle=figure('Name','Offline solve comparison','Visible',visible,'Color','w');
layout=tiledlayout(3,2,'TileSpacing','compact');
tableData=results.Summary;
fields=["SolveTime_ms","QpTime_ms","Iterations","Status","Cost","UMaxAbsDifference"];
labels=["Solve time [ms]","QP time [ms]","SQP iterations","Solver status", ...
    "Cost","Max absolute input difference [mixed N and N m]"];
groups=string(tableData.Start)+", cap "+string(tableData.Cap);
for panel=1:numel(fields)
    ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
    for group=unique(groups,'stable').'
        mask=groups==group;
        plot(ax,tableData.Time_s(mask),tableData.(fields(panel))(mask), ...
            '.-','DisplayName',group);
    end
    r=results.Records;
    recordedFields=["RecordedTime_s","RecordedQpTime_s","RecordedIterations","RecordedStatus","RecordedCost"];
    if panel<=5
        values=[r.(recordedFields(panel))];
        if panel<=2, values=values*1000; end
        plot(ax,[r.Time_s],values,'kx','DisplayName','Recorded');
    end
    ylabel(ax,labels(panel)); xlabel(ax,'Native record time [s]');
end
legend(nexttile(layout,1),'Location','best');
title(layout,'Independent frozen-input solves; missing values remain missing');
end
