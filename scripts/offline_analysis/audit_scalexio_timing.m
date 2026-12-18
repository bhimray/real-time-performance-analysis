function folder = audit_scalexio_timing(projectRoot)
%AUDIT_SCALEXIO_TIMING Read original MAT/profiler files without shifting data.
% The profiler layout is observed little-endian 44-byte records, not a vendor
% format specification. TickSeconds=1e-9 is the existing inferred scale.
if nargin<1, projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath')))); end
base=fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO');
loaded=load(fullfile(base,'rec1_012.mat'));
raw=loaded.rec1_012; y=raw.Y;
names=string({y.Name}); paths=string({y.Path});
solverId=find(endsWith(paths,'/telemetry_unwrapped/solver_time_s'));
taskId=find(names=="Task Turnaround Time" & endsWith(paths,'/Periodic Task 2'));
runnableId=find(startsWith(names,'Turnaround Time - Runnable') & endsWith(paths,'/Periodic Task 2/nmpc_controller_new'));
counterId=find(names=="Task Call Counter" & endsWith(paths,'/Periodic Task 2'));
overrunId=find(names=="Overrun Count" & endsWith(paths,'/Periodic Task 2'));
ids=[solverId taskId runnableId counterId overrunId];
assert(numel(ids)==5 && all([y(ids).XIndex]==y(solverId).XIndex),'Ambiguous channels or different clocks.');
t=raw.X(y(solverId).XIndex).Data(:);
solver=y(solverId).Data(:); task=y(taskId).Data(:); runnable=y(runnableId).Data(:);
SampleIndex=(1:numel(t)).';
samples=table(SampleIndex,t,solver,task,runnable,y(counterId).Data(:),y(overrunId).Data(:), ...
    'VariableNames',{'SampleIndex','RecordedTime_s','Solver_s','Task_s','Runnable_s','TaskCallCounter','OverrunCount'});
candidate=table(SampleIndex(1:end-1),solver(1:end-1),runnable(1:end-1),task(2:end), ...
    task(2:end)-solver(1:end-1),task(2:end)-runnable(1:end-1), ...
    'VariableNames',{'CurrentSampleIndex','CurrentSolver_s','CurrentRunnable_s','CandidateNextTask_s', ...
    'CandidateTaskMinusSolver_s','CandidateTaskMinusRunnable_s'});
% Independently scan ORIGINAL bytes. Keep raw row IDs and integer ticks.
file=fullfile(base,'Profile_2026_11_24_23_25_03');
fid=fopen(file,'rb'); assert(fid>=0); cleanup=onCleanup(@()fclose(fid));
events=table(); offset=0;
while true
    bytes=fread(fid,[44 65536],'*uint8');
    if isempty(bytes), break; end
    assert(size(bytes,1)==44,'Incomplete profiler record.');
    n=size(bytes,2);
    stream=field(33:36,'uint32'); source=field(37:38,'uint16');
    cpu=field(41:42,'uint16'); code=field(43:44,'uint16');
    select=stream==13293701 & source==24 & cpu==4 & ismember(code,[21 22]);
    start=field(1:8,'uint64'); finish=field(9:16,'uint64');
    row=uint64(offset+(1:n)).';
    events=[events;table(row(select),start(select),finish(select),code(select), ...
        'VariableNames',{'RawRow','StartTick','EndTick','Code'})]; %#ok<AGROW>
    offset=offset+n;
end
clear cleanup;
entries=events(events.Code==21,:); exits=events(events.Code==22,:);
entries.ExitRawRow=zeros(height(entries),1,'uint64');
for k=1:height(entries)
    match=find(exits.StartTick==entries.EndTick(k));
    if numel(match)==1, entries.ExitRawRow(k)=exits.RawRow(match); end
end
assert(all(entries.EndTick>=entries.StartTick));
entries.DurationTicks=entries.EndTick-entries.StartTick;
entries.Elapsed_s=double(entries.DurationTicks)*1e-9;
long=entries(entries.Elapsed_s>0.05 & entries.ExitRawRow~=0,:);
long.MatSampleIndex=NaN(height(long),1); long.DurationDifference_s=NaN(height(long),1);
long.CompletionOffset_s=NaN(height(long),1);
for k=1:height(long)
    [difference,index]=min(abs(solver-long.Elapsed_s(k)));
    long.MatSampleIndex(k)=index; long.DurationDifference_s(k)=difference;
    long.CompletionOffset_s(k)=double(long.EndTick(k))*1e-9-t(index);
end
folder=fullfile(base,"rec1_012_timing_invocation_audit");
if ~isfolder(folder), mkdir(folder); end
writetable(samples,fullfile(folder,'raw_mat_timing.csv'));
writetable(candidate,fullfile(folder,'adjacent_row_candidates.csv'));
writetable(events,fullfile(folder,'raw_controller_entry_exit_records.csv'));
writetable(entries,fullfile(folder,'entry_endpoint_checks.csv'));
writetable(long,fullfile(folder,'long_profiler_spans.csv'));
channelInfo=table(ids(:),names(ids).',paths(ids).',[y(ids).XIndex].',[y(ids).DownSampling].', ...
    'VariableNames',{'RawYIndex','Name','Path','XIndex','DownSampling'});
writetable(channelInfo,fullfile(folder,'raw_channel_identity.csv'));
report=fullfile(folder,'READ_ME.txt'); fid=fopen(report,'w'); cleanup=onCleanup(@()fclose(fid));
fprintf(fid,'No source recording or plot modified. No alignment shift applied.\n');
fprintf(fid,'Original MAT channels: solver Y%d, task Y%d, runnable Y%d; all XIndex=%d.\n',solverId,taskId,runnableId,y(solverId).XIndex);
fprintf(fid,'Same-row Task >= Solver: %d/%d.\n',nnz(task>=solver),numel(t));
fprintf(fid,'Same-row Runnable - Solver range: %.17g to %.17g seconds.\n',min(runnable-solver),max(runnable-solver));
fprintf(fid,'Next-row Task >= Current Solver: %d/%d.\n',nnz(candidate.CandidateTaskMinusSolver_s>=0),height(candidate));
fprintf(fid,'Next Task - Current Solver range: %.17g to %.17g seconds.\n',min(candidate.CandidateTaskMinusSolver_s),max(candidate.CandidateTaskMinusSolver_s));
fprintf(fid,'Next Task - Current Runnable range: %.17g to %.17g seconds.\n',min(candidate.CandidateTaskMinusRunnable_s),max(candidate.CandidateTaskMinusRunnable_s));
fprintf(fid,'Raw controller entries: %d; exits: %d; unique exact endpoint matches: %d.\n',height(entries),height(exits),nnz(entries.ExitRawRow));
fprintf(fid,'Long spans matched by duration signature: %d. Candidate matches, not an assumed clock shift.\n',height(long));
fprintf(fid,'Completion-offset spread: %.17g seconds.\n',max(long.CompletionOffset_s)-min(long.CompletionOffset_s));
fprintf(fid,'Profiler tick interpretation: 1e-9 seconds/tick, inferred and corroborated, not vendor-certified. Raw integer ticks retained.\n');
fprintf(fid,'S-function source: solve call line 369, time_tot read line 371, output port 8 write lines 404-405 (inspect actual file for line shifts).\n');
fprintf(fid,'RTOS Task 2 scheduler/write-site source and exact deployed executable identity were NOT available in the inspected project.\n');
fprintf(fid,'Conclusion: raw arrays show current solver/runnable values with a one-record-late Task turnaround pattern. Exact RTOS write callback remains unverified.\n');
clear cleanup;
fprintf('Timing evidence saved: %s\n',folder);
    function values=field(indices,type)
        values=typecast(reshape(bytes(indices,:),[],1),type).';
        values=values(:);
    end
end
