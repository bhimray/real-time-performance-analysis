function verifySustainedSolver()
%VERIFYSUSTAINEDSOLVER Run two cycles on disposable copies, no target access.
root = fullfile(ecu.project.root(),'models','components');
a = runCopy(root,'gateA_target_replay',false);
b = runCopy(root,'gateB_sustained_replay',true);
assert(isequal(a.data,b.data),'Frozen payload mismatch.');
delta = zeros(3,size(a.results,2));
for j = 1:size(a.results,2)
    x = cat(1,a.results{:,j});
    y = cat(1,b.results{:,j});
    x = reshape(x,20,[]);
    y = reshape(y,20,[]);
    delta(:,j) = [max(abs(x-y),[],'all'); ...
        max(abs(x(1:10,:)-x(11:20,:)),[],'all'); ...
        max(abs(y(1:10,:)-y(11:20,:)),[],'all')];
end
assert(isequaln(a.results,b.results) && isequaln(b.results(1:10,:),b.results(11:20,:)), ...
    'Max differences A/B, repeat A, repeat B %s',mat2str(delta,3));
disp('PASS: 20 cap-10 solves, two cycles, matching outputs and consecutive sustained hits.');
end

function out = runCopy(root,original,sustained)
[folder,model] = fileparts(tempname);
file = fullfile(folder,[model '.slx']);
copyfile(fullfile(root,[original '.slx']),file);
cleanup = onCleanup(@() release(model,file)); %#ok<NASGU>
load_system(file);
w = get_param(model,'ModelWorkspace');
out.data = w.getVariable('gatePacked');
cap = w.getVariable('gateIterationCap');
cap.Value = 10;
w.assignin('gateIterationCap',cap);
if sustained
    ctrl = w.getVariable('gateBControls');
    ctrl.Value = [1;0;1;1;0.2;1;1];
    w.assignin('gateBControls',ctrl);
    w.assignin('gateBPeriod',0.1);
else
    ctrl = w.getVariable('gateReplayControls');
    ctrl.Value = [1;0;1;0;0;0;2;0;0];
    w.assignin('gateReplayControls',ctrl);
    w.assignin('gateSchedule', [repmat((1:10)',2,1), repelem((1:2)',10)]);
end
driver = get_param([model '/ReplayDriver'],'PortHandles');
set_param(driver.Outport(1),'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName','payload');
ports = get_param([model '/SolverExecution'],'PortHandles');
fields = [1:9 13 17:23];
for i = fields
    set_param(ports.Outport(i),'DataLogging','on','DataLoggingNameMode','Custom', ...
        'DataLoggingName',sprintf('out%d',i));
end
result = sim(model,'StopTime','3','SaveOutput','on','OutputSaveName','y', ...
    'SaveFormat','Dataset','SignalLogging','on','SignalLoggingName','logsout', ...
    'ReturnWorkspaceOutputs','on');
y = result.y;
valid = y.getElement('result_valid').Values;
hits = find(valid.Data == 1);
assert(numel(hits)==20 && all(y.getElement('driver_fault').Values.Data==0));
assert(all(y.getElement('sqp_iterations').Values.Data(hits)==10));
assert(isequal(double(y.getElement('result_solve_id').Values.Data(hits)),(1:20)'));
records = double(y.getElement('record_id').Values.Data(hits));
assert(isequal(records(:),repmat((1:10)',2,1)),'%s order %s',original,mat2str(records(:)'));
assert(y.getElement('done').Values.Data(end)==1);
if sustained
    assert(all(diff(hits)==1) && all(y.getElement('solver_reset_ack').Values.Data(hits)==1));
    assert(isequal(reshape(y.getElement('phase').Values.Data(hits),[],1),repelem([2;3],10)));
end
ts = result.logsout.getElement('payload').Values;
for k=1:20
    payload = getdatasamples(ts,hits(k));
    expected = out.data(1:3164,records(k));
    assert(isequal(reshape(payload([1:1189,1191:3165]),[],1),expected));
end
out.results = cell(20,numel(fields));
for j = 1:numel(fields)
    ts = result.logsout.getElement(sprintf('out%d',fields(j))).Values;
    [ok,idx] = ismember(valid.Time(hits),ts.Time);
    assert(all(ok));
    for k = 1:20
        out.results{k,j} = getdatasamples(ts,idx(k));
    end
end
end

function release(model,file)
if bdIsLoaded(model)
    close_system(model,0);
end
delete(file);
end
