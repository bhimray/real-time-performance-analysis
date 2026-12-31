function [solves,audit] = readSustainedRun(file,run)
% Decode the three formal 121 ms recordings. Reject incomplete or misaligned runs.
groups = mdfRead(file);
assert(isscalar(groups),"Expected one recorder raster in %s",file);
raw = groups{1};
signal = @(name) double(raw.("Model Root/"+name+"/In1"));
task = @(name) double(raw.("Simulation and RTOS/Task Information Variables/Periodic Task 1/"+name));

% The previous attempt's done phase can remain at the beginning of the file.
phase = signal("phase");
active = signal("pilot_mode")==0 & phase==3;
idx = find(active);
assert(numel(idx)==12397 && all(diff(idx)==1),"Incomplete measurement in %s",file);
next = idx+1;
assert(next(end)<=height(raw),"Missing final timing sample in %s",file);
id = signal("run_id");
assert(all(id(idx)==run+3),"Wrong formal run ID in %s",file);
warm = find(id==run+3 & phase==2);
idle = find(id==run+3 & phase==1);
assert(numel(idle)==496 && numel(warm)==496 && ...
    all(diff([idle;warm;idx])==1),"Check idle and warm-up phases in %s",file);

% Check each launch against its returned solve and the expected ten-record cycle.
allSolves = [warm;idx];
valid = signal("armed")==1 & signal("launch_active")==1 & ...
    signal("result_valid")==1 & signal("solver_reset_ack")==1 & ...
    signal("commanded_cap")==10 & signal("sqp_iterations")==10 & ...
    signal("solver_status")==2 & signal("pilot_mode")==0;
assert(all(valid(allSolves)),"Unexpected solve flags, status or workload in %s",file);
solveID = signal("solve_id");
record = signal("record_id");
returned = signal("result_solve_id");
requested = signal("requested_record_id");
assert(all(diff(solveID(allSolves))==1) && ...
    isequal(returned(allSolves),solveID(allSolves)) && ...
    isequal(record(allSolves),requested(allSolves)),"Solve identity mismatch in %s",file);
for rows = {warm,idx}
    indices = rows{1};
    assert(isequal(record(indices),1+mod((0:numel(indices)-1)',10)), ...
        "Unexpected replay order in %s",file);
end
done = signal("done");
fault = signal("driver_fault");
assert(done(next(end))==1 && phase(next(end))==4 && ...
    all(fault(idle(1):next(end))==0),"Incomplete run or driver fault in %s",file);

% The RTOS publishes the previous invocation's duration on the next task hit.
calls = task("Task Call Counter");
overruns = task("Overrun Count");
turnaround = task("Task Turnaround Time");
solver = signal("solver_time_s");
assert(all(calls(next)-calls(idx)==1) && all(overruns(next)>=overruns(idx)), ...
    "Missing task hit or counter reset in %s",file);
gap = (turnaround(next)-solver(idx))*1e6;
assert(all(isfinite(gap) & gap>=0 & gap<1000) && all(solver(idx)>0), ...
    "Check task alignment (expected overhead below 1 ms) in %s",file);

% Model time defines the replay schedule. Keep the recorder clock independently.
elapsed = signal("phase_time_s");
clock = seconds(raw.Properties.RowTimes-raw.Properties.RowTimes(idx(1)));
assert(all(abs(elapsed(idx)-(0:numel(idx)-1)'*.121)<1e-6) && ...
    all(diff(clock([idx;next(end)]))>0),"Unexpected period or timestamps in %s",file);
iterations = signal("sqp_iterations");
solves = table(repmat(run,size(idx)),idx,solveID(idx),record(idx),elapsed(idx), ...
    clock(idx),iterations(idx),solver(idx)*1000,turnaround(next)*1000, ...
    overruns(next)-overruns(idx),VariableNames=["Run","Sample","SolveID","Record", ...
    "Model_s","Recorder_s","Iterations","Solver_ms","Turnaround_ms","Overruns"]);
solves.Latency_ms = solves.Turnaround_ms./solves.Iterations;
[~,base,ext] = fileparts(file);
audit = table(run,string(base)+ext,id(idx(1)),numel(warm),clock(next(end)), ...
    min(gap),max(gap),nnz(solves.Turnaround_ms>121),sum(solves.Overruns), ...
    VariableNames=["Run","File","RunID","WarmupSolves","Wall_s","MinGap_us", ...
    "MaxGap_us","DeadlineMisses","Overruns"]);
end

