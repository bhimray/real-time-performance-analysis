function figureHandle = plot_residuals(record, trial, visible)
%PLOT_RESIDUALS Outer-SQP KKT residuals, not inner-QP residual histories.
figureHandle=figure('Name','Offline outer-SQP residuals','Visible',visible,'Color','w');
layout=tiledlayout(1,2,'TileSpacing','compact');
values={record.RecordedResiduals,trial.Output.Residuals};
statuses=[record.RecordedStatus trial.Output.Status];
labels=["Recorded","Offline"];
for panel=1:2
    ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
    residuals=values{panel};
    ecu.offline_analysis.plot_residual_history(ax, residuals, statuses(panel));
    title(ax,labels(panel)+" | status "+statuses(panel));
end
title(layout,'Zeros displayed at eps; status 4 last row omitted conservatively');
end
