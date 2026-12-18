function results = analyze_scalexio(input, configSource, options)
    %ANALYZE_SCALEXIO Replay a recording using its archived configuration.
    % input: readable MAT path or canonical imported data structure.
    % configSource: matching configuration struct or build manifest JSON path.
    % Empty SampleIndices selects all records. Saving is opt-in; no plots open.
    % Solver, when supplied, must match the configuration and be dedicated to
    % offline work: the existing replay runner resets/mutates it.
    % Run startup_project first. ProjectRoot locates solver build dependencies.
    arguments
        input
        configSource
        options.ProjectRoot (1,1) string = ecu.project.root()
        options.Solver = []
        options.SampleIndices double = []
        options.Caps double = 200
        options.Starts string = "warm"
        options.OutputFolder (1,1) string = ""
    end

    configFile = "";
    if isstruct(configSource)
        config = configSource;
    else
        configFile = string(configSource);
        manifest = jsondecode(fileread(configFile));
        config = manifest.config;
    end

    assert(isscalar(config) && config.nx == 5, ...
        'This analysis supports the five-state controller.');

    data = ecu.offline_analysis.import_data(input, config);
    ecu.offline_analysis.require_recorded_initialization(data);
    sampleIndices = options.SampleIndices;
    if isempty(sampleIndices)
        sampleIndices = 1:numel(data.Records);
    end

    solver = options.Solver;
    if isempty(solver)
        solver = ecu.offline_analysis.create_solver(config, options.ProjectRoot);
    end
    results = ecu.offline_analysis.run(data, solver, ...
        SampleIndices=sampleIndices, Caps=options.Caps, Starts=options.Starts);
    results.ConfigSourceFile = configFile;
    results.RecordedInitializationEnforced = true;
    results.Initialization = "All-sample warm replay requires recorded incoming X/U/pi/lam/sl/su. No returned values substituted or temporal shift; per-trial failures remain in Error.";
    if strlength(options.OutputFolder) > 0
        results.OutputDirectory = ecu.offline_analysis.save_results( ...
            results, options.OutputFolder);
    end
end
