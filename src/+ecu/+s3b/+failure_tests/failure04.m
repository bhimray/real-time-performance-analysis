function result = failure04(driver, options)
    %FAILURE04 Define the independent A6 nonfinite plan experiment.
    arguments
        driver = []
        options.AllowExecution (1,1) logical = false
        options.InitialInput (3,1) double = zeros(3,1)
        options.InputUpperBounds (3,1) double = [9000;9000;6000]
        options.OutputFolder (1,1) string = ""
    end
    scenario = struct('CaseId', "04", 'Name', "nonfinite_plan", ...
        'RawStatus', 2, 'InjectedJobs', 1, ...
        'Expectation', "reject", 'InitialInput', options.InitialInput, ...
        'InputUpperBounds', options.InputUpperBounds);
    result = ecu.s3b.failure_tests.runCase(scenario, driver, ...
        AllowExecution=options.AllowExecution, OutputFolder=options.OutputFolder);
end
