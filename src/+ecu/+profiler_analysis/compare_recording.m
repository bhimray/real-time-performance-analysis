function comparison=compare_recording(profile,recordingFile,outputFolder)
% Cross-check distinctive long spans against solver telemetry; no clock edits.
loaded=load(recordingFile); names=fieldnames(loaded);
valid=structfun(@(x) isstruct(x)&&isscalar(x)&&all(isfield(x,{'X','Y'})),loaded);
assert(nnz(valid)==1,'Expected one raw ControlDesk recording.');
r=loaded.(names{valid});
paths=string({r.Y.Path}); labels=string({r.Y.Name});
row=find(endsWith(paths,'/telemetry_unwrapped/solver_time_s')&labels=="Out1");
assert(isscalar(row),'Expected one solver-time channel.');
v=double(r.Y(row).Data(:)); t=double(r.X(r.Y(row).XIndex).Data(:));
threshold=0.05; keep=isfinite(v)&v>threshold;
matTimes=t(keep); matDurations=v(keep);
assert(~isempty(matTimes),'No distinctive solver durations above 50 ms.');
e=profile.executions; keys=profile.streamSummary;
best=Inf; chosen=[];
for k=1:height(keys)
    q=find(e.StreamID==keys.StreamID(k)&e.SourceID==keys.SourceID(k)& ...
        e.CpuID==keys.CpuID(k)&e.Elapsed_s>threshold);
    [~,order]=sort(e.StartTime_s(q)); q=q(order);
    if numel(q)~=numel(matTimes), continue; end
    error=max(abs(e.Elapsed_s(q)-matDurations));
    if error<best, best=error; chosen=q; end
end
assert(~isempty(chosen)&&best<0.001, ...
    'No unambiguous long-span candidate within 1 ms of solver durations; inspect manually.');
% This sequence match is corroboration, not native-format validation.
matched=e(chosen,:);
offset=matched.EndTime_s-matTimes;
comparison=struct('Status',"Heuristic cross-check; native validation pending", ...
    'RecordingFile',string(recordingFile),'LongDurationThreshold_s',threshold, ...
    'EstimatedOffset_s',median(offset),'OffsetRange_s',max(offset)-min(offset), ...
    'MaximumDurationDifference_s',best, ...
    'Note',"Subtract EstimatedOffset_s for a separate comparison axis only. Matching five peaks does not establish absolute synchronization, completeness, or CPU execution time.");
comparison.matches=table(matTimes,matDurations,matched.StartTime_s,matched.EndTime_s, ...
    matched.Elapsed_s,offset,matched.StartRecordIndex,matched.EndRecordIndex, ...
    'VariableNames',{'MatTime_s','SolverDuration_s','ProfilerStart_s','ProfilerEnd_s', ...
    'ProfilerElapsed_s','CompletionOffset_s','StartRecordIndex','EndRecordIndex'});
comparison.CandidateStream=matched(1,{'StreamID','SourceID','CpuID'});
device=string(r.Y(row).Device);
overrun=find(string({r.Y.Device})==device & labels=="Overrun Count");
comparison.MatOverrunIncrease=NaN;
if isscalar(overrun)
    counter=double(r.Y(overrun).Data(:));
    if all(diff(counter)>=0), comparison.MatOverrunIncrease=counter(end)-counter(1); end
end
o=profile.overrunEvents;
comparison.ProfilerOverrunCodeCount=nnz(o.StreamID==matched.StreamID(1)& ...
    o.SourceID==matched.SourceID(1)&o.CpuID==matched.CpuID(1));
writetable(comparison.matches,fullfile(outputFolder,'mat_comparison.csv'));
save(fullfile(outputFolder,'mat_comparison.mat'),'comparison');
disp(comparison.matches);
fprintf('Estimated offset %.9f s; spread %.3f us; MAT overrun increase %g; profiler code-23 count %d.\n', ...
    comparison.EstimatedOffset_s,1e6*comparison.OffsetRange_s, ...
    comparison.MatOverrunIncrease,comparison.ProfilerOverrunCodeCount);
end
