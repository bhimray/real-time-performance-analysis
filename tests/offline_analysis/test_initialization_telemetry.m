function report = test_initialization_telemetry(config, baseline, original)
%TEST_INITIALIZATION_TELEMETRY Compare caller-supplied compiled S-functions.
% baseline is the old 16-output function; original is the new 21-output one.
% Both must be built from the same OCP/config, differing only in telemetry.
assert(config.nx==5 && config.N==40,'This fixture targets the current 5-state N=40 interface.');
initial=ecu.control.controller_initialization(config);
initial.x0=[0.2;0.01;-0.1;0.02;0.01]; % Exercise nonzero multipliers.
guess=ecu.control.initial_guess(initial.x0,initial.P,config);
[lower,upper]=ecu.control.constraint_bounds(initial.P(:,1),initial.mu,config);
inputs={initial.x0,initial.x0,initial.P(:),repmat(lower,config.N-1,1),repmat(upper,config.N-1,1), ...
    lower,upper,guess.x(:),guess.u(:),3};
[~,suffix]=fileparts(tempname); model=['telemetry_' suffix];
new_system(model); cleanup=onCleanup(@()close_model(model)); %#ok<NASGU>
set_param(model,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','0.05','StopTime','0.1','ReturnWorkspaceOutputs','on');
for variant=1:2
    block=[model '/solver' num2str(variant)];
    functionName=original; outputs=21;
    if variant==1, functionName=baseline; outputs=16; end
    add_block('simulink/User-Defined Functions/S-Function',block,'FunctionName',functionName);
    for k=1:numel(inputs)
        constant=[model '/c' num2str(variant) '_' num2str(k)];
        add_block('simulink/Sources/Constant',constant,'Value',mat2str(inputs{k},17),'SampleTime','0.05');
        add_line(model,['c' num2str(variant) '_' num2str(k) '/1'],['solver' num2str(variant) '/' num2str(k)]);
    end
    for k=1:outputs
        sink=['v' num2str(variant) '_' num2str(k)];
        add_block('simulink/Sinks/To Workspace',[model '/' sink],'VariableName',sink,'SaveFormat','Timeseries');
        add_line(model,['solver' num2str(variant) '/' num2str(k)],[sink '/1']);
    end
end
result=sim(model);
for k=[1 2 3 4 5 6 7 8 12 13 14 15 16]
    a=result.get(['v1_' num2str(k)]).Data; b=result.get(['v2_' num2str(k)]).Data;
    assert(isequaln(a,b),'Instrumentation changed a non-timing output.');
end
before=result.get('v2_17').Data; after=result.get('v2_21').Data;
assert(size(before,2)==200 && size(result.get('v2_18').Data,2)==1050);
assert(size(result.get('v2_19').Data,2)==200 && size(result.get('v2_20').Data,2)==200);
assert(isequal(before(2:end,:),after(1:end-1,:)),'Incoming pi must preserve solver carry-over.');
assert(any(abs(after(:))>1e-12),'Use a scene with nonzero computed pi.');
lamBefore=result.get('v2_18').Data; lamAfter0=result.get('v2_16').Data;
assert(isequal(lamBefore(2:end,1:36),lamAfter0(1:end-1,:)));
slBefore=result.get('v2_19').Data; suBefore=result.get('v2_20').Data;
slackAfter=result.get('v2_4').Data;
slIndices=reshape((0:39)*10+(1:5).',1,[]);
suIndices=reshape((0:39)*10+(6:10).',1,[]);
assert(isequal(slBefore(2:end,:),slackAfter(1:end-1,slIndices)));
assert(isequal(suBefore(2:end,:),slackAfter(1:end-1,suIndices)));

report=struct('Passed',true,'Samples',size(before,1),'ComparedPorts',[1:8 12:16]);
close_model(model);
fprintf('PASS: read-only initialization telemetry and unchanged non-timing outputs.\n');
end

function close_model(model)
if bdIsLoaded(model), close_system(model,0); end
end
