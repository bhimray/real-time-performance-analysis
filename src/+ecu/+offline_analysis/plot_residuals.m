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
    % Some failed-QP statistics buffers include an unevaluated last row.
    % Conservatively hide it for status 4. Stored raw statistics are unchanged.
    if statuses(panel)==4 && size(residuals,1)>1, residuals=residuals(1:end-1,:); end
    for component=1:min(4,size(residuals,2))
        y=abs(residuals(:,component)); y(y==0)=eps; y(~isfinite(y))=NaN;
        semilogy(ax,0:numel(y)-1,y,'.-');
    end
    set(ax,'YScale','log');
    title(ax,labels(panel)+" | status "+statuses(panel));
    xlabel(ax,'SQP iteration (0 = initial iterate)'); ylabel(ax,'Absolute KKT residual');
    legend(ax,{'Stationarity','Equality','Inequality','Complementarity'},'Location','best');
end
title(layout,'Zeros displayed at eps; status 4 last row omitted conservatively');
end
