function [fig, axesList, values] = plot_turnaround_difference(time_s, solver_s, task_s, options)
%PLOT_TURNAROUND_DIFFERENCE Signed solver-minus-task durations at native samples.
% No interpolation, invocation shift, gain or unit conversion is applied.
% Supply two axes to embed the overview and amplitude zoom in another figure.
% The zoom changes axis limits only; outside samples remain in values.
arguments
    time_s double
    solver_s double
    task_s double
    options.Axes = []
    options.ZoomLimits_s (1,2) double {mustBeFinite} = [-0.001 0.001]
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
time_s=time_s(:); solver_s=solver_s(:); task_s=task_s(:);
assert(numel(time_s)==numel(solver_s) && numel(time_s)==numel(task_s), ...
    'Time, solver duration and task turnaround must have matching lengths.');
assert(~isempty(time_s) && all(isfinite(time_s)) && all(diff(time_s)>0), ...
    'Time must be finite and strictly increasing.');
assert(options.ZoomLimits_s(1)<0 && options.ZoomLimits_s(2)>0, ...
    'Zoom limits must straddle zero.');
difference_s=solver_s-task_s;
values=table(time_s,solver_s,task_s,difference_s);
if isempty(options.Axes)
    [fig,layout]=plot_layout('Recorded solver minus Task 2 turnaround',2,1,options.Visible);
    axesList=[nexttile(layout);nexttile(layout)];
else
    axesList=options.Axes(:);
    assert(numel(axesList)==2 && all(isgraphics(axesList,'axes')),'Supply exactly two axes.');
    fig=ancestor(axesList(1),'figure');
end
% Keep labels readable on the white scientific-plot/export background.
if isprop(fig,'Theme'), fig.Theme='light'; end
positive=difference_s; positive(difference_s<=0)=NaN;
negative=difference_s; negative(difference_s>=0)=NaN;
for k=1:2
    ax=axesList(k); hold(ax,'on');
    stem(ax,time_s,positive,'Color',[0 .38 .7],'Marker','.','MarkerSize',6, ...
        'DisplayName','Positive: solver duration > Task 2');
    stem(ax,time_s,negative,'Color',[.85 .3 .05],'Marker','.','MarkerSize',6, ...
        'DisplayName','Negative: solver duration < Task 2');
    zero=difference_s==0;
    plot(ax,time_s(zero),difference_s(zero),'k.','HandleVisibility','off');
    yline(ax,0,'k-','HandleVisibility','off');
    set(ax,'YScale','linear'); grid(ax,'on');
    ylabel(ax,'Solver - Task 2 [s]'); xlabel(ax,'Recorded time [s]');
end
valid=difference_s(isfinite(difference_s));
if isempty(valid), magnitude=options.ZoomLimits_s(2); else, magnitude=max(abs(valid)); end
if magnitude==0, magnitude=options.ZoomLimits_s(2); end
ylim(axesList(1),[-magnitude magnitude]);
title(axesList(1),'Signed difference as logged; same sample rows, no invocation alignment');
legend(axesList(1),'Location','best');
ylim(axesList(2),options.ZoomLimits_s);
outside=nnz(isfinite(difference_s) & (difference_s<options.ZoomLimits_s(1) | difference_s>options.ZoomLimits_s(2)));
title(axesList(2),sprintf('Axis zoom [%.6g, %.6g] s; no gain applied (%d samples outside view)', ...
    options.ZoomLimits_s(1),options.ZoomLimits_s(2),outside));
linkaxes(axesList,'x');
metadata=fig.UserData;
if ~isstruct(metadata), metadata=struct(); end
metadata.TurnaroundDifference=values;
fig.UserData=metadata;
end
