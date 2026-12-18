function figureHandle = plot_slacks(record, trial, visible)
%PLOT_SLACKS Returned lower/upper slacks at stages 0:N-1; no terminal slack.
figureHandle=figure('Name','Offline returned slacks','Visible',visible,'Color','w');
layout=tiledlayout(5,2,'TileSpacing','compact');
names=["Lateral velocity","Yaw rate","Road offset","Obstacle 1","Obstacle 2"];
actual={trial.Output.LowerSlack,trial.Output.UpperSlack};
recorded={record.RecordedLowerSlack,record.RecordedUpperSlack};
sides=["Lower","Upper"];
for row=1:5
    for side=1:2
        ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
        count=size(actual{side},2);
        plot(ax,0:count-1,actual{side}(row,:),'.-','DisplayName','Offline output');
        if ~isempty(recorded{side})
            plot(ax,0:count-1,recorded{side}(row,:),'o-','DisplayName','Recorded output');
        end
        title(ax,names(row)+" | "+sides(side));
        xlabel(ax,'Horizon stage (zero based)'); ylabel(ax,'Slack in constraint units');
    end
end
legend(nexttile(layout,1),'Location','best');
title(layout,'Returned slack values; these are not incoming initialization');
end
