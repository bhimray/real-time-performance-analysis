function [fig, report, difference] = plot_gate_dry_run(auditFile, options)
%PLOT_GATE_DRY_RUN Slide 3: per-record controller turnaround at w=0 and w=100.
arguments
    auditFile (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","gate_a", ...
        "analysis","new_mat_exports","gate_recording_audit.mat")
    options.Title (1,1) string = "Fixed-iteration solver replay: zero versus high memory load"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
saved = ecu.s4.support.readArtifact(auditFile);
report = sortrows(saved.PerRecord,{'LoadLevel_pct','RecordId'});
report = report(ismember(report.LoadLevel_pct,[0 100]),:);
zero = report(report.LoadLevel_pct == 0,:);
high = report(report.LoadLevel_pct == 100,:);
assert(~isempty(zero) && isequal(zero.RecordId,high.RecordId) && ...
    numel(unique(zero.RecordId)) == height(zero), ...
    'ecu:s4:GatePlotRecordIds','Require matching unique record IDs at w=0 and w=100.');
records = zero.RecordId;
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[80 80 1300 800]);
layout = tiledlayout(fig,2,1,TileSpacing='compact',Padding='compact');
ax = nexttile(layout);
hold(ax,'on');
colors = [0.10 0.45 0.75;0.85 0.40 0.10];
markers = ["o","s"];
conditions = [0 100];
for index = 1:2
    data = report(report.LoadLevel_pct == conditions(index),:);
    source = saved.Files(ismember(saved.Files.File,data.File),:);
    assert(height(source) == 1 && sum(data.Trials) == source.ValidUniqueSolves, ...
        'ecu:s4:GatePlotCounts','Per-record and capture solve counts disagree.');
    y = 1000*data.TaskMedian_s;
    lower = 1000*data.TaskP05_s;
    upper = 1000*data.TaskP95_s;
    assert(all(isfinite([y;lower;upper])) && all(lower <= y & y <= upper), ...
        'ecu:s4:GatePlotTiming','Finite ordered task-turnaround percentiles required.');
    % X: frozen problem ID; Y: aligned task turnaround in ms, with observed P05/P95.
    errorbar(ax,data.RecordId,y,y-lower,upper-y,'-',Marker=markers(index), ...
        Color=colors(index,:),MarkerFaceColor=colors(index,:),LineWidth=1.6, ...
        CapSize=8,DisplayName="w = "+conditions(index)+"% (load model present)");
end
xticks(ax,records);
xlim(ax,[min(records)-0.6 max(records)+0.6]);
ylim(ax,[0 max(report.TaskP95_s)*1000*1.15]);
xlabel(ax,'Frozen optimization problem ID');
ylabel(ax,'Controller-task turnaround (ms)');
grid(ax,'on');
box(ax,'off');
ax.FontSize = 12;
ax.GridAlpha = 0.15;
legend(ax,Location='northwest');
if isequal(records,(1:10).')
    xline(ax,5.5,'k:',HandleVisibility='off');
    subtitle(ax,'Lab library: IDs 1-5 obstacle-inactive; IDs 6-10 obstacle-active | bars: observed 5th-95th percentiles');
end
title(layout,options.Title,Interpreter='none');
% X: exact problem ID; Y: difference of per-record medians, high minus zero load.
delta = (high.TaskMedian_s-zero.TaskMedian_s)*1e6;
difference = table(records,zero.TaskMedian_s*1000,high.TaskMedian_s*1000,delta, ...
    VariableNames={'RecordId','MedianZero_ms','MedianHigh_ms','MedianDifference_us'});
differenceAx = nexttile(layout);
plot(differenceAx,records,delta,'-o',Color=[0.20 0.45 0.30], ...
    MarkerFaceColor=[0.20 0.45 0.30],LineWidth=1.8);
yline(differenceAx,0,'k--');
xticks(differenceAx,records);
xlim(differenceAx,[min(records)-0.6 max(records)+0.6]);
bounds = [min([delta;0]),max([delta;0])];
padding = max(1,0.10*diff(bounds));
ylim(differenceAx,bounds+[-padding padding]);
xlabel(differenceAx,'Frozen optimization problem ID');
ylabel(differenceAx,'Median difference (\mus)');
title(differenceAx,'w=100 median - w=0 median; positive means slower at high load');
grid(differenceAx,'on');
box(differenceAx,'off');
differenceAx.FontSize = 12;
differenceAx.GridAlpha = 0.15;
linkaxes([ax,differenceAx],'x');
end
