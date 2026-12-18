function result = failure08(driver, options)
    %FAILURE08 Define the independent A6 consecutive failures experiment.
    arguments
        driver = []
        options.AllowExecution (1,1) logical = false
        options.InitialInput (3,1) double = zeros(3,1)
        options.InputUpperBounds (3,1) double = [9000;9000;6000]
        options.OutputFolder (1,1) string = ""
    end
    scenario = struct('CaseId', "08", 'Name', "consecutive_failures", ...
        'RawStatus', 4, 'InjectedJobs', [40 41 42], ...
        'Expectation', "sequence", 'InitialInput', options.InitialInput, ...
        'InputUpperBounds', options.InputUpperBounds);
    result = ecu.s3b.failure_tests.runCase(scenario, driver, ...
        AllowExecution=options.AllowExecution, OutputFolder=options.OutputFolder);
end
