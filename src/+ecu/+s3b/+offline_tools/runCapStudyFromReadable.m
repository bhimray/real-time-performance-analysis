function [result, inputs] = runCapStudyFromReadable(input, configSource, options)
    %RUNCAPSTUDYFROMREADABLE Load once, select, import frozen inputs and optionally execute.
    arguments
        input
        configSource
        options.TimeMode (1,1) string = "maneuver"
        options.ManeuverIndex (1,1) double = 1
        options.TimeRange_s (1,2) double = [-Inf Inf]
        options.SampleIndices double = []
        options.Caps (1,:) double = [1 3 10 200]
        options.Starts (1,:) string = ["warm","cold"]
        options.Solver = []
        options.ProjectRoot (1,1) string = ecu.project.root()
        options.AllowSolverExecution (1,1) logical = false
        options.AllowBuild (1,1) logical = false
        options.OutputFolder (1,1) string = ""
    end
    record=input;
    if ~isstruct(record)
        saved=load(input,'record');

        assert(isfield(saved,'record'),'ecu:s3b:ReadableFile','Expected a saved readable record.');

        record=saved.record;
    end
    config=ecu.s3b.offline_tools.loadStudyConfig(configSource);
    selected=ecu.s3b.preparation.selectTimeRange(record,TimeMode=options.TimeMode, ...
        ManeuverIndex=options.ManeuverIndex,TimeRange_s=options.TimeRange_s);
    data=ecu.offline_analysis.import_data(selected,config);
    ecu.offline_analysis.require_recorded_initialization(data);
    indices=options.SampleIndices;
    if isempty(indices), indices=1:numel(data.Records); end

    validateattributes(indices,{'double'},{'vector','nonempty','integer','positive','<=',numel(data.Records)});

    records=data.Records(indices);
    inputs=struct('ReadableRecord',record,'SelectedRecord',selected,'Records',records, ...
        'Config',config,'Source',data.Source,'Preparation',record.preparation);
    result=ecu.s3b.support.newResult("cap_study",struct(),strings(0,1));
    result.Status="prepared";
    result.Reason="Readable data imported; solver construction and execution are disabled.";
    result.SolverCache=ecu.s3b.offline_tools.solverCacheStatus(config);
    result.Measurements=struct('RecordIndices',[records.Index],'TimeMode',options.TimeMode, ...
        'Caps',options.Caps,'Starts',options.Starts,'SampleCount',numel(records));
    if ~options.AllowSolverExecution
        return
    end
    solver=options.Solver;
    if isempty(solver)
        solver=ecu.offline_analysis.create_solver(config,options.ProjectRoot,"online",[],options.AllowBuild);
    end
    cache=result.SolverCache;
    result=ecu.s3b.offline_tools.capStudy(records,config,solver, ...
        Preparation=record.preparation,Caps=options.Caps,Starts=options.Starts, ...
        AllowSolverExecution=true,OutputFolder=options.OutputFolder);
    result.SolverCache=cache;
end
