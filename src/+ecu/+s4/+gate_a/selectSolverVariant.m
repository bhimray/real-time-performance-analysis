function report = selectSolverVariant(model, variant, options)
%SELECTSOLVERVARIANT Switch only a stopped, saved Gate model's solver interface.
% Ports 1..27 are preserved; only unused history ports 28..34 may be changed.
% Edits remain unsaved unless Save=true. A saved baseline copy is retained.
arguments
    model (1,1) string
    variant (1,1) string {mustBeMember(variant,["full_iterates","no_iterates"])}
    options.Save (1,1) logical = false
end
info = ecu.s4.gate_a.solverVariantInfo(variant);
manifest = load(fullfile(info.Folder,'variant_build_manifest.mat'),'report');
assert(manifest.report.SFunctionCompiled && ...
    strcmp(manifest.report.SFunctionSourceSHA256, ...
    ecu.io.fileSha256(fullfile(info.SourceFolder,info.SFunction + ".c"))) && ...
    strcmp(manifest.report.MexSHA256, ...
    ecu.io.fileSha256(fullfile(info.SourceFolder,info.SFunction + "." + mexext))), ...
    'ecu:s4:VariantManifest','Selected source/MEX does not match its build manifest.');
files = manifest.report.CompilationInputs;
for index=1:height(files)
    assert(isfile(files.File(index)) && ...
        strcmp(files.SHA256(index),ecu.io.fileSha256(files.File(index))), ...
        'ecu:s4:VariantManifest','A generated compilation dependency changed. Rebuild first.');
end
assert(bdIsLoaded(model),'ecu:s4:VariantModel','Open the intended saved model first.');
assert(strcmp(get_param(model,'SimulationStatus'),'stopped'), ...
    'ecu:s4:VariantBusy','Stop simulation before switching.');
assert(strcmp(get_param(model,'Dirty'),'off'), ...
    'ecu:s4:VariantDirty','Save or preserve your model edits before switching.');
blocks = find_system(model,'LookUnderMasks','all','BlockType','S-Function');
keep = false(size(blocks));
for index=1:numel(blocks)
    keep(index) = startsWith(get_param(blocks{index},'FunctionName'), ...
        'acados_solver_sfunction_eo_gate_timing');
end
blocks = blocks(keep);
assert(isscalar(blocks),'ecu:s4:VariantModel','Require exactly one Gate timing S-function.');
block = blocks{1};
if strcmp(get_param(block,'FunctionName'),info.SFunction)
    report = struct('Variant',variant,'Changed',false,'Model',model);
    return
end
ports = get_param(block,'PortHandles');
assert(ismember(numel(ports.Outport),[27 34]), ...
    'ecu:s4:VariantPorts','Unexpected source output count.');
parent = string(get_param(block,'Parent'));
firstDestinations = cell(27,1);
for index=1:27
    line = get_param(ports.Outport(index),'Line');
    firstDestinations{index} = [];
    if line~=-1
        firstDestinations{index} = get_param(line,'DstPortHandle');
    end
end
% Preflight all removed destinations before changing the diagram.
innerOutports = strings(0,1);
outerSinks = strings(0,1);
if info.OutputCount==27 && numel(ports.Outport)==34
    for index=28:34
        line = get_param(ports.Outport(index),'Line');
        if line==-1
            continue
        end
        destinations = get_param(line,'DstBlockHandle');
        for destination=destinations(:).'
            kind = get_param(destination,'BlockType');
            if strcmp(kind,'Terminator')
                outerSinks(end+1,1) = string(getfullname(destination)); %#ok<AGROW>
            else
                assert(strcmp(kind,'Outport') && parent~=model, ...
                    'ecu:s4:VariantConsumer','History output has a consumer; preserve it explicitly.');
                portNumber = str2double(get_param(destination,'Port'));
                wrapper = get_param(parent,'PortHandles');
                outerLine = get_param(wrapper.Outport(portNumber),'Line');
                if outerLine~=-1
                    sinks = get_param(outerLine,'DstBlockHandle');
                    for sink=sinks(:).'
                        assert(strcmp(get_param(sink,'BlockType'),'Terminator'), ...
                            'ecu:s4:VariantConsumer','A history signal feeds a non-terminator consumer.');
                        outerSinks(end+1,1) = string(getfullname(sink)); %#ok<AGROW>
                    end
                end
                innerOutports(end+1,1) = string(getfullname(destination)); %#ok<AGROW>
            end
        end
    end
end
baseline = string(get_param(model,'FileName'));
assert(isfile(baseline),'ecu:s4:VariantBaseline','Save the model before switching.');
backupFolder = fullfile(info.Folder,'model_backups');
if ~isfolder(backupFolder)
    mkdir(backupFolder);
end
stamp = string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
backup = fullfile(backupFolder,model + "_" + stamp + ".slx");
copyfile(baseline,backup);
for name=unique(outerSinks).'
    delete_block(name);
end
for name=unique(innerOutports).'
    delete_block(name);
end
addpath(info.SourceFolder,'-begin');
assert(strcmpi(which(info.SFunction),fullfile(info.SourceFolder,info.SFunction + "." + mexext)), ...
    'ecu:s4:VariantPath','Selected MEX resolves to another cache.');
set_param(block,'FunctionName',info.SFunction);
ports = get_param(block,'PortHandles');
assert(numel(ports.Outport)==info.OutputCount, ...
    'ecu:s4:VariantPorts','MEX interface does not match its manifest.');
if info.OutputCount==34
    for index=28:34
        if get_param(ports.Outport(index),'Line')==-1
            name = parent + "/UnusedHistory" + index;
            add_block('simulink/Sinks/Terminator',name, ...
                'Position',[850 40+25*(index-28) 870 55+25*(index-28)]);
            sink = get_param(name,'PortHandles');
            add_line(parent,ports.Outport(index),sink.Inport,'autorouting','on');
        end
    end
end
for index=1:27
    line = get_param(ports.Outport(index),'Line');
    actual = [];
    if line~=-1
        actual = get_param(line,'DstPortHandle');
    end
    expected = firstDestinations{index};
    assert(isequal(sort(actual(:)),sort(expected(:))), ...
        'ecu:s4:VariantWiring','A functional output connection changed.');
end
set_param(model,'SimulationCommand','update');
report = struct('Variant',variant,'Model',model,'Changed',true, ...
    'SFunction',info.SFunction,'OutputCount',info.OutputCount, ...
    'BaselineBackup',backup,'Saved',options.Save);
if options.Save
    save_system(model);
end
fprintf('Selected %s: %d outputs; ports 1..27 preserved. Saved=%d\n', ...
    variant,info.OutputCount,options.Save);
end
