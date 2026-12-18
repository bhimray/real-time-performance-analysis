function figureHandle = plot_multipliers(record, trial, visible)
%PLOT_MULTIPLIERS Raw lam at horizon stage zero; not pi or all-stage lam.
figureHandle=figure('Name','Offline stage-zero multipliers','Visible',visible,'Color','w');
ax=axes(figureHandle); hold(ax,'on'); grid(ax,'on');
plot(ax,0:numel(trial.Output.Lam0)-1,trial.Output.Lam0,'.-','DisplayName','Offline output');
if ~isempty(record.RecordedLam0)
    plot(ax,0:numel(record.RecordedLam0)-1,record.RecordedLam0,'o-','DisplayName','Recorded output');
end
xlabel(ax,'Raw multiplier component (zero based)'); ylabel(ax,'lam');
title(ax,'Stage-zero lam only; component order belongs to the generated solver');
legend(ax,'Location','best');
end
