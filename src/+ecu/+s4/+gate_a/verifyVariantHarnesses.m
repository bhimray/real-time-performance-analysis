function artifact = verifyVariantHarnesses(options)
%VERIFYVARIANTHARNESSES Test both interfaces on disposable target-model copies.
arguments
    options.AllowExecution (1,1) logical = false
end
assert(options.AllowExecution,'ecu:s4:VariantExecution','Harness checks execute PC solves.');
source=fullfile(ecu.project.root(),'models','components','gateA_target_replay.slx');
folder=string(tempname);
mkdir(folder);
rows=cell(2,1);
variants=["full_iterates","no_iterates"];
for index=1:2
    model="gateVariantHarness_" + index;
    file=fullfile(folder,model + ".slx");
    copyfile(source,file);
    load_system(file);
    cleanup=onCleanup(@() close_system(model,0));
    selection=ecu.s4.gate_a.selectSolverVariant(model,variants(index),Save=true);
    input=Simulink.SimulationInput(model);
    input=input.setVariable('gateReplayControls', ...
        Simulink.Parameter([1;0;1;0;0;0;20;0;10]),'Workspace',model);
    input=input.setModelParameter('StopTime','25','SaveOutput','on', ...
        'OutputSaveName','gateOut','SaveFormat','Dataset','ReturnWorkspaceOutputs','on');
    output=sim(input);
    logs=output.gateOut;
    valid=logs.getElement('result_valid').Values;
    ids=logs.getElement('result_solve_id').Values;
    iterations=logs.getElement('sqp_iterations').Values;
    records=logs.getElement('record_id').Values;
    done=logs.getElement('done').Values;
    fault=logs.getElement('driver_fault').Values;
    hits=find(valid.Data==1);
    counts=histcounts(records.Data(hits),0.5:1:10.5);
    passed=numel(hits)==200 && isequal(double(ids.Data(hits)),(1:200)') && ...
        all(iterations.Data(hits)==5) && all(counts==20) && ...
        done.Data(end)==1 && ~any(fault.Data);
    % Verify reverse switching, including reconstruction of history terminators.
    reverse=ecu.s4.gate_a.selectSolverVariant(model,variants(3-index),Save=true);
    rows{index}=struct('Variant',variants(index),'Passed',passed,'SolveCount',numel(hits), ...
        'Selection',selection,'ReverseSelection',reverse,'Logs',logs);
    clear cleanup
end
artifact=struct('Checks',{rows},'Passed',all(cellfun(@(x)x.Passed,rows)), ...
    'Scope','PC harness/count/identity verification; no target timing or convention certificate');
folder=fullfile(ecu.io.dataRoot(),'S4','F1','gate_a','variant_validation', ...
    string(datetime('now','Format','yyyyMMdd_HHmmss_SSS')));
ecu.s4.support.saveArtifact(folder,'variant_harness_checks',artifact);
assert(artifact.Passed,'ecu:s4:VariantHarness','Harness check failed; evidence retained.');
disp('PASS: both 200-trial PC harnesses and reverse interface switches.');
end
