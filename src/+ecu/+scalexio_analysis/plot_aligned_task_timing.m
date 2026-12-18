function [fig, pairs] = plot_aligned_task_timing(record, visible)
%PLOT_ALIGNED_TASK_TIMING Separate next-record comparison; preserve raw plots.
% This is the explicitly selected k -> k+1 alignment supported by the audit,
% not a claim of independently verified invocation IDs at every sample.
if nargin<2, visible="on"; end
timing=record.timing;
if ismember('recorded_time_s',timing.Properties.VariableNames)
    time=timing.recorded_time_s;
else
    time=seconds(timing.Time);
end
pairs=ecu.scalexio_analysis.align_next_turnaround(time, ...
    timing.solver_time_s,timing.task2_turnaround_time_s);
[fig,layout]=plot_layout('SCALEXIO next-record timing alignment: solver(k) vs Task 2(k+1)',3,1,visible);
ax=gobjects(3,1);
for k=1:3, ax(k)=nexttile(layout); end
hold(ax(1),'on');
plot(ax(1),time,pairs.SolverDuration_s,'.','DisplayName','Solver(k), including last unmatched sample');
plot(ax(1),time,pairs.NextTaskTurnaround_s,'x','DisplayName','Task 2(k+1), displayed at solver time t(k)');
plot(ax(1),time(end),pairs.SolverDuration_s(end),'ko','MarkerSize',8, ...
    'DisplayName','Last solver sample: unmatched');
grid(ax(1),'on'); ylabel(ax(1),'Duration [s]');
title(ax(1),sprintf('Explicit next-record pairing; final solver sample %d remains unmatched',height(pairs)));
legend(ax(1),'Location','best');
ecu.scalexio_analysis.plot_turnaround_difference(time,pairs.SolverDuration_s, ...
    pairs.NextTaskTurnaround_s,Axes=ax(2:3),ZoomLimits_s=[-0.00004 0.000005]);
title(ax(2),'Aligned signed difference: solver(k) - Task 2(k+1); last difference = NaN');
title(ax(3),'Axis zoom [-0.00004, +0.000005] s; no gain, interpolation or endpoint fill');
for k=1:3, xlabel(ax(k),'Solver recorded time t(k) [s]'); end
for k=2:3, ylabel(ax(k),'Solver(k) - Task 2(k+1) [s]'); end
linkaxes(ax,'x');
fig.UserData.AlignedTiming=pairs;
fig.UserData.Alignment='Solver row k paired with next recorded Task 2 row k+1; both original times retained in AlignedTiming.';
end
