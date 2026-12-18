function result = failure07(driver, options)
    %FAILURE07 Define the independent A6 first call failure experiment.
    arguments
        driver = []
        options.AllowExecution (1,1) logical = false
        options.InitialInput (3,1) double = zeros(3,1)
        options.InputUpperBounds (3,1) double = [9000;9000;6000]
        options.OutputFolder (1,1) string = ""
    end
    scenario = struct('CaseId', "07", 'Name', "first_call_failure", ...
        'RawStatus', 4, 'InjectedJobs', 0, ...
        'Expectation', "initial", 'InitialInput', options.InitialInput, ...
        'InputUpperBounds', options.InputUpperBounds);
    result = ecu.s3b.failure_tests.runCase(scenario, driver, ...
        AllowExecution=options.AllowExecution, OutputFolder=options.OutputFolder);
end
