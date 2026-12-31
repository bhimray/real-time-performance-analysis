function [fig, report] = plot_gate_calibration(auditFile, options)
%PLOT_GATE_CALIBRATION Slide 2: measured load turnaround versus nominal level.
arguments
    auditFile (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","gate_a", ...
        "analysis","new_mat_exports","gate_recording_audit.mat")
    options.Title (1,1) string = "Measured memory-load calibration"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
saved = ecu.s4.support.readArtifact(auditFile);
report = sortrows(saved.Calibration,'Level_pct');
assert(isequal(report.Level_pct,[0;1;2;5;10;25;50;75;100]), ...
    'ecu:s4:GatePlotLevels','Expected the nine nominal calibration levels.');
y = report.MeasuredTurnaround_s*1e6;
lower = report.P05_s*1e6;
upper = report.P95_s*1e6;
target = report.TargetTurnaround_s*1e6;
assert(all(isfinite([y;lower;upper;target])) && all(lower <= y & y <= upper), ...
    'ecu:s4:GatePlotCalibration','Expected finite median and ordered P05/P95 values.');
fig = figure(Name=options.Title,Color='w',Visible=options.Visible,Position=[100 100 1200 650]);
ax = axes(fig,Position=[0.09 0.18 0.87 0.68]);
hold(ax,'on');
% X: nine nominal levels; Y: native load-task median and P05/P95 in microseconds.
x = (1:height(report)).';
errorbar(ax,x,y,y-lower,upper-y,'-o',Color=[0.10 0.45 0.75], ...
    MarkerFaceColor=[0.10 0.45 0.75],LineWidth=1.8,CapSize=10, ...
    DisplayName='Measured median; bars: 5th-95th percentiles');
plot(ax,x,target,'--s',Color=[0.25 0.25 0.25],LineWidth=1.5,DisplayName='Nominal target');
% Place values above both the target and percentile bars, clear of the curves.
labelY = max(upper,target)+max(upper)*0.05;
text(ax,x-0.08,labelY,compose('%.1f',y), ...
    HorizontalAlignment='center',VerticalAlignment='bottom',FontSize=11, ...
    FontWeight='bold',Color=[0.05 0.25 0.45],BackgroundColor='white', ...
    Margin=2,Tag='TurnaroundValueLabel');
xticks(ax,x);
xticklabels(ax,string(report.Level_pct));
xlim(ax,[0.5 numel(x)+0.5]);
ylim(ax,[0 max(upper)*1.20]);
xlabel(ax,'Nominal memory-load level (%)');
ylabel(ax,'Load-task turnaround (\mus)');
title(ax,options.Title,Interpreter='none');
subtitle(ax,'Controller idle | last 5 s of common coverage | nominal 100% targets 900 microseconds');
grid(ax,'on');
box(ax,'off');
ax.FontSize = 12;
ax.GridAlpha = 0.15;
legend(ax,Location='northwest');
end
