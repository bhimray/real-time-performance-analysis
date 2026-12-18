function artifact = verifySolverVariants(options)
%VERIFYSOLVERVARIANTS Compare frozen final iterates and actual S-function caps.
% This executes PC solves only. It is not the original-log convention check.
arguments
    options.AllowExecution (1,1) logical = false
    options.AbsoluteTolerance (1,1) double = 1e-9
    options.RelativeTolerance (1,1) double = 1e-11
end
assert(options.AllowExecution,'ecu:s4:VariantExecution','PC solves require explicit execution.');
root = fullfile(ecu.io.dataRoot(),'S4','F1','gate_a');
library = ecu.s4.support.readArtifact(fullfile(root,'library','gate_a_library.mat'));
payloads = ecu.s4.support.readArtifact(fullfile(root,'target_library','gate_target_library.mat'));
config = library.Library{1}.Config;
[fullSolver,fullBuild] = ecu.s4.gate_a.buildSolverVariant(config, ...
    Variant="full_iterates",AllowBuild=false,PrepareLinuxRegistration=false);
[minSolver,minBuild] = ecu.s4.gate_a.buildSolverVariant(config, ...
    Variant="no_iterates",AllowBuild=false,PrepareLinuxRegistration=false);
count = numel(library.Library);
values = zeros(count,6);
raw = cell(count,2);
for index=1:count
    record = library.Library{index}.Record;
    for stage=1:numel(record.InitialIterate.lam)
        record.InitialIterate.lam{stage}(:) = 0;
    end
    solvers = {fullSolver,minSolver};
    final = cell(1,2);
    for variantIndex=1:2
        solver = solvers{variantIndex};
        ecu.offline_analysis.replay_setup(solver,record,config,5,"warm");
        output = ecu.offline_analysis.solve_record(solver,config);
        final{variantIndex} = ecu.offline_analysis.capture_iterate(solver,config.N);
        raw{index,variantIndex} = struct('Output',output,'FinalIterate',final{variantIndex});
    end
    difference = 0;
    for field=["x","u","pi","lam","sl","su"]
        reference = vertcat(final{1}.(field){:});
        actual = vertcat(final{2}.(field){:});
        assert(isequal(size(reference),size(actual)) && ...
            all(isfinite([reference;actual])),'ecu:s4:VariantNumerics','Invalid final iterate.');
        bound = options.AbsoluteTolerance + options.RelativeTolerance * abs(reference);
        if ~isempty(reference)
            difference = max(difference,max(abs(actual-reference)./bound));
        end
    end
    a=raw{index,1}.Output;
    b=raw{index,2}.Output;
    values(index,:)=[index,a.Status,b.Status,a.Iterations,b.Iterations,difference];
end
comparison = array2table(values,'VariableNames', ...
    {'RecordId','FullStatus','TimingStatus','FullIterations','TimingIterations','MaxToleranceRatio'});
comparison.Passed = comparison.FullStatus==comparison.TimingStatus & ...
    comparison.FullIterations==5 & comparison.TimingIterations==5 & ...
    comparison.MaxToleranceRatio<=1;
capInputs=[0;1;3;5;10;201;2.6];
expected=[1;1;3;5;10;200;3];
caps = zeros(numel(capInputs),2);
for variantIndex=1:2
    builds={fullBuild,minBuild};
    for capIndex=1:numel(capInputs)
        caps(capIndex,variantIndex)=probeCap(builds{variantIndex}, ...
            payloads.Payloads{1},capInputs(capIndex));
    end
    for invalid=[NaN Inf]
        rejected=false;
        try
            probeCap(builds{variantIndex},payloads.Payloads{1},invalid);
        catch err
            rejected=contains(err.message,'Gate cap must be finite');
            if ~rejected
                rethrow(err)
            end
        end
        assert(rejected,'ecu:s4:VariantCap','Nonfinite cap was not explicitly rejected.');
    end
end
capTable=table(capInputs,expected,caps(:,1),caps(:,2), ...
    'VariableNames',{'Command','Expected','FullIterations','TimingIterations'});
passed=all(comparison.Passed) && all(caps==expected,'all');
artifact=struct('Passed',passed,'Comparison',comparison,'CapChecks',capTable, ...
    'Raw',{raw},'FullBuild',fullBuild,'TimingBuild',minBuild, ...
    'AbsoluteTolerance',options.AbsoluteTolerance,'RelativeTolerance',options.RelativeTolerance, ...
    'ConventionCheck','on_hold; this compares two new replays, not original logged iterates');
folder=fullfile(root,'variant_validation',string(datetime('now','Format','yyyyMMdd_HHmmss_SSS')));
ecu.s4.support.saveArtifact(folder,'variant_comparison',artifact);
disp(comparison);
disp(capTable);
assert(passed,'ecu:s4:VariantComparison','Comparison failed; evidence retained at %s.',folder);
end

function iterations=probeCap(info,payload,cap)
model="gateCapProbe_" + info.Variant;
assert(~bdIsLoaded(model),'ecu:s4:VariantProbe','Close the existing probe first.');
new_system(model);
cleanup=onCleanup(@() close_system(model,0));
set_param(model,'SolverType','Fixed-step','Solver','FixedStepDiscrete', ...
    'FixedStep','0.05','StopTime','0.05','SaveOutput','off', ...
    'SignalLogging','on','SignalLoggingName','logsout','ReturnWorkspaceOutputs','on');
addpath(info.SourceFolder,'-begin');
add_block('simulink/User-Defined Functions/S-Function',model + "/Solver", ...
    'FunctionName',info.SFunction);
values={payload.lbx_0,payload.ubx_0,payload.parameter_traj, ...
    reshape(payload.LowerBounds(:,2:end),195,1), ...
    reshape(payload.UpperBounds(:,2:end),195,1), ...
    payload.LowerBounds(:,1),payload.UpperBounds(:,1),1, ...
    payload.x_init,payload.u_init,payload.pi_init,payload.slacks_init, ...
    zeros(1050,1),cap,0,1,0};
w=get_param(model,'ModelWorkspace');
for index=1:17
    name="Input" + index;
    if index==8 || index==15
        before=double(index==8);
        after=1-before;
        add_block('simulink/Sources/Step',model + "/" + name, ...
            'Time','0.05','Before',num2str(before),'After',num2str(after),'SampleTime','0.05');
    else
        assignin(w,char(name),values{index});
        add_block('simulink/Sources/Constant',model + "/" + name,'Value',name);
    end
    add_line(model,name + "/1","Solver/" + index);
end
ports=get_param(model + "/Solver",'PortHandles');
assert(numel(ports.Outport)==info.OutputCount,'ecu:s4:VariantProbe','Wrong MEX output count.');
for index=1:info.OutputCount
    sink="Output" + index;
    add_block('simulink/Sinks/Terminator',model + "/" + sink);
    add_line(model,"Solver/" + index,sink + "/1");
end
set_param(ports.Outport(13),'DataLogging','on', ...
    'DataLoggingNameMode','Custom','DataLoggingName','iterations');
set_param(ports.Outport(25),'DataLogging','on', ...
    'DataLoggingNameMode','Custom','DataLoggingName','valid');
out=sim(model);
signal=out.logsout.getElement('iterations').Values;
valid=out.logsout.getElement('valid').Values;
assert(valid.Data(end)==1,'ecu:s4:VariantProbe','No completed result.');
iterations=double(signal.Data(end));
end
