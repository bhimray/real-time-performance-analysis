function inventory = inventory_model(model, destination)
%INVENTORY_MODEL Read visible block I/O; exclude generated MATLAB Function guts.
root = sfroot;
charts = root.find('-isa','Stateflow.EMChart');
chartPaths = {charts.Path};
blocks = find_system(model,'LookUnderMasks','all','FollowLinks','off','Type','Block');
rows = {};
for i=1:numel(blocks)
    b=blocks{i};
    hidden=false;
    for k=1:numel(chartPaths)
        if startsWith(b,[chartPaths{k} '/']), hidden=true; break; end
    end
    if hidden, continue; end
    r.SID=Simulink.ID.getSID(b);
    r.Path=b;
    r.Name=get_param(b,'Name');
    r.Type=get_param(b,'BlockType');
    r.Parent=get_param(b,'Parent');
    r.ParentSID=Simulink.ID.getSID(r.Parent);
    r.Element=read(b,'Element','');
    r.PortName=read(b,'PortName','');
    r.Port=read(b,'Port','');
    r.IsBusElement=read(b,'IsBusElementPort','off');
    r.IsVirtual=read(b,'IsSubsystemVirtual','off');
    r.Value=read(b,'Value','');
    r.OutputSignals=read(b,'OutputSignals','');
    r.Description=read(b,'Description','');
    r.FunctionInputs={}; r.FunctionOutputs={};
    found=find(strcmp(chartPaths,b),1);
    if ~isempty(found)
        r.Type='MATLABFunction';
        data=charts(found).find('-isa','Stateflow.Data');
        for k=1:numel(data)
            if strcmp(data(k).Scope,'Input')
                r.FunctionInputs{data(k).Port}=data(k).Name;
            elseif strcmp(data(k).Scope,'Output')
                r.FunctionOutputs{data(k).Port}=data(k).Name;
            end
        end
    end
    ph=get_param(b,'PortHandles');
    r.Outputs={};
    for k=1:numel(ph.Outport)
        line=get_param(ph.Outport(k),'Line');
        o.Port=k; o.Name=''; o.Destinations={};
        if line~=-1
            o.Name=get_param(line,'Name');
            dest=get_param(line,'DstPortHandle');
            for j=1:numel(dest)
                if dest(j)==-1, continue; end
                d.SID=Simulink.ID.getSID(get_param(dest(j),'Parent'));
                d.Port=get_param(dest(j),'PortNumber');
                o.Destinations{end+1}=d;
            end
        end
        o.TestPoint=read(ph.Outport(k),'TestPoint','off');
        o.DataLogging=read(ph.Outport(k),'DataLogging','off');
        r.Outputs{end+1}=o;
    end
    r.Inputs={};
    for k=1:numel(ph.Inport)
        q.Port=k; q.SourceSID=''; q.SourcePort=0;
        line=get_param(ph.Inport(k),'Line');
        if line~=-1
            source=get_param(line,'SrcPortHandle');
            if source~=-1
                q.SourceSID=Simulink.ID.getSID(get_param(source,'Parent'));
                q.SourcePort=get_param(source,'PortNumber');
            end
        end
        r.Inputs{end+1}=q;
    end
    rows{end+1}=r;
end
inventory=rows;
fid=fopen(destination,'w'); assert(fid~=-1);
cleanup=onCleanup(@()fclose(fid));
fwrite(fid,jsonencode(inventory,PrettyPrint=true));
fprintf('Inventoried %d visible blocks.\n',numel(rows));
end

function value=read(object,parameter,fallback)
try, value=get_param(object,parameter); catch, value=fallback; end
end
