function results = run(input, solver, options)
%RUN Analyze selected frozen records with independent caps and primal starts.
% The caller supplies an already-created acados MATLAB solver matching Config.
% This function resets/mutates that solver. Use a dedicated offline solver.
arguments
    input
    solver
    options.Config struct = struct()
    options.SampleIndices double = 1
    options.Caps double = []
    options.Starts string = "warm"
    options.OutputFolder string = ""
end
data=ecu.offline_analysis.import_data(input,options.Config);
indices=options.SampleIndices(:).'; caps=options.Caps(:).'; starts=options.Starts(:).';
validateattributes(indices,{'double'},{'vector','nonempty','integer','positive','<=',numel(data.Records)});
if isempty(caps), caps=data.Config.max_iter; end
validateattributes(caps,{'double'},{'vector','nonempty','integer','positive','finite'});
assert(~isempty(starts) && all(ismember(starts,["warm","cold"])), ...
    'Starts must contain warm and/or cold.');
template=struct('SampleIndex',NaN,'Cap',NaN,'Start',"", ...
    'Output',struct(),'Comparison',struct(),'Setup',struct(),'Error',"");
trials=repmat(template,numel(indices)*numel(caps)*numel(starts),1);
position=0;
for index=indices
    for cap=caps
        for start=starts
            position=position+1; trial=template;
            trial.SampleIndex=index; trial.Cap=cap; trial.Start=start;
            try
                trial.Setup=ecu.offline_analysis.replay_setup(solver,data.Records(index),data.Config,cap,start);
                trial.Output=ecu.offline_analysis.solve_record(solver,data.Config);
                trial.Comparison=ecu.offline_analysis.compare_recorded(trial.Output,data.Records(index));
            catch exception
                trial.Error=string(exception.identifier)+": "+string(exception.message);
                warning('ecu:offline:TrialFailed','Sample %d, cap %d, %s: %s',index,cap,start,trial.Error);
            end
            trials(position)=trial;
        end
    end
end
results=struct('SchemaVersion',1,'CreatedAt',string(datetime('now')), ...
    'Source',data.Source,'ImportKind',data.ImportKind,'Config',data.Config, ...
    'Records',data.Records(indices),'Trials',trials, ...
    'Initialization',"Reset every trial; restore explicitly available incoming fields or canonical cold guess. Missing fields remain zero; see Trials.Setup.", ...
    'Scope',"Frozen-input sensitivity study, not exact full warm-start reproduction or WCET.");
results.Summary=ecu.offline_analysis.summarize_trials(results);
results.OutputDirectory="";
if strlength(options.OutputFolder)>0
    results.OutputDirectory=ecu.offline_analysis.save_results(results,options.OutputFolder);
end
end
