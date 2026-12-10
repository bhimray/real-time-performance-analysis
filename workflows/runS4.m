function result = runS4(task, options)
%RUNS4 Dispatch one explicit saved-data S4 objective; never launch a campaign.
arguments
    task (1,1) string {mustBeMember(task,["status","processing","rates","state_dependence"])} = "status"
    options.DatasetFile (1,1) string = ""
    options.OutputFolder (1,1) string = ""
end
if task == "status"
    result = struct( ...
        'Scope', ...
        "Family 1 S4 implementation", ...
        'EntryPoints', ...
        "scripts/s4/README.md", ...
        'Readiness', ...
        "Requires collected data, verified identities and complete evidence; no experiment executed.");
    return
end
dataset = ecu.s4.processing.loadDataset(options.DatasetFile);
switch task
    case "processing"
        result = ecu.s4.processing.processDataset(dataset,OutputFolder=options.OutputFolder);
    case "rates"
        result = ecu.s4.processing.rateFits(dataset,OutputFolder=options.OutputFolder);
    case "state_dependence"
        result = ecu.s4.processing.analyzeStateDependence(dataset,OutputFolder=options.OutputFolder);
    otherwise
        error('ecu:s4:Task', 'Unsupported objective.');
end
end
