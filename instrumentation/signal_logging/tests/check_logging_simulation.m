function report=check_logging_simulation(destination)
%CHECK_LOGGING_SIMULATION Compare controller outputs and inspect named recordings.
baseline='logging_baseline_test'; instrumented='naming_controller_test';
w=get_param(instrumented,'ModelWorkspace'); prepared=w.getVariable('prepared');
t=(0:0.05:0.8)'; n=numel(t);
enable=(t>=0.1 & t<0.3) | t>=0.6;
reset=t>=0.3 & t<0.5;
x=repmat(prepared.initial.x0',n,1); x(t<0.3,1)=x(t<0.3,1)+0.3;
x(~enable,:)=0;
traffic=zeros(30,4);
traffic(1:2,1)=prepared.initial.P([11 15],1);
traffic(1:2,2)=prepared.initial.P([10 14],1);
traffic(1:2,3)=1; traffic(1:2,4)=prepared.initial.P(8,1)*3.6;
trafficData=repmat(traffic(:)',n,1); trafficData(~enable,:)=0;
vx=prepared.initial.P(1,1)*ones(n,1); vx(~enable)=0;
execution=struct('reset',timeseries(reset,t),'enable',timeseries(enable,t), ...
    'cap',timeseries(200*ones(n,1),t));
measurement=struct('x',timeseries(x,t),'vx',timeseries(vx,t), ...
    's',timeseries(prepared.initial.P(2,1)*ones(n,1),t));
inputs=Simulink.SimulationData.Dataset;
inputs=inputs.addElement(timeseries(zeros(n,1),t),'horizon_prep_in');
inputs=inputs.addElement(timeseries(trafficData,t),'fellow');
inputs=inputs.addElement(execution,'execution');
inputs=inputs.addElement(measurement,'measurements');
inputs=inputs.addElement(timeseries(t,t),'jobLaunchTime_s');
difference=0;
for warm=[true false]
    results=cell(1,2); models={baseline,instrumented};
    for k=1:2
        model=models{k}; in=Simulink.SimulationInput(model);
        in=in.setExternalInput(inputs);
        block=find_system(model,'LookUnderMasks','all','Name','isWarmStart','BlockType','Constant');
        in=in.setBlockParameter(block{1},'Value',num2str(warm));
        in=in.setModelParameter('StopTime','0.8','ReturnWorkspaceOutputs','on', ...
            'SaveOutput','on','OutputSaveName','validation_yout','SaveFormat','Dataset');
        results{k}=sim(in);
    end
    difference=max(difference,compare(results{1}.validation_yout,results{2}.validation_yout));
end
logs=results{2}.ctrl_logs;
names=logs.getElementNames;
assert(numel(names)==numel(unique(names)),'Duplicate recording names');
assert(all(startsWith(names,'ctrl_') | ismember(names,{'Fx','Fy','Mz'})),'Generic recording name');
for name={'ctrl_solver_reset_ack','ctrl_solver_result_valid','ctrl_solver_result_run_id', ...
        'ctrl_solver_result_job_tick','ctrl_solver_xtraj','ctrl_solver_utraj'}
    assert(any(strcmp(names,name{1})),['Missing recording: ' name{1}]);
end
assert(difference==0,'Instrumentation changed controller outputs');
report=struct('maximum_output_difference',difference,'warm_and_cold_with_restart',true, ...
    'unique_recording_names',true,'recorded_channels',numel(names), ...
    'excluded_nondeterministic_telemetry',{{'cpu_time','cpu_time_qp','cpu_time_lin'}});
save(fullfile(destination,'named_logging_sample.mat'),'logs','report','-v7.3');
fid=fopen(fullfile(destination,'simulation_checks.json'),'w');
cleanup=onCleanup(@()fclose(fid)); fwrite(fid,jsonencode(report,PrettyPrint=true));
disp(report);
end

function difference=compare(a,b)
difference=0;
if isa(a,'Simulink.SimulationData.Dataset')
    assert(a.numElements==b.numElements);
    for k=1:a.numElements, difference=max(difference,compare(a{k}.Values,b{k}.Values)); end
elseif isa(a,'timeseries')
    assert(isequal(a.Time,b.Time));
    assert(isequal(size(a.Data),size(b.Data)));
    assert(isequal(isnan(a.Data),isnan(b.Data)));
    delta=abs(double(a.Data)-double(b.Data)); delta(isnan(delta))=0;
    difference=max(delta,[],'all');
elseif isstruct(a)
    fields=fieldnames(a); assert(isequal(fields,fieldnames(b)));
    for k=1:numel(fields)
        if any(strcmpi(fields{k},{'cpu_time','cpu_time_qp','cpu_time_lin'})), continue; end
        difference=max(difference,compare(a.(fields{k}),b.(fields{k})));
    end
else
    assert(isequaln(a,b));
end
end
