function result = failure01(driver, options)
    %FAILURE01 Define the independent A6 qp failure experiment.
    arguments
        driver = []
        options.AllowExecution (1,1) logical = false
        options.InitialInput (3,1) double = zeros(3,1)
        options.InputUpperBounds (3,1) double = [9000;9000;6000]
        options.OutputFolder (1,1) string = ""
    end
    scenario = struct('CaseId', "01", 'Name', "qp_failure", ...
        'RawStatus', 4, 'InjectedJobs', 1, ...
        'Expectation', "reject", 'InitialInput', options.InitialInput, ...
        'InputUpperBounds', options.InputUpperBounds);
    
    result = ecu.s3b.failure_tests.runCase(scenario, driver, ...
        AllowExecution=options.AllowExecution, OutputFolder=options.OutputFolder);
end
