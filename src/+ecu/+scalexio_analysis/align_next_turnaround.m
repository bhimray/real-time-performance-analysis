function pairs = align_next_turnaround(time_s, solver_s, task_s)
%ALIGN_NEXT_TURNAROUND Explicit recorded-row pairing, not timestamp resampling.
% Solver sample k is compared with Task 2 sample k+1. Retain both original
% timestamps. The last solver sample has no partner; never wrap or fill it.
time_s=time_s(:); solver_s=solver_s(:); task_s=task_s(:);
assert(~isempty(time_s) && numel(time_s)==numel(solver_s) && numel(time_s)==numel(task_s), ...
    'Time and duration vectors must have equal nonzero lengths.');
assert(all(isfinite(time_s)) && all(diff(time_s)>0),'Need increasing native timestamps.');
n=numel(time_s);
SolverSampleIndex=(1:n).';
TaskSampleIndex=[(2:n).';NaN];
SolverRecordedTime_s=time_s;
TaskRecordedTime_s=[time_s(2:end);NaN];
SolverDuration_s=solver_s;
NextTaskTurnaround_s=[task_s(2:end);NaN];
Difference_s=SolverDuration_s-NextTaskTurnaround_s;
Matched=isfinite(SolverDuration_s) & isfinite(NextTaskTurnaround_s);
pairs=table(SolverSampleIndex,TaskSampleIndex,SolverRecordedTime_s,TaskRecordedTime_s, ...
    SolverDuration_s,NextTaskTurnaround_s,Difference_s,Matched);
end
