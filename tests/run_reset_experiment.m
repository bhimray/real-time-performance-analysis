function report = run_reset_experiment()
%RUN_RESET_EXPERIMENT Exercise the compiled controller and the real solver MEX.
stage = fileparts(fileparts(mfilename('fullpath')));
model = 'reset_controller_test';
open_system(fullfile(stage,'tests',[model '.slx']));
w = get_param(model,'ModelWorkspace');
prepared = w.getVariable('prepared');
fresh = simulateFixture(false,true);
repeated = simulateFixture(true,true);
cold = simulateFixture(true,false);

freshIndex = firstSolve(fresh,1);
repeatIndex = firstSolve(repeated,2);
fields = {'command','trajectory','status','piInit','lamInit','slInit', ...
    'suInit','xInit','uInit','parameters'};
maxDifference = 0;
for k=1:numel(fields)
    left = sample(fresh,fields{k},freshIndex);
    right = sample(repeated,fields{k},repeatIndex);
    difference = max(abs(left-right));
    maxDifference = max(maxDifference,difference);
    assert(difference < 1e-10, ...
        'Prior run affected first solve: %s difference=%g',fields{k},difference);
end
for result={fresh,repeated,cold}
    out=result{1};
    valid=out.capture_valid.Data(:);
    idle=~logical(valid);
    assert(all(out.capture_resetAck.Data(idle)==1),'Idle did not acknowledge reset.');
    assert(all(out.capture_status.Data(idle)==-999),'Idle executed a solve.');
    command=out.capture_command.Data;
    assert(all(command(idle,:)==0,'all'),'Idle retained solver command output.');
end
valid=logical(cold.capture_valid.Data(:));
for field={'piInit','lamInit','slInit','suInit'}
    data=cold.(['capture_' field{1}]).Data;
    assert(all(data(valid,:)==0,'all'),'Cold mode reused dual/slack guesses.');
end
assert(any(repeated.capture_piInit.Data~=0,'all') || ...
       any(repeated.capture_lamInit.Data~=0,'all'), ...
       'Warm mode never reused multipliers.');
report=struct('fresh_vs_after_prior_run_max_abs_difference',maxDifference, ...
    'first_solve_equal',true,'idle_never_solves',true, ...
    'cold_initializations_zero',true,'warm_initializations_reused',true, ...
    'reset_accepts_uninitialized_sensor_inputs',true);
disp(report);
save(fullfile(stage,'tests','reset_experiment_results.mat'),'report');

    function out = simulateFixture(priorRun,warmMode)
        t=(0:0.05:0.8)';
        n=numel(t);
        enable=t>=0.1;
        reset=false(n,1);
        x=repmat(prepared.initial.x0',n,1);
        if priorRun
            reset=t>=0.3 & t<0.5;
            enable=(t>=0.1 & t<0.3) | t>=0.6;
            x(t<0.3,1)=x(t<0.3,1)+0.3;
            x(t<0.3,2)=x(t<0.3,2)+0.02;
        end
        traffic=zeros(30,4);
        traffic(1:2,1)=prepared.initial.P([11 15],1);
        traffic(1:2,2)=prepared.initial.P([10 14],1);
        traffic(1:2,3)=1;
        traffic(1:2,4)=prepared.initial.P(8,1)*3.6;
        trafficData=repmat(traffic(:)',n,1);
        trafficData(~enable,:)=0;
        x(~enable,:)=0;
        vx=prepared.initial.P(1,1)*ones(n,1);
        vx(~enable)=0;
        execution=struct('reset',timeseries(reset,t), ...
            'enable',timeseries(enable,t),'cap',timeseries(200*ones(n,1),t));
        measurements=struct('x',timeseries(x,t), ...
            'vx',timeseries(vx,t), ...
            's',timeseries(prepared.initial.P(2,1)*ones(n,1),t));
        inputs=Simulink.SimulationData.Dataset;
        inputs=inputs.addElement(timeseries(zeros(n,1),t),'horizon_prep_in');
        inputs=inputs.addElement(timeseries(trafficData,t),'fellow');
        inputs=inputs.addElement(execution,'execution');
        inputs=inputs.addElement(measurements,'measurements');
        inputs=inputs.addElement(timeseries(t,t),'jobLaunchTime_s');
        in=Simulink.SimulationInput(model);
        in=in.setExternalInput(inputs);
        block=Simulink.ID.getFullName([model ':113']);
        in=in.setBlockParameter(block,'Value',num2str(warmMode));
        in=in.setModelParameter('StopTime','0.8','ReturnWorkspaceOutputs','on');
        out=sim(in);
    end

    function index = firstSolve(out,epoch)
        index=find(out.capture_valid.Data(:)==1 & ...
            out.capture_epoch.Data(:)==epoch,1);
        assert(~isempty(index),'Expected run never solved.');
        assert(out.capture_tick.Data(index)==0,'First solve did not start at tick zero.');
        assert(all(sample(out,'piInit',index)==0) && ...
            all(sample(out,'lamInit',index)==0),'First solve was warm.');
    end

    function value = sample(out,field,index)
        data=out.(['capture_' field]).Data;
        value=reshape(data(index,:),[],1);
    end
end
