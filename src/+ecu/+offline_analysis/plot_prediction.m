function figureHandle = plot_prediction(record, trial, config, visible)
%PLOT_PREDICTION Physical units and actual horizon node times, no interpolation.
figureHandle=figure('Name','Offline five-state horizon','Visible',visible,'Color','w');
layout=tiledlayout(4,2,'TileSpacing','compact');
names=["Lateral error [m]","Heading error [rad]","Speed error [m/s]", ...
    "Lateral velocity [m/s]","Yaw rate [rad/s]","Fx [N]","Fy [N]","Mz [N m]"];
for panel=1:8
    ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
    if panel<=5
        row=panel; time=(0:config.N)*config.Ts;
        guess=record.WarmX(row,:); recorded=record.RecordedX(row,:); actual=trial.Output.X(row,:);
    else
        row=panel-5; time=(0:config.N-1)*config.Ts;
        guess=record.WarmU(row,:); recorded=record.RecordedU(row,:); actual=trial.Output.U(row,:);
    end
    plot(ax,time,guess,':','DisplayName','Recorded incoming primal guess');
    plot(ax,time,recorded,'o-','DisplayName','Recorded returned values');
    plot(ax,time,actual,'.-','DisplayName','Offline returned values');
    ylabel(ax,names(panel)); xlabel(ax,'Horizon time from input [s]');
end
legend(nexttile(layout,1),'Location','best');
title(layout,sprintf('Sample %d | cap %d | %s | status %d', ...
    record.Index,trial.Cap,trial.Start,trial.Output.Status));
end
